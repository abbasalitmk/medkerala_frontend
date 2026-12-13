import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:medkerala/core/errors/app_exception.dart';
import 'package:medkerala/core/l10n/app_localizations.dart';
import 'package:medkerala/core/location/location_provider.dart';
import 'package:medkerala/core/location/location_state.dart';
import 'package:medkerala/core/router/routes.dart';
import 'package:medkerala/core/router/session_provider.dart';
import 'package:medkerala/core/theme/app_colors.dart';
import 'package:medkerala/core/theme/app_radius.dart';
import 'package:medkerala/core/theme/app_spacing.dart';
import 'package:medkerala/core/widgets/widgets.dart';
import 'package:medkerala/features/blood/data/blood_repository.dart';
import 'package:medkerala/features/hospitals/data/hospital_repository.dart';

class BloodHubScreen extends ConsumerStatefulWidget {
  const BloodHubScreen({super.key});

  @override
  ConsumerState<BloodHubScreen> createState() => _BloodHubScreenState();
}

class _BloodHubScreenState extends ConsumerState<BloodHubScreen> {
  String _selectedGroup = 'ALL';
  DonorProfileModel? _myDonor;
  DonorEligibilityModel? _eligibility;
  List<DonorProfileModel> _donors = const [];
  List<HospitalModel> _bloodBanks = const [];
  List<BloodRequestModel> _nearbyRequests = const [];
  List<BloodRequestModel> _myRequests = const [];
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
      final repo = ref.read(bloodRepositoryProvider);
      final hospitalRepo = ref.read(hospitalRepositoryProvider);
      final loc = ref.read(currentLocationProvider).valueOrNull ??
          UserLocation.keralaDefault;
      final results = await Future.wait<dynamic>([
        repo.fetchMyDonorProfile(),
        repo.fetchEligibility(),
        repo
            .searchDonors(
              bloodGroup: _selectedGroup == 'ALL' ? null : _selectedGroup,
              lat: loc.lat,
              lng: loc.lng,
            )
            .catchError((_) => <DonorProfileModel>[]),
        hospitalRepo
            .fetchBloodBanks(lat: loc.lat, lng: loc.lng)
            .catchError((_) => <HospitalModel>[]),
        repo
            .fetchNearbyRequests(lat: loc.lat, lng: loc.lng)
            .catchError((_) => <BloodRequestModel>[]),
        repo.fetchMyRequests().catchError((_) => <BloodRequestModel>[]),
      ]);
      if (mounted) {
        setState(() {
          _myDonor = results[0] as DonorProfileModel?;
          _eligibility = results[1] as DonorEligibilityModel?;
          _donors = results[2] as List<DonorProfileModel>;
          _bloodBanks = results[3] as List<HospitalModel>;
          _nearbyRequests = results[4] as List<BloodRequestModel>;
          _myRequests = results[5] as List<BloodRequestModel>;
        });
      }
    } catch (err) {
      if (mounted) setState(() => _error = err.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleAvailability(bool value) async {
    final prev = _myDonor;
    if (prev == null) return;
    try {
      final updated =
          await ref.read(bloodRepositoryProvider).setAvailability(value);
      if (mounted) setState(() => _myDonor = updated);
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err.toString())),
      );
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
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.moduleBloodTitle),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              const Tab(text: 'Donors'),
              Tab(text: '${l10n.bloodBanksTab} (${_bloodBanks.length})'),
              Tab(text: 'Nearby (${_nearbyRequests.length})'),
              Tab(text: 'My Requests (${_myRequests.length})'),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () =>
              context.push(AppRoutes.bloodRequestNew).then((_) => _load()),
          icon: const Icon(Icons.add),
          label: const Text('Request Blood'),
        ),
        body: _loading
            ? const StateView.loading()
            : _error != null
                ? StateView.error(message: _error, onRetry: _load)
                : TabBarView(
                    children: [
                      // TAB 1: Donors & Donor Profile
                      RefreshIndicator(
                        onRefresh: _load,
                        child: ListView(
                          primary: false,
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.screenPadding,
                            AppSpacing.screenPadding,
                            AppSpacing.screenPadding,
                            96,
                          ),
                          children: [
                            const AppBannerArtwork(
                              assetPath: 'assets/images/blood_banner.svg',
                              height: 100,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(
                                  AppSpacing.cardPadding,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        CircleAvatar(
                                          backgroundColor: AppColors.moduleBlood
                                              .withValues(alpha: 0.14),
                                          child: _myDonor != null
                                              ? Text(
                                                  _myDonor!.bloodGroup,
                                                  style: const TextStyle(
                                                    color: AppColors.moduleBlood,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                )
                                              : const Icon(
                                                  Icons.volunteer_activism,
                                                  color: AppColors.moduleBlood,
                                                ),
                                        ),
                                        const SizedBox(width: AppSpacing.sm),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                _myDonor != null
                                                    ? 'Blood Donor (${_myDonor!.bloodGroup})'
                                                    : l10n.registerAsDonorPrompt,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .titleMedium
                                                    ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                _myDonor != null
                                                    ? (_myDonor!.isEligible
                                                        ? '${_myDonor!.totalDonations} donations • ${_myDonor!.isAvailable ? 'Available' : 'Paused'}'
                                                        : 'Next eligible: ${_myDonor!.nextEligibleDate ?? 'Pending'}')
                                                    : 'Join Kerala voluntary blood donor network',
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .bodySmall
                                                    ?.copyWith(
                                                      color: AppColors
                                                          .textSecondary,
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (_myDonor != null)
                                          Switch(
                                            value: _myDonor!.isAvailable,
                                            onChanged: _toggleAvailability,
                                          ),
                                      ],
                                    ),
                                    if (_eligibility != null &&
                                        !_eligibility!.isEligible &&
                                        _eligibility!.reasons.isNotEmpty) ...[
                                      const SizedBox(height: AppSpacing.xs),
                                      Wrap(
                                        spacing: AppSpacing.xxs,
                                        children: _eligibility!.reasons
                                            .map(
                                              (r) => StatusBadge(
                                                label: r.replaceAll('_', ' '),
                                                color: AppColors.warning,
                                              ),
                                            )
                                            .toList(),
                                      ),
                                    ],
                                    const SizedBox(height: AppSpacing.sm),
                                    SizedBox(
                                      width: double.infinity,
                                      child: OutlinedButton.icon(
                                        onPressed: () => context
                                            .push(AppRoutes.donorRegister)
                                            .then((_) => _load()),
                                        icon: Icon(
                                          _myDonor != null
                                              ? Icons.edit_outlined
                                              : Icons.volunteer_activism,
                                          size: 18,
                                        ),
                                        label: Text(
                                          _myDonor != null
                                              ? 'Manage Donor Profile & Donations'
                                              : l10n.registerAsDonorPrompt,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            const Row(
                              children: [
                                Expanded(
                                  child: SectionHeader(title: 'Find Compatible Donors'),
                                ),
                                StatusBadge(
                                  label: 'Nearest First',
                                  color: AppColors.secondary,
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Wrap(
                              spacing: AppSpacing.xs,
                              runSpacing: AppSpacing.xs,
                              children: ['ALL', ...kBloodGroups]
                                  .map(
                                    (bg) => ChoiceChip(
                                      label: Text(bg == 'ALL' ? 'All Groups' : bg),
                                      selected: _selectedGroup == bg,
                                      onSelected: (_) {
                                        setState(() => _selectedGroup = bg);
                                        _load();
                                      },
                                    ),
                                  )
                                  .toList(),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Container(
                              padding: const EdgeInsets.all(AppSpacing.sm),
                              decoration: BoxDecoration(
                                color: AppColors.secondaryContainer
                                    .withValues(alpha: 0.45),
                                borderRadius: AppRadius.mdAll,
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.privacy_tip_outlined,
                                    color: AppColors.secondary,
                                    size: 20,
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  const Expanded(
                                    child: Text(
                                      'Donor phone numbers stay private. Create a blood request to notify compatible donors.',
                                      style: TextStyle(fontSize: 12),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () => context
                                        .push(AppRoutes.bloodRequestNew)
                                        .then((_) => _load()),
                                    child: const Text('Request'),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            if (_donors.isEmpty)
                              StateView.empty(
                                title: _selectedGroup == 'ALL'
                                    ? 'No available donors registered yet'
                                    : 'No $_selectedGroup donors available right now',
                                message:
                                    'Create a blood request so Med Kerala notifies matching donors automatically.',
                                onRetry: _load,
                              )
                            else
                              ..._donors.map(
                                (d) => Card(
                                  child: ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor: AppColors.moduleBlood
                                          .withValues(alpha: 0.12),
                                      child: Text(
                                        d.bloodGroup,
                                        style: const TextStyle(
                                          color: AppColors.moduleBlood,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    title: Text(
                                      d.displayName ?? 'Verified Donor',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    subtitle: Text(
                                      d.distanceBand ??
                                          (d.distanceKm != null
                                              ? l10n.distanceKm(
                                                  d.distanceKm!
                                                      .toStringAsFixed(1),
                                                )
                                              : (d.districtName ?? 'Kerala')),
                                    ),
                                    trailing: StatusBadge(
                                      label: d.isVerified
                                          ? 'Verified'
                                          : 'Privacy Protected',
                                      color: d.isVerified
                                          ? AppColors.success
                                          : AppColors.secondary,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),

                      // TAB 2: Blood Banks (wired to GET /blood-banks/)
                      RefreshIndicator(
                        onRefresh: _load,
                        child: _bloodBanks.isEmpty
                            ? StateView.empty(onRetry: _load)
                            : ListView.builder(
                                primary: false,
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.fromLTRB(
                                  AppSpacing.screenPadding,
                                  AppSpacing.screenPadding,
                                  AppSpacing.screenPadding,
                                  96,
                                ),
                                itemCount: _bloodBanks.length,
                                itemBuilder: (context, index) {
                                  final bb = _bloodBanks[index];
                                  return Card(
                                    margin: const EdgeInsets.only(
                                      bottom: AppSpacing.sm,
                                    ),
                                    child: InkWell(
                                      borderRadius: AppRadius.mdAll,
                                      onTap: () => context.push(
                                        AppRoutes.hospitalDetailPath(bb.id),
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
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    bb.localizedName(lang),
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .titleMedium
                                                        ?.copyWith(
                                                          fontWeight:
                                                              FontWeight.w700,
                                                        ),
                                                  ),
                                                ),
                                                if (bb.distanceKm != null)
                                                  StatusBadge(
                                                    label: l10n.distanceKm(
                                                      bb.distanceKm!
                                                          .toStringAsFixed(1),
                                                    ),
                                                    color: AppColors.moduleBlood,
                                                  ),
                                              ],
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              bb.fullAddress,
                                              style: const TextStyle(
                                                color: AppColors.textSecondary,
                                                fontSize: 13,
                                              ),
                                            ),
                                            const SizedBox(height: AppSpacing.xs),
                                            Wrap(
                                              spacing: AppSpacing.xxs,
                                              runSpacing: 4,
                                              children: [
                                                StatusBadge(
                                                  label: bb.displayOwnership,
                                                  color: AppColors.secondary,
                                                ),
                                                if (bb.is24x7)
                                                  const StatusBadge(
                                                    label: '24x7',
                                                    color: AppColors.success,
                                                  ),
                                                FreshnessBadge(
                                                  updatedAt: bb.bedsUpdatedAt,
                                                ),
                                              ],
                                            ),
                                            if (bb.bloodStock.isNotEmpty) ...[
                                              const SizedBox(
                                                height: AppSpacing.xs,
                                              ),
                                              Wrap(
                                                spacing: 4,
                                                runSpacing: 4,
                                                children: bb.bloodStock
                                                    .take(8)
                                                    .map(
                                                      (s) => StatusBadge(
                                                        label:
                                                            '${s.bloodGroup}: ${s.units}u',
                                                        color: s.units > 0
                                                            ? AppColors
                                                                .moduleBlood
                                                            : AppColors
                                                                .textSecondary,
                                                      ),
                                                    )
                                                    .toList(),
                                              ),
                                            ],
                                            const SizedBox(height: AppSpacing.sm),
                                            Row(
                                              children: [
                                                if (bb.phonePrimary.isNotEmpty)
                                                  Expanded(
                                                    child: CallButton(
                                                      phoneNumber:
                                                          bb.phonePrimary,
                                                      label: l10n.actionCall,
                                                      compact: true,
                                                    ),
                                                  ),
                                                if (bb.lat != null &&
                                                    bb.lng != null) ...[
                                                  const SizedBox(
                                                    width: AppSpacing.xs,
                                                  ),
                                                  Expanded(
                                                    child: OutlinedButton.icon(
                                                      onPressed: () =>
                                                          openMapsDirections(
                                                        bb.lat!,
                                                        bb.lng!,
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

                      // TAB 3: Nearby Blood Requests
                      RefreshIndicator(
                        onRefresh: _load,
                        child: _nearbyRequests.isEmpty
                            ? StateView.empty(onRetry: _load)
                            : ListView.builder(
                                primary: false,
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.fromLTRB(
                                  AppSpacing.screenPadding,
                                  AppSpacing.screenPadding,
                                  AppSpacing.screenPadding,
                                  96,
                                ),
                                itemCount: _nearbyRequests.length,
                                itemBuilder: (context, index) {
                                  final r = _nearbyRequests[index];
                                  return _BloodRequestCard(
                                    request: r,
                                    onTap: () => context
                                        .push(
                                          AppRoutes.bloodRequestDetailPath(
                                            r.id,
                                          ),
                                        )
                                        .then((_) => _load()),
                                  );
                                },
                              ),
                      ),

                      // TAB 4: My Blood Requests
                      RefreshIndicator(
                        onRefresh: _load,
                        child: _myRequests.isEmpty
                            ? StateView.empty(
                                title: 'No blood requests yet',
                                message:
                                    'Tap "Request Blood" below to send an urgent alert to compatible donors nearby.',
                                onRetry: _load,
                              )
                            : ListView.builder(
                                primary: false,
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.fromLTRB(
                                  AppSpacing.screenPadding,
                                  AppSpacing.screenPadding,
                                  AppSpacing.screenPadding,
                                  96,
                                ),
                                itemCount: _myRequests.length,
                                itemBuilder: (context, index) {
                                  final r = _myRequests[index];
                                  return _BloodRequestCard(
                                    request: r,
                                    onTap: () => context
                                        .push(
                                          AppRoutes.bloodRequestDetailPath(
                                            r.id,
                                          ),
                                        )
                                        .then((_) => _load()),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
      ),
    );
  }
}

class _BloodRequestCard extends StatelessWidget {
  const _BloodRequestCard({required this.request, required this.onTap});

  final BloodRequestModel request;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final urgencyColor = request.urgency == 'critical'
        ? AppColors.urgencyCritical
        : request.urgency == 'urgent'
            ? AppColors.urgencyUrgent
            : AppColors.urgencyPlanned;
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.moduleBlood,
          child: Text(
            request.bloodGroup,
            style: const TextStyle(
              color: AppColors.onPrimary,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
        ),
        title: Text(
          '${request.hospitalName} (${request.unitsFulfilled}/${request.unitsNeeded}u)',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '${request.patientName} • ${request.componentLabel} • ${request.urgency.toUpperCase()}',
        ),
        trailing: StatusBadge(
          label: request.status.replaceAll('_', ' ').toUpperCase(),
          color: urgencyColor,
        ),
        onTap: onTap,
      ),
    );
  }
}

class BloodRequestFormScreen extends ConsumerStatefulWidget {
  const BloodRequestFormScreen({super.key});

  @override
  ConsumerState<BloodRequestFormScreen> createState() =>
      _BloodRequestFormScreenState();
}

class _BloodRequestFormScreenState
    extends ConsumerState<BloodRequestFormScreen> {
  String _bloodGroup = 'O+';
  String _component = 'whole_blood';
  String _urgency = 'urgent';
  int _units = 1;
  final _patientController = TextEditingController();
  final _patientAgeController = TextEditingController();
  final _hospitalController = TextEditingController();
  final _addressController = TextEditingController();
  final _contactNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _notesController = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final user = ref.read(sessionProvider).user;
    _contactNameController.text =
        (user != null && !user.isGuest && user.fullName.isNotEmpty)
            ? user.fullName
            : '';
    _phoneController.text = user?.phone ?? '';
  }

  @override
  void dispose() {
    _patientController.dispose();
    _patientAgeController.dispose();
    _hospitalController.dispose();
    _addressController.dispose();
    _contactNameController.dispose();
    _phoneController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_patientController.text.trim().isEmpty ||
        _hospitalController.text.trim().isEmpty ||
        _contactNameController.text.trim().isEmpty ||
        _phoneController.text.trim().isEmpty) {
      setState(() => _error = context.l10n.errValidation);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final raw = _phoneController.text.replaceAll(RegExp(r'[^0-9+]'), '');
      final phone = raw.startsWith('+91') ? raw : '+91$raw';
      final loc = ref.read(currentLocationProvider).valueOrNull ??
          UserLocation.keralaDefault;
      final created =
          await ref.read(bloodRepositoryProvider).createBloodRequest(
                bloodGroup: _bloodGroup,
                component: _component,
                unitsNeeded: _units,
                urgency: _urgency,
                patientName: _patientController.text.trim(),
                patientAge: int.tryParse(_patientAgeController.text.trim()),
                hospitalName: _hospitalController.text.trim(),
                address: _addressController.text.trim().isEmpty
                    ? loc.address
                    : _addressController.text.trim(),
                contactName: _contactNameController.text.trim(),
                contactPhone: phone,
                lat: loc.lat,
                lng: loc.lng,
                notes: _notesController.text.trim(),
              );
      if (mounted) {
        context.pushReplacement(AppRoutes.bloodRequestDetailPath(created.id));
      }
    } on AppException catch (err) {
      if (mounted) {
        setState(() => _error = context.l10n.messageForErrorCode(err.code));
      }
    } catch (err) {
      if (mounted) setState(() => _error = err.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: const Text('New Blood Request')),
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
            if (_error != null) ...[
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer,
                  borderRadius: AppRadius.mdAll,
                ),
                child: Text(
                  _error!,
                  style: const TextStyle(color: AppColors.onPrimaryContainer),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            const SectionHeader(title: 'Blood Group *'),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: kBloodGroups
                  .map(
                    (bg) => ChoiceChip(
                      label: Text(bg),
                      selected: _bloodGroup == bg,
                      onSelected: (_) => setState(() => _bloodGroup = bg),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              initialValue: _component,
              decoration: const InputDecoration(labelText: 'Blood Component'),
              items: kBloodComponents
                  .map(
                    (c) => DropdownMenuItem(value: c.$1, child: Text(c.$2)),
                  )
                  .toList(),
              onChanged: (v) =>
                  setState(() => _component = v ?? 'whole_blood'),
            ),
            const SizedBox(height: AppSpacing.sm),
            const SectionHeader(title: 'Urgency'),
            const SizedBox(height: AppSpacing.xs),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'critical', label: Text('Critical')),
                ButtonSegment(value: 'urgent', label: Text('Urgent')),
                ButtonSegment(value: 'planned', label: Text('Planned')),
              ],
              selected: <String>{_urgency},
              onSelectionChanged: (s) => setState(() => _urgency = s.first),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                const Text(
                  'Units Needed:',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: _units > 1 ? () => setState(() => _units--) : null,
                ),
                Text('$_units', style: Theme.of(context).textTheme.titleMedium),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed:
                      _units < 10 ? () => setState(() => _units++) : null,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _patientController,
                    decoration:
                        const InputDecoration(labelText: 'Patient Name *'),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: TextField(
                    controller: _patientAgeController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Age'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _hospitalController,
              decoration: const InputDecoration(labelText: 'Hospital Name *'),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _addressController,
              decoration: const InputDecoration(
                labelText: 'Hospital Address / Locality',
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _contactNameController,
              decoration:
                  const InputDecoration(labelText: 'Attender / Contact Name *'),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Contact Phone *',
                prefixText: '+91 ',
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _notesController,
              maxLines: 2,
              decoration:
                  const InputDecoration(labelText: 'Additional Notes (optional)'),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: l10n.actionSubmit,
              isLoading: _saving,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class BloodRequestDetailScreen extends ConsumerStatefulWidget {
  const BloodRequestDetailScreen({required this.requestId, super.key});

  final String requestId;

  @override
  ConsumerState<BloodRequestDetailScreen> createState() =>
      _BloodRequestDetailScreenState();
}

class _BloodRequestDetailScreenState
    extends ConsumerState<BloodRequestDetailScreen> {
  BloodRequestModel? _req;
  List<DonorResponseModel> _responses = const [];
  bool _loading = true;
  bool _actionLoading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final repo = ref.read(bloodRepositoryProvider);
      final req = await repo.fetchRequestDetail(widget.requestId);
      List<DonorResponseModel> responses = const [];
      try {
        responses = await repo.fetchRequestResponses(widget.requestId);
      } catch (_) {}
      if (mounted) {
        setState(() {
          _req = req;
          _responses = responses;
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _respond(String action) async {
    final r = _req;
    if (r == null) return;
    setState(() => _actionLoading = true);
    try {
      await ref.read(bloodRepositoryProvider).respondToRequest(
            requestId: r.id,
            action: action,
          );
      await _load();
    } on AppException catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.messageForErrorCode(err.code))),
      );
    } finally {
      if (mounted) setState(() => _actionLoading = false);
    }
  }

  Future<void> _showFulfilDialog(BloodRequestModel r) async {
    var units = r.unitsNeeded;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Mark Request Fulfilled'),
          content: Row(
            children: [
              const Text('Units received:'),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.remove_circle_outline),
                onPressed: units > 1 ? () => setDialogState(() => units--) : null,
              ),
              Text('$units', style: Theme.of(ctx).textTheme.titleMedium),
              IconButton(
                icon: const Icon(Icons.add_circle_outline),
                onPressed:
                    units < r.unitsNeeded + 2 ? () => setDialogState(() => units++) : null,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(context.l10n.actionCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(context.l10n.actionConfirm),
            ),
          ],
        ),
      ),
    );
    if (confirmed == true) {
      final acceptedIds = _responses
          .where((resp) => resp.status == 'accepted')
          .map((resp) => resp.id)
          .toList();
      await ref.read(bloodRepositoryProvider).fulfilRequest(
            r.id,
            unitsFulfilled: units,
            donorResponseIds: acceptedIds,
          );
      await _load();
    }
  }

  Future<void> _cancelRequest(BloodRequestModel r) async {
    final reasonCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Blood Request'),
        content: TextField(
          controller: reasonCtrl,
          decoration: const InputDecoration(labelText: 'Reason (optional)'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(context.l10n.actionBack),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(context.l10n.actionConfirm),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref
          .read(bloodRepositoryProvider)
          .cancelRequest(r.id, reason: reasonCtrl.text.trim());
      await _load();
    }
    reasonCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final r = _req;
    return Scaffold(
      appBar: AppBar(title: Text('Blood Request ${r?.bloodGroup ?? ''}')),
      body: _loading
          ? const StateView.loading()
          : r == null
              ? StateView.empty(onRetry: _load)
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
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.cardPadding),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${r.bloodGroup} • ${r.unitsFulfilled}/${r.unitsNeeded} units',
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineSmall
                                          ?.copyWith(
                                            color: AppColors.moduleBlood,
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                  ),
                                  StatusBadge(
                                    label: r.status
                                        .replaceAll('_', ' ')
                                        .toUpperCase(),
                                    color: r.isClosed
                                        ? AppColors.success
                                        : AppColors.urgencyCritical,
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              LinearProgressIndicator(
                                value: r.unitsNeeded > 0
                                    ? (r.unitsFulfilled / r.unitsNeeded)
                                        .clamp(0.0, 1.0)
                                    : 0,
                                color: AppColors.moduleBlood,
                                backgroundColor: AppColors.moduleBlood
                                    .withValues(alpha: 0.14),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text('Component: ${r.componentLabel}'),
                              Text('Hospital: ${r.hospitalName}'),
                              if (r.address.isNotEmpty)
                                Text('Address: ${r.address}'),
                              Text(
                                'Patient: ${r.patientName}'
                                '${r.patientAge != null ? ' (${r.patientAge} yrs)' : ''}',
                              ),
                              Text(
                                'Notified: ${r.notifiedCount} donors • Accepted: ${r.acceptedCount}',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              if (r.notes != null && r.notes!.isNotEmpty) ...[
                                const SizedBox(height: AppSpacing.xs),
                                Text('Notes: ${r.notes}'),
                              ],
                              if (r.contactPhone != null &&
                                  r.contactPhone!.isNotEmpty) ...[
                                const SizedBox(height: AppSpacing.sm),
                                Row(
                                  children: [
                                    Expanded(
                                      child: CallButton(
                                        phoneNumber: r.contactPhone!,
                                        label: r.contactName != null &&
                                                r.contactName!.isNotEmpty
                                            ? 'Call ${r.contactName}'
                                            : l10n.actionCall,
                                      ),
                                    ),
                                    if (r.lat != null && r.lng != null) ...[
                                      const SizedBox(width: AppSpacing.xs),
                                      OutlinedButton.icon(
                                        onPressed: () =>
                                            openMapsDirections(r.lat!, r.lng!),
                                        icon: const Icon(Icons.directions),
                                        label: Text(l10n.actionDirections),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (!r.isClosed) ...[
                        if (r.isMine)
                          Row(
                            children: [
                              Expanded(
                                child: AppButton(
                                  label: 'Mark Fulfilled',
                                  variant: AppButtonVariant.secondary,
                                  onPressed: () => _showFulfilDialog(r),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Expanded(
                                child: AppButton(
                                  label: l10n.actionCancel,
                                  variant: AppButtonVariant.outlined,
                                  onPressed: () => _cancelRequest(r),
                                ),
                              ),
                            ],
                          )
                        else if (r.myResponse != null &&
                            r.myResponse!.isNotEmpty)
                          Card(
                            color: AppColors.secondaryContainer,
                            child: ListTile(
                              leading: const Icon(
                                Icons.check_circle,
                                color: AppColors.secondary,
                              ),
                              title: Text(
                                'Your response: ${r.myResponse!.toUpperCase()}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          )
                        else
                          Row(
                            children: [
                              Expanded(
                                child: AppButton(
                                  label: 'I Can Donate',
                                  variant: AppButtonVariant.secondary,
                                  isLoading: _actionLoading,
                                  onPressed: () => _respond('accept'),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Expanded(
                                child: AppButton(
                                  label: 'Decline',
                                  variant: AppButtonVariant.outlined,
                                  isLoading: _actionLoading,
                                  onPressed: () => _respond('decline'),
                                ),
                              ),
                            ],
                          ),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      SectionHeader(
                        title: 'Donor Responses (${_responses.length})',
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      if (_responses.isEmpty)
                        const Card(
                          child: Padding(
                            padding: EdgeInsets.all(AppSpacing.cardPadding),
                            child: Text(
                              'No donor responses yet.',
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          ),
                        )
                      else
                        ..._responses.map(
                          (resp) => Card(
                            child: ListTile(
                              title: Text(
                                '${resp.donorName}${resp.bloodGroup.isNotEmpty ? ' (${resp.bloodGroup})' : ''}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                'Status: ${resp.status.toUpperCase()}'
                                '${resp.distanceKm != null ? ' • ${resp.distanceKm!.toStringAsFixed(1)} km' : ''}',
                              ),
                              trailing: resp.donorPhone != null &&
                                      resp.donorPhone!.isNotEmpty
                                  ? CallButton(
                                      phoneNumber: resp.donorPhone!,
                                      compact: true,
                                      label: l10n.actionCall,
                                    )
                                  : null,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
    );
  }
}

class DonorRegistrationScreen extends ConsumerStatefulWidget {
  const DonorRegistrationScreen({super.key});

  @override
  ConsumerState<DonorRegistrationScreen> createState() =>
      _DonorRegistrationScreenState();
}

class _DonorRegistrationScreenState
    extends ConsumerState<DonorRegistrationScreen> {
  String _bloodGroup = 'O+';
  final _weightController = TextEditingController(text: '65');
  final _lastDonationController = TextEditingController();
  final _noteController = TextEditingController();
  bool _isAvailable = true;
  bool _consentAccepted = false;
  DonorProfileModel? _existing;
  DonorEligibilityModel? _eligibility;
  List<DonationRecordModel> _donations = const [];
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadExisting();
  }

  Future<void> _loadExisting() async {
    setState(() => _loading = true);
    try {
      final repo = ref.read(bloodRepositoryProvider);
      final results = await Future.wait<dynamic>([
        repo.fetchMyDonorProfile(),
        repo.fetchEligibility(),
        repo.fetchMyDonations(),
      ]);
      final existing = results[0] as DonorProfileModel?;
      if (mounted) {
        setState(() {
          _existing = existing;
          _eligibility = results[1] as DonorEligibilityModel?;
          _donations = results[2] as List<DonationRecordModel>;
          if (existing != null) {
            _bloodGroup = existing.bloodGroup;
            if (existing.weightKg != null) {
              _weightController.text = existing.weightKg!.toStringAsFixed(0);
            }
            _lastDonationController.text = existing.lastDonationDate ?? '';
            _noteController.text = existing.availabilityNote;
            _isAvailable = existing.isAvailable;
            _consentAccepted = true;
          }
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _weightController.dispose();
    _lastDonationController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate(TextEditingController ctrl) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
    );
    if (picked != null) {
      ctrl.text =
          '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    }
  }

  Future<void> _save() async {
    final weight = double.tryParse(_weightController.text.trim()) ?? 0;
    if (weight < 45) {
      setState(() => _error = 'Minimum donor weight is 45 kg.');
      return;
    }
    if (_existing == null && !_consentAccepted) {
      setState(
        () => _error = 'Please accept the voluntary donor consent to register.',
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final loc = ref.read(currentLocationProvider).valueOrNull ??
          UserLocation.keralaDefault;
      await ref.read(bloodRepositoryProvider).registerOrUpdateDonor(
            bloodGroup: _bloodGroup,
            weightKg: weight,
            isAvailable: _isAvailable,
            isExisting: _existing != null,
            consent: _consentAccepted,
            availabilityNote: _noteController.text.trim(),
            lastDonationDate: _lastDonationController.text.trim(),
            lat: loc.lat,
            lng: loc.lng,
          );
      if (mounted) context.pop();
    } on AppException catch (err) {
      if (mounted) {
        setState(() => _error = context.l10n.messageForErrorCode(err.code));
      }
    } catch (err) {
      if (mounted) setState(() => _error = err.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _logDonationDialog() async {
    final dateCtrl = TextEditingController();
    final hospCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log Blood Donation'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: dateCtrl,
              readOnly: true,
              onTap: () => _pickDate(dateCtrl),
              decoration: const InputDecoration(
                labelText: 'Donation Date (YYYY-MM-DD)',
                suffixIcon: Icon(Icons.calendar_today),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            TextField(
              controller: hospCtrl,
              decoration: const InputDecoration(labelText: 'Hospital / Blood Bank'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(context.l10n.actionCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(context.l10n.actionSave),
          ),
        ],
      ),
    );
    if (confirmed == true && dateCtrl.text.trim().isNotEmpty) {
      await ref.read(bloodRepositoryProvider).logDonation(
            donatedOn: dateCtrl.text.trim(),
            hospitalName: hospCtrl.text.trim().isEmpty
                ? 'Blood Bank'
                : hospCtrl.text.trim(),
          );
      await _loadExisting();
    }
    dateCtrl.dispose();
    hospCtrl.dispose();
  }

  Future<void> _withdraw() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Withdraw as Donor?'),
        content: const Text(
          'You will no longer receive blood donation alerts. You can register again anytime.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(context.l10n.actionCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(context.l10n.actionConfirm),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(bloodRepositoryProvider).withdrawDonor();
      if (mounted) context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final missingDob =
        _eligibility?.reasons.contains('missing_dob') ?? false;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _existing != null
              ? 'Manage Donor Profile'
              : l10n.registerAsDonorPrompt,
        ),
      ),
      body: _loading
          ? const StateView.loading()
          : SafeArea(
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenPadding,
                  AppSpacing.screenPadding,
                  AppSpacing.screenPadding,
                  AppSpacing.xl,
                ),
                children: [
                  if (missingDob) ...[
                    Card(
                      color: AppColors.warning.withValues(alpha: 0.16),
                      child: ListTile(
                        leading: const Icon(
                          Icons.info_outline,
                          color: AppColors.warning,
                        ),
                        title: const Text('Date of birth required'),
                        subtitle: const Text(
                          'Add your date of birth in Profile to verify donor eligibility (18–65 yrs).',
                        ),
                        trailing: TextButton(
                          onPressed: () => context.push(AppRoutes.editProfile),
                          child: const Text('Edit'),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  if (_error != null) ...[
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: AppColors.primaryContainer,
                        borderRadius: AppRadius.mdAll,
                      ),
                      child: Text(
                        _error!,
                        style:
                            const TextStyle(color: AppColors.onPrimaryContainer),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  const SectionHeader(title: 'Blood Group'),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: kBloodGroups
                        .map(
                          (bg) => ChoiceChip(
                            label: Text(bg),
                            selected: _bloodGroup == bg,
                            onSelected: _existing != null
                                ? null
                                : (_) => setState(() => _bloodGroup = bg),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: _weightController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Weight (kg, min 45 kg)',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: _lastDonationController,
                    readOnly: true,
                    onTap: () => _pickDate(_lastDonationController),
                    decoration: const InputDecoration(
                      labelText: 'Last Donation Date (optional)',
                      suffixIcon: Icon(Icons.calendar_today),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (_existing != null) ...[
                    TextField(
                      controller: _noteController,
                      decoration: const InputDecoration(
                        labelText: 'Availability Note (optional)',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _isAvailable,
                      title: const Text('Available for emergency blood alerts'),
                      onChanged: (v) => setState(() => _isAvailable = v),
                    ),
                  ] else
                    CheckboxListTile(
                      value: _consentAccepted,
                      onChanged: (v) =>
                          setState(() => _consentAccepted = v ?? false),
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: const Text('Voluntary Blood Donor Consent'),
                      subtitle: const Text(
                        'I consent to Med Kerala storing my blood group and district to notify me of nearby urgent blood requests. My phone number is only shared when I explicitly accept a request.',
                      ),
                    ),
                  const SizedBox(height: AppSpacing.md),
                  AppButton(
                    label: l10n.actionSave,
                    isLoading: _saving,
                    onPressed: _save,
                  ),
                  if (_existing != null) ...[
                    const SizedBox(height: AppSpacing.lg),
                    SectionHeader(
                      title: 'Donation History (${_donations.length})',
                      actionLabel: '+ Log Donation',
                      onAction: _logDonationDialog,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    if (_donations.isEmpty)
                      const Text(
                        'No donations logged yet.',
                        style: TextStyle(color: AppColors.textSecondary),
                      )
                    else
                      ..._donations.map(
                        (d) => Card(
                          child: ListTile(
                            leading: const Icon(
                              Icons.bloodtype,
                              color: AppColors.moduleBlood,
                            ),
                            title: Text(d.hospitalName),
                            subtitle: Text('${d.donatedOn} • ${d.units} unit(s)'),
                            trailing: d.isVerified
                                ? const StatusBadge(
                                    label: 'Verified',
                                    color: AppColors.success,
                                  )
                                : null,
                          ),
                        ),
                      ),
                    const SizedBox(height: AppSpacing.lg),
                    AppButton(
                      label: 'Withdraw as Donor',
                      variant: AppButtonVariant.danger,
                      onPressed: _withdraw,
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}
