import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:medkerala/core/l10n/app_localizations.dart';
import 'package:medkerala/core/location/location_provider.dart';
import 'package:medkerala/core/location/location_state.dart';
import 'package:medkerala/core/router/routes.dart';
import 'package:medkerala/core/theme/app_colors.dart';
import 'package:medkerala/core/theme/app_spacing.dart';
import 'package:medkerala/core/widgets/widgets.dart';
import 'package:medkerala/features/hospitals/data/hospital_repository.dart';

class HospitalsScreen extends ConsumerStatefulWidget {
  const HospitalsScreen({super.key});

  @override
  ConsumerState<HospitalsScreen> createState() => _HospitalsScreenState();
}

class _HospitalsScreenState extends ConsumerState<HospitalsScreen> {
  final _searchController = TextEditingController();
  bool _emergencyOnly = false;
  bool _icuOnly = false;
  bool _bloodBankOnly = false;
  String? _facilityCode;
  bool _loading = true;
  String? _error;
  List<HospitalModel> _hospitals = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final loc =
          ref.read(currentLocationProvider).valueOrNull ?? UserLocation.keralaDefault;
      final list = await ref.read(hospitalRepositoryProvider).searchHospitals(
            lat: loc.lat,
            lng: loc.lng,
            query: _searchController.text,
            emergencyOnly: _emergencyOnly,
            icuAvailable: _icuOnly,
            bloodBankOnly: _bloodBankOnly,
            facilityCode: _facilityCode,
          );
      if (mounted) setState(() => _hospitals = list);
    } catch (err) {
      if (mounted) setState(() => _error = err.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.moduleHospitalsTitle),
        actions: [
          IconButton(
            tooltip: 'Register Hospital',
            icon: const Icon(Icons.add_business_outlined),
            onPressed: () => context.push(AppRoutes.hospitalRegister),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenPadding,
              AppSpacing.xs,
              AppSpacing.screenPadding,
              AppSpacing.xs,
            ),
            child: TextField(
              controller: _searchController,
              onSubmitted: (_) => _load(),
              decoration: InputDecoration(
                hintText: l10n.actionSearch,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.arrow_forward),
                  onPressed: _load,
                ),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenPadding,
            ),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('24x7 ER'),
                  selected: _emergencyOnly,
                  onSelected: (v) {
                    setState(() => _emergencyOnly = v);
                    _load();
                  },
                ),
                const SizedBox(width: AppSpacing.xs),
                FilterChip(
                  label: const Text('ICU Beds'),
                  selected: _icuOnly,
                  onSelected: (v) {
                    setState(() => _icuOnly = v);
                    _load();
                  },
                ),
                const SizedBox(width: AppSpacing.xs),
                FilterChip(
                  label: const Text('Antivenom (ASV)'),
                  selected: _facilityCode == 'ASV',
                  onSelected: (v) {
                    setState(() => _facilityCode = v ? 'ASV' : null);
                    _load();
                  },
                ),
                const SizedBox(width: AppSpacing.xs),
                FilterChip(
                  label: const Text('Rabies Vaccine (ARV)'),
                  selected: _facilityCode == 'ARV',
                  onSelected: (v) {
                    setState(() => _facilityCode = v ? 'ARV' : null);
                    _load();
                  },
                ),
                const SizedBox(width: AppSpacing.xs),
                FilterChip(
                  label: const Text('Blood Bank'),
                  selected: _bloodBankOnly,
                  onSelected: (v) {
                    setState(() => _bloodBankOnly = v);
                    _load();
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Expanded(
            child: _loading
                ? const StateView.loading()
                : _error != null
                    ? StateView.error(
                        message: _error,
                        onRetry: _load,
                        showEmergencyFallback: true,
                      )
                    : _hospitals.isEmpty
                        ? StateView.empty(onRetry: _load)
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: ListView.separated(
                              physics: const AlwaysScrollableScrollPhysics(),
                              keyboardDismissBehavior:
                                  ScrollViewKeyboardDismissBehavior.onDrag,
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.screenPadding,
                                AppSpacing.screenPadding,
                                AppSpacing.screenPadding,
                                AppSpacing.xl,
                              ),
                              itemCount: _hospitals.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: AppSpacing.cardGap),
                              itemBuilder: (context, index) {
                                final h = _hospitals[index];
                                return Card(
                                  child: InkWell(
                                    onTap: () => context.push(
                                      AppRoutes.hospitalDetailPath(h.id),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.all(
                                        AppSpacing.cardPadding,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              AppPhotoBox(
                                                imageUrl: h.photoUrl,
                                                fallbackAsset:
                                                    'assets/images/hospital_placeholder.svg',
                                                width: 72,
                                                height: 60,
                                              ),
                                              const SizedBox(
                                                width: AppSpacing.sm,
                                              ),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Row(
                                                      children: [
                                                        Expanded(
                                                          child: Text(
                                                            h.localizedName(
                                                              lang,
                                                            ),
                                                            style: Theme.of(
                                                              context,
                                                            )
                                                                .textTheme
                                                                .titleMedium
                                                                ?.copyWith(
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w700,
                                                                ),
                                                          ),
                                                        ),
                                                        if (h.distanceKm !=
                                                            null)
                                                          StatusBadge(
                                                            label:
                                                                l10n.distanceKm(
                                                              h.distanceKm!
                                                                  .toStringAsFixed(
                                                                1,
                                                              ),
                                                            ),
                                                            color: AppColors
                                                                .moduleHospital,
                                                          ),
                                                      ],
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      h.address,
                                                      style: Theme.of(context)
                                                          .textTheme
                                                          .bodySmall
                                                          ?.copyWith(
                                                            color: AppColors
                                                                .textSecondary,
                                                          ),
                                                      maxLines: 2,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: AppSpacing.xs),
                                          Wrap(
                                            spacing: AppSpacing.xs,
                                            runSpacing: 4,
                                            children: [
                                              StatusBadge(
                                                label:
                                                    'ICU: ${h.icuAvailable}',
                                                color: h.icuAvailable > 0
                                                    ? AppColors.success
                                                    : AppColors.error,
                                              ),
                                              StatusBadge(
                                                label:
                                                    'Beds: ${h.generalAvailable}',
                                                color: AppColors.info,
                                              ),
                                              if (h.hasBloodBank)
                                                const StatusBadge(
                                                  label: 'Blood Bank',
                                                  color: AppColors.moduleBlood,
                                                ),
                                              FreshnessBadge(
                                                updatedAt: h.bedsUpdatedAt,
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}

class HospitalDetailScreen extends ConsumerStatefulWidget {
  const HospitalDetailScreen({required this.hospitalId, super.key});

  final String hospitalId;

  @override
  ConsumerState<HospitalDetailScreen> createState() =>
      _HospitalDetailScreenState();
}

class _HospitalDetailScreenState extends ConsumerState<HospitalDetailScreen> {
  HospitalModel? _hospital;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final h = await ref
          .read(hospitalRepositoryProvider)
          .fetchHospitalDetail(widget.hospitalId);
      if (mounted) setState(() => _hospital = h);
    } catch (err) {
      if (mounted) setState(() => _error = err.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final h = _hospital;

    return Scaffold(
      appBar: AppBar(title: Text(h?.localizedName(lang) ?? l10n.navHospitals)),
      body: _loading
          ? const StateView.loading()
          : _error != null || h == null
              ? StateView.error(
                  message: _error,
                  onRetry: _load,
                  showEmergencyFallback: true,
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenPadding,
                      AppSpacing.screenPadding,
                      AppSpacing.screenPadding,
                      AppSpacing.xl,
                    ),
                    children: [
                      AppPhotoBox(
                        imageUrl: h.photoUrl,
                        fallbackAsset:
                            'assets/images/hospital_placeholder.svg',
                        height: 170,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        h.localizedName(lang),
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      h.address,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        if (h.phonePrimary.isNotEmpty)
                          Expanded(
                            child: CallButton(
                              phoneNumber:
                                  h.phoneEmergency ?? h.phonePrimary,
                              label: l10n.actionCall,
                            ),
                          ),
                        if (h.lat != null && h.lng != null) ...[
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: AppButton(
                              label: l10n.actionDirections,
                              icon: Icons.directions,
                              variant: AppButtonVariant.outlined,
                              onPressed: () =>
                                  openMapsDirections(h.lat!, h.lng!),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    SectionHeader(title: 'Beds (${h.beds.length})'),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: h.beds
                          .map(
                            (b) => Chip(
                              label: Text(
                                '${b.bedType.toUpperCase()}: ${b.availableBeds}/${b.totalBeds}',
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    if (h.bloodStock.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.lg),
                      const SectionHeader(title: 'Blood Bank Stock'),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: h.bloodStock
                            .map(
                              (s) => StatusBadge(
                                label: '${s.bloodGroup}: ${s.units}u',
                                color: s.units > 0
                                    ? AppColors.moduleBlood
                                    : AppColors.textSecondary,
                              ),
                            )
                            .toList(),
                      ),
                    ],
                    if (h.facilityNames.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.lg),
                      const SectionHeader(title: 'Facilities'),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: h.facilityNames
                            .map((f) => Chip(label: Text(f)))
                            .toList(),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    const HelplineStrip(),
                  ],
                ),
              ),
    );
  }
}

class HospitalRegistrationScreen extends ConsumerStatefulWidget {
  const HospitalRegistrationScreen({super.key});

  @override
  ConsumerState<HospitalRegistrationScreen> createState() =>
      _HospitalRegistrationScreenState();
}

class _HospitalRegistrationScreenState
    extends ConsumerState<HospitalRegistrationScreen> {
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emergencyPhoneController = TextEditingController();
  final _emailController = TextEditingController();
  String _districtCode = 'EKM';
  String _hospitalType = 'private';
  final Set<String> _facilities = <String>{'CASUALTY', 'ASV', 'ARV'};
  bool _submitting = false;
  String? _statusMessage;

  static const List<String> _keralaDistricts = [
    'TVM', 'KLM', 'PTA', 'ALP', 'KTM', 'IDK', 'EKM',
    'TSR', 'PKD', 'MLP', 'KKD', 'WYD', 'KNR', 'KSD',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _emergencyPhoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_nameController.text.trim().isEmpty ||
        _addressController.text.trim().isEmpty ||
        _phoneController.text.trim().isEmpty) {
      return;
    }
    setState(() {
      _submitting = true;
      _statusMessage = null;
    });
    try {
      final raw = _phoneController.text.replaceAll(RegExp(r'[^0-9+]'), '');
      final phone = raw.startsWith('+91') ? raw : '+91$raw';
      final loc =
          ref.read(currentLocationProvider).valueOrNull ?? UserLocation.keralaDefault;
      await ref.read(hospitalRepositoryProvider).registerHospital(
            nameEn: _nameController.text.trim(),
            districtCode: _districtCode,
            addressLine: _addressController.text.trim(),
            phone: phone,
            emergencyPhone: _emergencyPhoneController.text.trim(),
            email: _emailController.text.trim(),
            hospitalType: _hospitalType,
            lat: loc.lat,
            lng: loc.lng,
            facilityCodes: _facilities.toList(),
          );
      if (mounted) {
        setState(() {
          _statusMessage =
              'Registration submitted! Pending Superadmin verification.';
        });
      }
    } catch (err) {
      if (mounted) setState(() => _statusMessage = err.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: const Text('Hospital Registration')),
      body: SafeArea(
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenPadding,
            AppSpacing.screenPadding,
            AppSpacing.screenPadding,
            AppSpacing.xl,
          ),
          children: [
          if (_statusMessage != null) ...[
            Card(
              color: AppColors.secondaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Text(_statusMessage!),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(labelText: 'Hospital Name'),
          ),
          const SizedBox(height: AppSpacing.sm),
          DropdownButtonFormField<String>(
            initialValue: _districtCode,
            decoration: InputDecoration(labelText: l10n.districtLabel),
            items: _keralaDistricts
                .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                .toList(),
            onChanged: (v) => setState(() => _districtCode = v ?? 'EKM'),
          ),
          const SizedBox(height: AppSpacing.sm),
          DropdownButtonFormField<String>(
            initialValue: _hospitalType,
            decoration: const InputDecoration(labelText: 'Hospital Type'),
            items: const [
              DropdownMenuItem(value: 'private', child: Text('Private Hospital')),
              DropdownMenuItem(
                value: 'private_multispeciality',
                child: Text('Private Multispeciality'),
              ),
              DropdownMenuItem(value: 'general', child: Text('General Hospital')),
              DropdownMenuItem(value: 'district', child: Text('District Hospital')),
              DropdownMenuItem(value: 'medical_college', child: Text('Medical College')),
            ],
            onChanged: (v) => setState(() => _hospitalType = v ?? 'private'),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _addressController,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Full Address'),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Primary Phone',
              prefixText: '+91 ',
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _emergencyPhoneController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: '24x7 Casualty Phone (optional)',
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Email (optional)'),
          ),
          const SizedBox(height: AppSpacing.md),
          const SectionHeader(title: 'Emergency Facilities Available'),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final f in const ['CASUALTY', 'ICU', 'ASV', 'ARV', 'BLOOD_BANK', 'TRAUMA'])
                FilterChip(
                  label: Text(f),
                  selected: _facilities.contains(f),
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        _facilities.add(f);
                      } else {
                        _facilities.remove(f);
                      }
                    });
                  },
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            label: l10n.actionSubmit,
            isLoading: _submitting,
            onPressed: _submit,
          ),
        ],
      ),
      ),
    );
  }
}
