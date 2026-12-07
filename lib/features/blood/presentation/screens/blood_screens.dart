import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:medkerala/core/l10n/app_localizations.dart';
import 'package:medkerala/core/location/location_provider.dart';
import 'package:medkerala/core/location/location_state.dart';
import 'package:medkerala/core/router/routes.dart';
import 'package:medkerala/core/router/session_provider.dart';
import 'package:medkerala/core/theme/app_colors.dart';
import 'package:medkerala/core/theme/app_spacing.dart';
import 'package:medkerala/core/widgets/widgets.dart';
import 'package:medkerala/features/blood/data/blood_repository.dart';

class BloodHubScreen extends ConsumerStatefulWidget {
  const BloodHubScreen({super.key});

  @override
  ConsumerState<BloodHubScreen> createState() => _BloodHubScreenState();
}

class _BloodHubScreenState extends ConsumerState<BloodHubScreen> {
  String _selectedGroup = 'O+';
  DonorProfileModel? _myDonor;
  List<DonorProfileModel> _donors = const [];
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
      final loc =
          ref.read(currentLocationProvider).valueOrNull ?? UserLocation.keralaDefault;
      final results = await Future.wait<dynamic>([
        repo.fetchMyDonorProfile(),
        repo.searchDonors(
          bloodGroup: _selectedGroup,
          lat: loc.lat,
          lng: loc.lng,
        ),
        repo.fetchNearbyRequests(lat: loc.lat, lng: loc.lng),
        repo.fetchMyRequests(),
      ]);
      if (mounted) {
        setState(() {
          _myDonor = results[0] as DonorProfileModel?;
          _donors = results[1] as List<DonorProfileModel>;
          _nearbyRequests = results[2] as List<BloodRequestModel>;
          _myRequests = results[3] as List<BloodRequestModel>;
        });
      }
    } catch (err) {
      if (mounted) setState(() => _error = err.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleAvailability(bool value) async {
    try {
      final updated =
          await ref.read(bloodRepositoryProvider).setAvailability(value);
      if (mounted) setState(() => _myDonor = updated);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.moduleBloodTitle),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Donors'),
              Tab(text: 'Nearby'),
              Tab(text: 'My Requests'),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => context.push(AppRoutes.bloodRequestNew),
          icon: const Icon(Icons.add),
          label: const Text('Request Blood'),
        ),
        body: _loading
            ? const StateView.loading()
            : _error != null
                ? StateView.error(message: _error, onRetry: _load)
                : TabBarView(
                    children: [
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
                            child: ListTile(
                              leading: const Icon(
                                Icons.volunteer_activism,
                                color: AppColors.moduleBlood,
                              ),
                              title: Text(
                                _myDonor != null
                                    ? 'Donor (${_myDonor!.bloodGroup})'
                                    : l10n.registerAsDonorPrompt,
                              ),
                              subtitle: Text(
                                _myDonor != null
                                    ? (_myDonor!.isAvailable
                                        ? 'Available to donate'
                                        : 'Paused')
                                    : 'Tap to register as a voluntary donor',
                              ),
                              trailing: _myDonor != null
                                  ? Switch(
                                      value: _myDonor!.isAvailable,
                                      onChanged: _toggleAvailability,
                                    )
                                  : const Icon(Icons.chevron_right),
                              onTap: () => context
                                  .push(AppRoutes.donorRegister)
                                  .then((_) => _load()),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Wrap(
                            spacing: AppSpacing.xs,
                            runSpacing: AppSpacing.xs,
                            children: kBloodGroups
                                .map(
                                  (bg) => ChoiceChip(
                                    label: Text(bg),
                                    selected: _selectedGroup == bg,
                                    onSelected: (_) {
                                      setState(() => _selectedGroup = bg);
                                      _load();
                                    },
                                  ),
                                )
                                .toList(),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          if (_donors.isEmpty)
                            StateView.empty(onRetry: _load)
                          else
                            ..._donors.map(
                              (d) => Card(
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor:
                                        AppColors.moduleBlood.withValues(alpha: 0.12),
                                    child: Text(
                                      d.bloodGroup,
                                      style: const TextStyle(
                                        color: AppColors.moduleBlood,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  title: Text(d.displayName ?? 'Verified Donor'),
                                  subtitle: Text(
                                    d.distanceKm != null
                                        ? l10n.distanceKm(
                                            d.distanceKm!.toStringAsFixed(1),
                                          )
                                        : (d.districtName ?? 'Kerala'),
                                  ),
                                  trailing: const StatusBadge(
                                    label: 'Privacy Protected',
                                    color: AppColors.secondary,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      ),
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
                      RefreshIndicator(
                        onRefresh: _load,
                        child: _myRequests.isEmpty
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
    return Card(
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
        ),
        subtitle: Text('${request.patientName} • ${request.urgency.toUpperCase()}'),
        trailing: StatusBadge(
          label: request.status.toUpperCase(),
          color: request.urgency == 'critical'
              ? AppColors.urgencyCritical
              : AppColors.urgencyUrgent,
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
  String _urgency = 'urgent';
  int _units = 1;
  final _patientController = TextEditingController();
  final _hospitalController = TextEditingController();
  final _phoneController = TextEditingController();
  final _notesController = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _phoneController.text = ref.read(sessionProvider).user?.phone ?? '';
  }

  @override
  void dispose() {
    _patientController.dispose();
    _hospitalController.dispose();
    _phoneController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_patientController.text.trim().isEmpty ||
        _hospitalController.text.trim().isEmpty) {
      return;
    }
    setState(() => _saving = true);
    try {
      final loc =
          ref.read(currentLocationProvider).valueOrNull ?? UserLocation.keralaDefault;
      final created =
          await ref.read(bloodRepositoryProvider).createBloodRequest(
                bloodGroup: _bloodGroup,
                unitsNeeded: _units,
                urgency: _urgency,
                patientName: _patientController.text.trim(),
                hospitalName: _hospitalController.text.trim(),
                contactPhone: _phoneController.text.trim(),
                lat: loc.lat,
                lng: loc.lng,
                notes: _notesController.text.trim(),
              );
      if (mounted) {
        context.pushReplacement(AppRoutes.bloodRequestDetailPath(created.id));
      }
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
          DropdownButtonFormField<String>(
            initialValue: _bloodGroup,
            decoration: const InputDecoration(labelText: 'Blood Group'),
            items: kBloodGroups
                .map((bg) => DropdownMenuItem(value: bg, child: Text(bg)))
                .toList(),
            onChanged: (v) => setState(() => _bloodGroup = v ?? 'O+'),
          ),
          const SizedBox(height: AppSpacing.sm),
          DropdownButtonFormField<String>(
            initialValue: _urgency,
            decoration: const InputDecoration(labelText: 'Urgency'),
            items: const [
              DropdownMenuItem(value: 'critical', child: Text('Critical')),
              DropdownMenuItem(value: 'urgent', child: Text('Urgent')),
              DropdownMenuItem(value: 'planned', child: Text('Planned')),
            ],
            onChanged: (v) => setState(() => _urgency = v ?? 'urgent'),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              const Text('Units Needed:'),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.remove_circle_outline),
                onPressed: _units > 1 ? () => setState(() => _units--) : null,
              ),
              Text('$_units', style: Theme.of(context).textTheme.titleMedium),
              IconButton(
                icon: const Icon(Icons.add_circle_outline),
                onPressed: _units < 10 ? () => setState(() => _units++) : null,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _patientController,
            decoration: const InputDecoration(labelText: 'Patient Name'),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _hospitalController,
            decoration: const InputDecoration(labelText: 'Hospital Name'),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Contact Phone'),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _notesController,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Notes (optional)'),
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

  @override
  Widget build(BuildContext context) {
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
                            Text(
                              '${r.bloodGroup} • ${r.unitsFulfilled}/${r.unitsNeeded} units',
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineSmall
                                  ?.copyWith(
                                    color: AppColors.moduleBlood,
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text('Hospital: ${r.hospitalName}'),
                            Text('Patient: ${r.patientName}'),
                            Text('Status: ${r.status.toUpperCase()}'),
                            if (r.contactPhone != null &&
                                r.contactPhone!.isNotEmpty) ...[
                              const SizedBox(height: AppSpacing.sm),
                              CallButton(phoneNumber: r.contactPhone!),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: AppButton(
                            label: 'I Can Donate',
                            variant: AppButtonVariant.secondary,
                            onPressed: () async {
                              await ref
                                  .read(bloodRepositoryProvider)
                                  .respondToRequest(
                                    requestId: r.id,
                                    status: 'accepted',
                                  );
                              await _load();
                            },
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: AppButton(
                            label: 'Mark Fulfilled',
                            variant: AppButtonVariant.outlined,
                            onPressed: () async {
                              await ref
                                  .read(bloodRepositoryProvider)
                                  .fulfilRequest(r.id);
                              await _load();
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    SectionHeader(title: 'Donor Responses (${_responses.length})'),
                    const SizedBox(height: AppSpacing.xs),
                    if (_responses.isEmpty)
                      const Text('No donor responses yet.')
                    else
                      ..._responses.map(
                        (resp) => Card(
                          child: ListTile(
                            title: Text('${resp.donorName} (${resp.bloodGroup})'),
                            subtitle: Text('Status: ${resp.status}'),
                            trailing: resp.donorPhone != null &&
                                    resp.donorPhone!.isNotEmpty
                                ? CallButton(
                                    phoneNumber: resp.donorPhone!,
                                    compact: true,
                                    label: 'Call',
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
  bool _isAvailable = true;
  bool _saving = false;

  @override
  void dispose() {
    _weightController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final weight = double.tryParse(_weightController.text.trim()) ?? 60;
    setState(() => _saving = true);
    try {
      await ref.read(bloodRepositoryProvider).registerOrUpdateDonor(
            bloodGroup: _bloodGroup,
            weightKg: weight,
            isAvailable: _isAvailable,
          );
      if (mounted) context.pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.registerAsDonorPrompt)),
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
            DropdownButtonFormField<String>(
              initialValue: _bloodGroup,
              decoration: const InputDecoration(labelText: 'Blood Group'),
              items: kBloodGroups
                  .map((bg) => DropdownMenuItem(value: bg, child: Text(bg)))
                  .toList(),
              onChanged: (v) => setState(() => _bloodGroup = v ?? 'O+'),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _weightController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Weight (kg, min 45 kg)',
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            SwitchListTile(
              value: _isAvailable,
              title: const Text('Available for emergency blood alerts'),
              onChanged: (v) => setState(() => _isAvailable = v),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: l10n.actionSave,
              isLoading: _saving,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}
