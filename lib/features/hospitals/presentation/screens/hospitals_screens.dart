import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:medkerala/core/l10n/app_localizations.dart';
import 'package:medkerala/core/location/location_provider.dart';
import 'package:medkerala/core/location/location_state.dart';
import 'package:medkerala/core/router/routes.dart';
import 'package:medkerala/core/theme/app_colors.dart';
import 'package:medkerala/core/theme/app_radius.dart';
import 'package:medkerala/core/theme/app_spacing.dart';
import 'package:medkerala/core/widgets/widgets.dart';
import 'package:medkerala/features/auth/data/auth_repository.dart';
import 'package:medkerala/features/auth/data/user_model.dart';
import 'package:medkerala/features/hospitals/data/hospital_repository.dart';
import 'package:share_plus/share_plus.dart';

class HospitalsScreen extends ConsumerStatefulWidget {
  const HospitalsScreen({super.key});

  @override
  ConsumerState<HospitalsScreen> createState() => _HospitalsScreenState();
}

class _HospitalsScreenState extends ConsumerState<HospitalsScreen> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  bool _is24x7 = false;
  bool _emergencyOnly = false;
  bool _icuOnly = false;
  bool _bloodBankOnly = false;
  String? _facilityCode;
  String? _ownership;
  String? _hospitalType;
  String? _specialtySlug;
  bool _loading = true;
  String? _error;
  List<HospitalModel> _hospitals = const [];
  List<SpecialtyItemModel> _specialties = const [];
  List<FacilityItemModel> _facilities = const [];

  int get _activeFilterCount {
    var count = 0;
    if (_is24x7) count++;
    if (_emergencyOnly) count++;
    if (_icuOnly) count++;
    if (_bloodBankOnly) count++;
    if (_facilityCode != null) count++;
    if (_ownership != null) count++;
    if (_hospitalType != null) count++;
    if (_specialtySlug != null) count++;
    return count;
  }

  @override
  void initState() {
    super.initState();
    _load();
    _loadMetadata();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadMetadata() async {
    try {
      final repo = ref.read(hospitalRepositoryProvider);
      final results = await Future.wait<dynamic>([
        repo.fetchSpecialties().catchError((_) => <SpecialtyItemModel>[]),
        repo.fetchFacilities().catchError((_) => <FacilityItemModel>[]),
      ]);
      if (mounted) {
        setState(() {
          _specialties = results[0] as List<SpecialtyItemModel>;
          _facilities = results[1] as List<FacilityItemModel>;
        });
      }
    } catch (_) {}
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final loc = ref.read(currentLocationProvider).valueOrNull ??
          UserLocation.keralaDefault;
      final list = await ref.read(hospitalRepositoryProvider).searchHospitals(
            lat: loc.lat,
            lng: loc.lng,
            query: _searchController.text,
            is24x7: _is24x7,
            emergencyOnly: _emergencyOnly,
            icuAvailable: _icuOnly,
            bloodBankOnly: _bloodBankOnly,
            facilityCode: _facilityCode,
            ownership: _ownership,
            hospitalType: _hospitalType,
            specialtySlug: _specialtySlug,
          );
      if (mounted) setState(() => _hospitals = list);
    } catch (err) {
      if (mounted) setState(() => _error = err.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _load);
  }

  void _clearAllFilters() {
    setState(() {
      _is24x7 = false;
      _emergencyOnly = false;
      _icuOnly = false;
      _bloodBankOnly = false;
      _facilityCode = null;
      _ownership = null;
      _hospitalType = null;
      _specialtySlug = null;
    });
    _load();
  }

  Future<void> _openFilterSheet() async {
    var tmp24x7 = _is24x7;
    var tmpEr = _emergencyOnly;
    var tmpIcu = _icuOnly;
    var tmpBlood = _bloodBankOnly;
    var tmpOwnership = _ownership;
    var tmpType = _hospitalType;
    var tmpSpec = _specialtySlug;
    var tmpFacility = _facilityCode;

    final applied = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.78,
            maxChildSize: 0.92,
            builder: (ctx, scrollCtrl) => Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.xs,
                  ),
                  child: Row(
                    children: [
                      Text(
                        context.l10n.actionFilter,
                        style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () {
                          setModalState(() {
                            tmp24x7 = false;
                            tmpEr = false;
                            tmpIcu = false;
                            tmpBlood = false;
                            tmpOwnership = null;
                            tmpType = null;
                            tmpSpec = null;
                            tmpFacility = null;
                          });
                        },
                        child: Text(context.l10n.actionClearAll),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView(
                    controller: scrollCtrl,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    children: [
                      const SectionHeader(title: 'Quick Requirements'),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: tmp24x7,
                        title: const Text('Open 24x7'),
                        onChanged: (v) => setModalState(() => tmp24x7 = v),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: tmpEr,
                        title: const Text('Emergency Department (Casualty)'),
                        onChanged: (v) => setModalState(() => tmpEr = v),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: tmpIcu,
                        title: const Text('ICU Beds Available Now'),
                        onChanged: (v) => setModalState(() => tmpIcu = v),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: tmpBlood,
                        title: const Text('Blood Bank'),
                        onChanged: (v) => setModalState(() => tmpBlood = v),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const SectionHeader(title: 'Ownership'),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: [
                          for (final entry in const [
                            ('government', 'Government'),
                            ('private', 'Private'),
                            ('cooperative', 'Cooperative'),
                            ('ngo', 'NGO'),
                          ])
                            ChoiceChip(
                              label: Text(entry.$2),
                              selected: tmpOwnership == entry.$1,
                              onSelected: (s) => setModalState(
                                () => tmpOwnership = s ? entry.$1 : null,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const SectionHeader(title: 'Hospital Type'),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: [
                          for (final entry in const [
                            ('medical_college', 'Medical College'),
                            ('general', 'General'),
                            ('district', 'District'),
                            ('taluk', 'Taluk'),
                            ('private_multispeciality', 'Multispeciality'),
                            ('private', 'Private'),
                          ])
                            ChoiceChip(
                              label: Text(entry.$2),
                              selected: tmpType == entry.$1,
                              onSelected: (s) => setModalState(
                                () => tmpType = s ? entry.$1 : null,
                              ),
                            ),
                        ],
                      ),
                      if (_specialties.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.md),
                        const SectionHeader(title: 'Specialty'),
                        const SizedBox(height: AppSpacing.xs),
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: _specialties
                              .map(
                                (s) => ChoiceChip(
                                  label: Text(s.name),
                                  selected: tmpSpec == s.slug,
                                  onSelected: (sel) => setModalState(
                                    () => tmpSpec = sel ? s.slug : null,
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ],
                      if (_facilities.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.md),
                        const SectionHeader(title: 'Critical Facility / Antidote'),
                        const SizedBox(height: AppSpacing.xs),
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: _facilities
                              .map(
                                (f) => ChoiceChip(
                                  label: Text(f.name),
                                  selected: tmpFacility == f.code,
                                  onSelected: (sel) => setModalState(
                                    () => tmpFacility = sel ? f.code : null,
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ],
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: AppButton(
                    label: 'Apply Filters',
                    onPressed: () => Navigator.of(ctx).pop(true),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (applied == true) {
      setState(() {
        _is24x7 = tmp24x7;
        _emergencyOnly = tmpEr;
        _icuOnly = tmpIcu;
        _bloodBankOnly = tmpBlood;
        _ownership = tmpOwnership;
        _hospitalType = tmpType;
        _specialtySlug = tmpSpec;
        _facilityCode = tmpFacility;
      });
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    ref.listen<AsyncValue<UserLocation>>(currentLocationProvider, (prev, next) {
      final p = prev?.valueOrNull;
      final n = next.valueOrNull;
      if (n != null && (p == null || p.lat != n.lat || p.lng != n.lng)) {
        _load();
      }
    });
    return Scaffold(
      appBar: AppBar(
        title: Text('${l10n.moduleHospitalsTitle} (${_hospitals.length})'),
        actions: [
          IconButton(
            tooltip: l10n.actionFilter,
            icon: Badge(
              isLabelVisible: _activeFilterCount > 0,
              label: Text('$_activeFilterCount'),
              child: const Icon(Icons.tune_rounded),
            ),
            onPressed: _openFilterSheet,
          ),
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
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    onSubmitted: (_) => _load(),
                    decoration: InputDecoration(
                      hintText: '${l10n.actionSearch} hospitals...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchController.clear();
                                _load();
                              },
                            )
                          : null,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                ActionChip(
                  avatar: const Icon(Icons.near_me, size: 16),
                  label: const Text('Nearest'),
                  onPressed: () async {
                    await ref.read(currentLocationProvider.notifier).refresh();
                    await _load();
                  },
                ),
              ],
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
                  label: const Text('24x7'),
                  selected: _is24x7,
                  onSelected: (v) {
                    setState(() => _is24x7 = v);
                    _load();
                  },
                ),
                const SizedBox(width: AppSpacing.xs),
                FilterChip(
                  label: const Text('Emergency ER'),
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
                  label: const Text('Rabies (ARV)'),
                  selected: _facilityCode == 'ARV',
                  onSelected: (v) {
                    setState(() => _facilityCode = v ? 'ARV' : null);
                    _load();
                  },
                ),
                const SizedBox(width: AppSpacing.xs),
                FilterChip(
                  label: const Text('Trauma'),
                  selected: _facilityCode == 'TRAUMA_CARE',
                  onSelected: (v) {
                    setState(() => _facilityCode = v ? 'TRAUMA_CARE' : null);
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
                if (_activeFilterCount > 0) ...[
                  const SizedBox(width: AppSpacing.xs),
                  TextButton(
                    onPressed: _clearAllFilters,
                    child: Text(l10n.actionClearAll),
                  ),
                ],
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
                        ? StateView.empty(onRetry: _clearAllFilters)
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: ListView.separated(
                              physics: const AlwaysScrollableScrollPhysics(),
                              keyboardDismissBehavior:
                                  ScrollViewKeyboardDismissBehavior.onDrag,
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.screenPadding,
                                AppSpacing.xs,
                                AppSpacing.screenPadding,
                                AppSpacing.xl,
                              ),
                              itemCount: _hospitals.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: AppSpacing.cardGap),
                              itemBuilder: (context, index) {
                                final h = _hospitals[index];
                                final callPhone =
                                    (h.phoneEmergency?.isNotEmpty ?? false)
                                        ? h.phoneEmergency!
                                        : h.phonePrimary;
                                return Card(
                                  child: InkWell(
                                    borderRadius: AppRadius.mdAll,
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
                                                height: 64,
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
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      '${h.displayOwnership} • ${h.displayType}',
                                                      style: Theme.of(context)
                                                          .textTheme
                                                          .labelSmall
                                                          ?.copyWith(
                                                            color: AppColors
                                                                .secondary,
                                                            fontWeight:
                                                                FontWeight.w600,
                                                          ),
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      h.fullAddress,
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
                                            spacing: AppSpacing.xxs,
                                            runSpacing: 4,
                                            children: [
                                              if (h.is24x7)
                                                const StatusBadge(
                                                  label: '24x7',
                                                  color: AppColors.success,
                                                ),
                                              if (h.hasEmergency)
                                                const StatusBadge(
                                                  label: 'Casualty',
                                                  color: AppColors.primary,
                                                ),
                                              StatusBadge(
                                                label:
                                                    'ICU: ${h.icuAvailable}',
                                                color: h.icuAvailable > 0
                                                    ? AppColors.success
                                                    : AppColors.textSecondary,
                                              ),
                                              if (h.hasBloodBank)
                                                const StatusBadge(
                                                  label: 'Blood Bank',
                                                  color: AppColors.moduleBlood,
                                                ),
                                              ...h.keyFacilities
                                                  .where(
                                                    (k) =>
                                                        k == 'ASV' ||
                                                        k == 'ARV' ||
                                                        k == 'TRAUMA_CARE' ||
                                                        k == 'STROKE_UNIT' ||
                                                        k == 'CATH_LAB',
                                                  )
                                                  .take(3)
                                                  .map(
                                                    (f) => StatusBadge(
                                                      label: f.replaceAll(
                                                        '_',
                                                        ' ',
                                                      ),
                                                      color: AppColors.info,
                                                    ),
                                                  ),
                                              FreshnessBadge(
                                                updatedAt: h.bedsUpdatedAt,
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: AppSpacing.sm),
                                          Row(
                                            children: [
                                              if (callPhone.isNotEmpty)
                                                Expanded(
                                                  child: CallButton(
                                                    phoneNumber: callPhone,
                                                    label: l10n.actionCall,
                                                    compact: true,
                                                  ),
                                                ),
                                              if (h.lat != null &&
                                                  h.lng != null) ...[
                                                if (callPhone.isNotEmpty)
                                                  const SizedBox(
                                                    width: AppSpacing.xs,
                                                  ),
                                                Expanded(
                                                  child: OutlinedButton.icon(
                                                    onPressed: () =>
                                                        openMapsDirections(
                                                      h.lat!,
                                                      h.lng!,
                                                    ),
                                                    icon: const Icon(
                                                      Icons.directions,
                                                      size: 18,
                                                    ),
                                                    label: Text(
                                                      l10n.actionDirections,
                                                    ),
                                                  ),
                                                ),
                                              ],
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
      final loc = ref.read(currentLocationProvider).valueOrNull;
      final h = await ref.read(hospitalRepositoryProvider).fetchHospitalDetail(
            widget.hospitalId,
            lat: loc?.lat,
            lng: loc?.lng,
          );
      if (mounted) setState(() => _hospital = h);
    } catch (err) {
      if (mounted) setState(() => _error = err.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _shareHospital(HospitalModel h, String lang) {
    final mapLink = (h.lat != null && h.lng != null)
        ? '\nDirections: https://www.google.com/maps/dir/?api=1&destination=${h.lat},${h.lng}'
        : '';
    final phone = (h.phoneEmergency?.isNotEmpty ?? false)
        ? h.phoneEmergency!
        : h.phonePrimary;
    Share.share(
      '${h.localizedName(lang)}\n${h.fullAddress}\nPhone: $phone$mapLink\n— Shared via Med Kerala',
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final h = _hospital;

    return Scaffold(
      appBar: AppBar(
        title: Text(h?.localizedName(lang) ?? l10n.navHospitals),
        actions: [
          if (h != null)
            IconButton(
              tooltip: l10n.actionShare,
              icon: const Icon(Icons.share_outlined),
              onPressed: () => _shareHospital(h, lang),
            ),
        ],
      ),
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
                        fallbackAsset: 'assets/images/hospital_placeholder.svg',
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
                        h.fullAddress,
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xxs,
                        runSpacing: 4,
                        children: [
                          StatusBadge(
                            label: h.displayOwnership,
                            color: AppColors.secondary,
                          ),
                          StatusBadge(
                            label: h.displayType,
                            color: AppColors.moduleHospital,
                          ),
                          if (h.is24x7)
                            const StatusBadge(
                              label: 'Open 24x7',
                              color: AppColors.success,
                            ),
                          if (h.hasEmergency)
                            const StatusBadge(
                              label: 'Emergency Dept',
                              color: AppColors.primary,
                            ),
                          if (h.hasBloodBank)
                            const StatusBadge(
                              label: 'Blood Bank',
                              color: AppColors.moduleBlood,
                            ),
                          FreshnessBadge(updatedAt: h.bedsUpdatedAt),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          if (h.phonePrimary.isNotEmpty ||
                              (h.phoneEmergency?.isNotEmpty ?? false))
                            Expanded(
                              child: CallButton(
                                phoneNumber:
                                    (h.phoneEmergency?.isNotEmpty ?? false)
                                        ? h.phoneEmergency!
                                        : h.phonePrimary,
                                label: (h.phoneEmergency?.isNotEmpty ?? false)
                                    ? 'Emergency Call'
                                    : l10n.actionCall,
                              ),
                            ),
                          if (h.lat != null && h.lng != null) ...[
                            const SizedBox(width: AppSpacing.xs),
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
                      const SizedBox(height: AppSpacing.md),

                      // Contact Info Card
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.cardPadding),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SectionHeader(title: 'Contact Information'),
                              const SizedBox(height: AppSpacing.xs),
                              if (h.phonePrimary.isNotEmpty)
                                _InfoRow(
                                  icon: Icons.phone_outlined,
                                  label: 'Main Phone',
                                  value: h.phonePrimary,
                                ),
                              if (h.phoneEmergency != null &&
                                  h.phoneEmergency!.isNotEmpty &&
                                  h.phoneEmergency != h.phonePrimary)
                                _InfoRow(
                                  icon: Icons.emergency_outlined,
                                  label: 'Casualty / ER',
                                  value: h.phoneEmergency!,
                                ),
                              if (h.email.isNotEmpty)
                                _InfoRow(
                                  icon: Icons.email_outlined,
                                  label: 'Email',
                                  value: h.email,
                                ),
                              if (h.website.isNotEmpty)
                                _InfoRow(
                                  icon: Icons.language_outlined,
                                  label: 'Website',
                                  value: h.website,
                                ),
                            ],
                          ),
                        ),
                      ),

                      // Beds Section
                      const SizedBox(height: AppSpacing.md),
                      SectionHeader(title: 'Bed Availability (${h.beds.length})'),
                      const SizedBox(height: AppSpacing.xs),
                      if (h.beds.isEmpty)
                        const Card(
                          child: Padding(
                            padding: EdgeInsets.all(AppSpacing.cardPadding),
                            child: Text(
                              'Live bed counts have not been reported by this hospital yet. Call directly to confirm ICU/bed availability.',
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          ),
                        )
                      else
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: h.beds.map((b) {
                            final ratio = b.totalBeds > 0
                                ? (b.availableBeds / b.totalBeds).clamp(0.0, 1.0)
                                : 0.0;
                            final color = b.availableBeds > 0
                                ? AppColors.success
                                : AppColors.error;
                            return SizedBox(
                              width: 154,
                              child: Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(AppSpacing.sm),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        b.bedType.toUpperCase(),
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${b.availableBeds} / ${b.totalBeds}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium
                                            ?.copyWith(
                                              color: color,
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                                      const SizedBox(height: 6),
                                      LinearProgressIndicator(
                                        value: ratio,
                                        color: color,
                                        backgroundColor:
                                            color.withValues(alpha: 0.15),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),

                      // Blood Stock Section
                      if (h.bloodStock.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.md),
                        const SectionHeader(title: 'Blood Bank Stock'),
                        const SizedBox(height: AppSpacing.xs),
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: h.bloodStock
                              .map(
                                (s) => StatusBadge(
                                  label:
                                      '${s.bloodGroup} (${s.component}): ${s.units}u',
                                  color: s.units > 0
                                      ? AppColors.moduleBlood
                                      : AppColors.textSecondary,
                                ),
                              )
                              .toList(),
                        ),
                      ],

                      // Specialties Section
                      if (h.specialtyNames.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.md),
                        SectionHeader(
                          title: 'Specialties (${h.specialtyNames.length})',
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: h.specialtyNames
                              .map(
                                (s) => Chip(
                                  avatar: const Icon(
                                    Icons.medical_information_outlined,
                                    size: 16,
                                    color: AppColors.moduleHospital,
                                  ),
                                  label: Text(s),
                                ),
                              )
                              .toList(),
                        ),
                      ],

                      // Facilities Section
                      if (h.facilities.isNotEmpty ||
                          h.facilityNames.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.md),
                        SectionHeader(
                          title:
                              'Facilities (${h.facilities.isNotEmpty ? h.facilities.length : h.facilityNames.length})',
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        if (h.facilities.isNotEmpty)
                          ...h.facilities.map(
                            (f) => Card(
                              margin:
                                  const EdgeInsets.only(bottom: AppSpacing.xxs),
                              child: ListTile(
                                dense: true,
                                leading: Icon(
                                  f.isAvailable
                                      ? Icons.check_circle
                                      : Icons.cancel_outlined,
                                  color: f.isAvailable
                                      ? AppColors.success
                                      : AppColors.textSecondary,
                                ),
                                title: Text(
                                  f.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  '${f.category.replaceAll('_', ' ').toUpperCase()}'
                                  '${f.quantity != null ? ' • Qty: ${f.quantity}' : ''}'
                                  '${f.notes.isNotEmpty ? ' • ${f.notes}' : ''}',
                                ),
                              ),
                            ),
                          )
                        else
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

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: AppSpacing.xs),
          Text(
            '$label: ',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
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
  final _localityController = TextEditingController();
  final _pincodeController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emergencyPhoneController = TextEditingController();
  final _emailController = TextEditingController();
  String _districtCode = 'EKM';
  String _hospitalType = 'private';
  String _ownership = 'private';
  bool _is24x7 = true;
  bool _hasEmergencyDept = true;
  final Set<String> _facilities = <String>{'EMERGENCY_DEPT', 'ICU', 'ASV', 'ARV'};
  List<DistrictModel> _districts = const [];
  bool _submitting = false;
  String? _statusMessage;

  static const List<(String, String)> _fallbackDistricts = [
    ('TVM', 'Thiruvananthapuram'),
    ('KLM', 'Kollam'),
    ('PTA', 'Pathanamthitta'),
    ('ALP', 'Alappuzha'),
    ('KTM', 'Kottayam'),
    ('IDK', 'Idukki'),
    ('EKM', 'Ernakulam'),
    ('TSR', 'Thrissur'),
    ('PKD', 'Palakkad'),
    ('MLP', 'Malappuram'),
    ('KKD', 'Kozhikode'),
    ('WYD', 'Wayanad'),
    ('KNR', 'Kannur'),
    ('KSD', 'Kasaragod'),
  ];

  static const List<(String, String)> _facilityOptions = [
    ('EMERGENCY_DEPT', 'Emergency Dept'),
    ('ICU', 'ICU'),
    ('ASV', 'Anti-Snake Venom (ASV)'),
    ('ARV', 'Anti-Rabies (ARV)'),
    ('BLOOD_BANK', 'Blood Bank'),
    ('TRAUMA_CARE', 'Trauma Care'),
    ('CT_SCAN', 'CT Scan'),
    ('VENTILATOR', 'Ventilator'),
    ('LABOUR_ROOM', 'Labour Room'),
    ('CATH_LAB', 'Cath Lab'),
  ];

  @override
  void initState() {
    super.initState();
    _loadDistricts();
  }

  Future<void> _loadDistricts() async {
    try {
      final list = await ref.read(authRepositoryProvider).fetchDistricts();
      if (mounted && list.isNotEmpty) setState(() => _districts = list);
    } catch (_) {}
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _localityController.dispose();
    _pincodeController.dispose();
    _phoneController.dispose();
    _emergencyPhoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_nameController.text.trim().isEmpty ||
        _addressController.text.trim().isEmpty ||
        _phoneController.text.trim().isEmpty) {
      setState(() => _statusMessage = context.l10n.errValidation);
      return;
    }
    setState(() {
      _submitting = true;
      _statusMessage = null;
    });
    try {
      final raw = _phoneController.text.replaceAll(RegExp(r'[^0-9+]'), '');
      final phone = raw.startsWith('+91') ? raw : '+91$raw';
      final loc = ref.read(currentLocationProvider).valueOrNull ??
          UserLocation.keralaDefault;
      await ref.read(hospitalRepositoryProvider).registerHospital(
            nameEn: _nameController.text.trim(),
            districtCode: _districtCode,
            addressLine: _addressController.text.trim(),
            locality: _localityController.text.trim(),
            pincode: _pincodeController.text.trim(),
            phone: phone,
            emergencyPhone: _emergencyPhoneController.text.trim(),
            email: _emailController.text.trim(),
            hospitalType: _hospitalType,
            ownership: _ownership,
            is24x7: _is24x7,
            hasEmergencyDept: _hasEmergencyDept,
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
    final lang = Localizations.localeOf(context).languageCode;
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
              decoration: const InputDecoration(labelText: 'Hospital Name *'),
            ),
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<String>(
              initialValue: _districtCode,
              decoration: InputDecoration(labelText: l10n.districtLabel),
              items: _districts.isNotEmpty
                  ? _districts
                      .map(
                        (d) => DropdownMenuItem(
                          value: d.code,
                          child: Text(d.localizedName(lang)),
                        ),
                      )
                      .toList()
                  : _fallbackDistricts
                      .map(
                        (d) => DropdownMenuItem(
                          value: d.$1,
                          child: Text('${d.$2} (${d.$1})'),
                        ),
                      )
                      .toList(),
              onChanged: (v) => setState(() => _districtCode = v ?? 'EKM'),
            ),
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<String>(
              initialValue: _ownership,
              decoration: const InputDecoration(labelText: 'Ownership'),
              items: const [
                DropdownMenuItem(value: 'private', child: Text('Private')),
                DropdownMenuItem(value: 'government', child: Text('Government')),
                DropdownMenuItem(
                  value: 'cooperative',
                  child: Text('Cooperative'),
                ),
                DropdownMenuItem(value: 'ngo', child: Text('NGO / Charitable')),
              ],
              onChanged: (v) => setState(() => _ownership = v ?? 'private'),
            ),
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<String>(
              initialValue: _hospitalType,
              decoration: const InputDecoration(labelText: 'Hospital Type'),
              items: const [
                DropdownMenuItem(
                  value: 'private',
                  child: Text('Private Hospital'),
                ),
                DropdownMenuItem(
                  value: 'private_multispeciality',
                  child: Text('Private Multispeciality'),
                ),
                DropdownMenuItem(
                  value: 'general',
                  child: Text('General Hospital'),
                ),
                DropdownMenuItem(
                  value: 'district',
                  child: Text('District Hospital'),
                ),
                DropdownMenuItem(
                  value: 'taluk',
                  child: Text('Taluk Hospital'),
                ),
                DropdownMenuItem(
                  value: 'medical_college',
                  child: Text('Medical College'),
                ),
              ],
              onChanged: (v) => setState(() => _hospitalType = v ?? 'private'),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _addressController,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Full Address *'),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _localityController,
                    decoration: const InputDecoration(labelText: 'Locality / Town'),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: TextField(
                    controller: _pincodeController,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    decoration: const InputDecoration(
                      labelText: 'Pincode',
                      counterText: '',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Primary Phone *',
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
            const SizedBox(height: AppSpacing.xs),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _is24x7,
              title: const Text('Open 24x7'),
              onChanged: (v) => setState(() => _is24x7 = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _hasEmergencyDept,
              title: const Text('Has Emergency / Casualty Department'),
              onChanged: (v) => setState(() => _hasEmergencyDept = v),
            ),
            const SizedBox(height: AppSpacing.sm),
            const SectionHeader(title: 'Emergency Facilities Available'),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final f in _facilityOptions)
                  FilterChip(
                    label: Text(f.$2),
                    selected: _facilities.contains(f.$1),
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _facilities.add(f.$1);
                        } else {
                          _facilities.remove(f.$1);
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
