import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:medkerala/core/errors/app_exception.dart';
import 'package:medkerala/core/l10n/app_localizations.dart';
import 'package:medkerala/core/location/location_provider.dart';
import 'package:medkerala/core/location/location_state.dart';
import 'package:medkerala/core/network/endpoints.dart';
import 'package:medkerala/core/realtime/ws_providers.dart';
import 'package:medkerala/core/router/routes.dart';
import 'package:medkerala/core/router/session_provider.dart';
import 'package:medkerala/core/theme/app_colors.dart';
import 'package:medkerala/core/theme/app_radius.dart';
import 'package:medkerala/core/theme/app_spacing.dart';
import 'package:medkerala/core/widgets/widgets.dart';
import 'package:medkerala/features/ambulance/data/ambulance_repository.dart';

class AmbulanceBookingScreen extends ConsumerStatefulWidget {
  const AmbulanceBookingScreen({super.key});

  @override
  ConsumerState<AmbulanceBookingScreen> createState() =>
      _AmbulanceBookingScreenState();
}

class _AmbulanceBookingScreenState
    extends ConsumerState<AmbulanceBookingScreen> {
  String _vehicleType = 'als';
  final _pickupController = TextEditingController();
  final _destinationController = TextEditingController();
  final _patientNameController = TextEditingController();
  final _patientPhoneController = TextEditingController();
  final _conditionController = TextEditingController();
  List<NearbyAmbulanceModel> _nearby = const [];
  List<AmbulanceTripModel> _history = const [];
  AmbulanceTripModel? _activeTrip;
  bool _loading = true;
  bool _booking = false;
  String? _error;

  static const List<(String, String, String, IconData)> _vehicleOptions = [
    (
      'als',
      'ALS (ICU)',
      'Ventilator, defibrillator & paramedic',
      Icons.monitor_heart_rounded,
    ),
    (
      'bls',
      'BLS',
      'Oxygen cylinder, stretcher & first aid',
      Icons.airport_shuttle_rounded,
    ),
    (
      'patient_transport',
      'Patient Transfer',
      'Non-emergency hospital transfers',
      Icons.local_shipping_rounded,
    ),
    (
      'neonatal',
      'Neonatal',
      'Infant incubator & NICU transport',
      Icons.child_friendly_rounded,
    ),
    (
      'any',
      'Fastest Available',
      'Dispatch nearest available ambulance',
      Icons.bolt_rounded,
    ),
  ];

  @override
  void initState() {
    super.initState();
    final user = ref.read(sessionProvider).user;
    if (user != null && !user.isGuest) {
      _patientNameController.text = user.fullName;
      _patientPhoneController.text = user.phone ?? '';
    }
    _load();
  }

  @override
  void dispose() {
    _pickupController.dispose();
    _destinationController.dispose();
    _patientNameController.dispose();
    _patientPhoneController.dispose();
    _conditionController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final loc = ref.read(currentLocationProvider).valueOrNull ??
          UserLocation.keralaDefault;
      if (_pickupController.text.isEmpty) {
        _pickupController.text = loc.detailedAddress;
      }
      final repo = ref.read(ambulanceRepositoryProvider);
      final results = await Future.wait<dynamic>([
        repo.fetchActiveTrip(),
        repo
            .fetchNearby(
              lat: loc.lat,
              lng: loc.lng,
              vehicleType: _vehicleType,
            )
            .catchError((_) => <NearbyAmbulanceModel>[]),
        repo.fetchMyTrips().catchError((_) => <AmbulanceTripModel>[]),
      ]);
      if (mounted) {
        setState(() {
          _activeTrip = results[0] as AmbulanceTripModel?;
          _nearby = results[1] as List<NearbyAmbulanceModel>;
          _history = results[2] as List<AmbulanceTripModel>;
        });
      }
    } catch (err) {
      if (mounted) setState(() => _error = err.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _book() async {
    setState(() {
      _booking = true;
      _error = null;
    });
    try {
      final loc = ref.read(currentLocationProvider).valueOrNull ??
          UserLocation.keralaDefault;
      final trip = await ref.read(ambulanceRepositoryProvider).bookTrip(
            pickupLat: loc.lat,
            pickupLng: loc.lng,
            pickupAddress: _pickupController.text.trim().isEmpty
                ? loc.address
                : _pickupController.text.trim(),
            vehicleType: _vehicleType,
            patientName: _patientNameController.text.trim(),
            patientPhone: _patientPhoneController.text.trim(),
            destinationAddress: _destinationController.text.trim(),
            patientCondition: _conditionController.text.trim(),
          );
      if (mounted) {
        context.push(AppRoutes.ambulanceTripPath(trip.id)).then((_) => _load());
      }
    } on AppException catch (err) {
      if (err.code == 'ACTIVE_TRIP_EXISTS') {
        final active =
            await ref.read(ambulanceRepositoryProvider).fetchActiveTrip();
        if (mounted && active != null) {
          context.push(AppRoutes.ambulanceTripPath(active.id));
          return;
        }
      }
      if (mounted) {
        setState(() => _error = context.l10n.messageForErrorCode(err.code));
      }
    } catch (err) {
      if (mounted) setState(() => _error = err.toString());
    } finally {
      if (mounted) setState(() => _booking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    ref.listen<AsyncValue<UserLocation>>(currentLocationProvider, (prev, next) {
      final p = prev?.valueOrNull;
      final n = next.valueOrNull;
      if (n != null && (p == null || p.lat != n.lat || p.lng != n.lng)) {
        if (n.detailedAddress.isNotEmpty) {
          _pickupController.text = n.detailedAddress;
        }
        _load();
      }
    });
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.moduleAmbulanceTitle),
          bottom: TabBar(
            tabs: [
              Tab(text: l10n.bookAmbulanceTab),
              Tab(text: '${l10n.tripHistoryTab} (${_history.length})'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // TAB 1: Book Ambulance
            RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                primary: false,
                physics: const AlwaysScrollableScrollPhysics(),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenPadding,
                  AppSpacing.screenPadding,
                  AppSpacing.screenPadding,
                  AppSpacing.xl,
                ),
                children: [
                  const AppBannerArtwork(
                    assetPath: 'assets/images/ambulance_banner.svg',
                    height: 108,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const HelplineStrip(),
                  const SizedBox(height: AppSpacing.md),
                  if (_activeTrip != null && !_activeTrip!.isTerminal) ...[
                    Card(
                      color: AppColors.secondaryContainer.withValues(alpha: 0.5),
                      child: ListTile(
                        leading: const Icon(
                          Icons.airport_shuttle,
                          color: AppColors.secondary,
                        ),
                        title: Text(
                          l10n.activeTripBannerTitle,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          'Status: ${_activeTrip!.status.replaceAll('_', ' ').toUpperCase()}',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context
                            .push(AppRoutes.ambulanceTripPath(_activeTrip!.id))
                            .then((_) => _load()),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (_error != null) ...[
                    StateView.error(
                      message: _error,
                      onRetry: _load,
                      showEmergencyFallback: true,
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  const SectionHeader(title: 'Select Ambulance Type'),
                  const SizedBox(height: AppSpacing.xs),
                  ..._vehicleOptions.map((opt) {
                    final selected = _vehicleType == opt.$1;
                    return Card(
                      color: selected
                          ? AppColors.moduleAmbulance.withValues(alpha: 0.1)
                          : null,
                      shape: RoundedRectangleBorder(
                        borderRadius: AppRadius.mdAll,
                        side: BorderSide(
                          color: selected
                              ? AppColors.moduleAmbulance
                              : AppColors.outline,
                          width: selected ? 1.5 : 1,
                        ),
                      ),
                      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: selected
                              ? AppColors.moduleAmbulance
                              : AppColors.moduleAmbulance.withValues(alpha: 0.12),
                          child: Icon(
                            opt.$4,
                            color: selected
                                ? AppColors.onPrimary
                                : AppColors.moduleAmbulance,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          opt.$2,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(opt.$3),
                        trailing: selected
                            ? const Icon(
                                Icons.check_circle,
                                color: AppColors.moduleAmbulance,
                              )
                            : null,
                        onTap: () {
                          setState(() => _vehicleType = opt.$1);
                          _load();
                        },
                      ),
                    );
                  }),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: _pickupController,
                    decoration: InputDecoration(
                      labelText: 'Pickup Address',
                      prefixIcon: const Icon(Icons.my_location),
                      suffixIcon: IconButton(
                        tooltip: 'Refresh GPS',
                        icon: const Icon(Icons.gps_fixed),
                        onPressed: () async {
                          final loc = await ref
                              .read(currentLocationProvider.notifier)
                              .refresh();
                          if (mounted) {
                            _pickupController.text = loc.address;
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: _destinationController,
                    decoration: const InputDecoration(
                      labelText: 'Destination Hospital (optional)',
                      prefixIcon: Icon(Icons.local_hospital_outlined),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _patientNameController,
                          decoration: const InputDecoration(
                            labelText: 'Patient Name (optional)',
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: TextField(
                          controller: _patientPhoneController,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Patient Phone',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: _conditionController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Patient Condition Notes (optional)',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Icon(
                        Icons.radar,
                        size: 18,
                        color: _nearby.isNotEmpty
                            ? AppColors.success
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          _loading
                              ? 'Checking nearby ambulances...'
                              : '${_nearby.length} ambulance(s) available nearby',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_nearby.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs),
                    ..._nearby.map(
                          (a) => Card(
                            child: ListTile(
                              dense: true,
                              leading: const Icon(
                                Icons.airport_shuttle,
                                color: AppColors.moduleAmbulance,
                              ),
                              title: Text(
                                a.providerName.isNotEmpty
                                    ? a.providerName
                                    : a.vehicleType.toUpperCase(),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                '${a.vehicleType.toUpperCase()}'
                                '${a.distanceKm != null ? ' • ${a.distanceKm!.toStringAsFixed(1)} km' : ''}',
                              ),
                              trailing: a.etaMinutes != null
                                  ? StatusBadge(
                                      label: '~${a.etaMinutes} min',
                                      color: AppColors.success,
                                    )
                                  : null,
                            ),
                          ),
                        ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  AppButton(
                    label: 'Book Ambulance Now',
                    icon: Icons.airport_shuttle,
                    isLoading: _booking,
                    onPressed: _book,
                  ),
                ],
              ),
            ),

            // TAB 2: Trip History
            RefreshIndicator(
              onRefresh: _load,
              child: _loading
                  ? const StateView.loading()
                  : _history.isEmpty
                      ? StateView.empty(
                          title: 'No ambulance trips yet',
                          message: 'Your booked ambulance trips will appear here.',
                          onRetry: _load,
                        )
                      : ListView.builder(
                          primary: false,
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.screenPadding,
                            AppSpacing.screenPadding,
                            AppSpacing.screenPadding,
                            AppSpacing.xl,
                          ),
                          itemCount: _history.length,
                          itemBuilder: (context, index) {
                            final t = _history[index];
                            return Card(
                              margin:
                                  const EdgeInsets.only(bottom: AppSpacing.xs),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: AppColors.moduleAmbulance
                                      .withValues(alpha: 0.14),
                                  child: const Icon(
                                    Icons.airport_shuttle,
                                    color: AppColors.moduleAmbulance,
                                  ),
                                ),
                                title: Text(
                                  t.pickupAddress.isNotEmpty
                                      ? t.pickupAddress
                                      : 'Ambulance Trip',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Text(
                                  '${t.vehicleType.toUpperCase()}'
                                  '${t.destinationHospitalName != null ? ' → ${t.destinationHospitalName}' : ''}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: StatusBadge(
                                  label: t.status
                                      .replaceAll('_', ' ')
                                      .toUpperCase(),
                                  color: t.status == 'completed'
                                      ? AppColors.success
                                      : t.status == 'cancelled' ||
                                              t.status == 'no_ambulance_found'
                                          ? AppColors.error
                                          : AppColors.secondary,
                                ),
                                onTap: () => context.push(
                                  AppRoutes.ambulanceTripPath(t.id),
                                ),
                              ),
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

class TripTrackingScreen extends ConsumerStatefulWidget {
  const TripTrackingScreen({required this.tripId, super.key});

  final String tripId;

  @override
  ConsumerState<TripTrackingScreen> createState() => _TripTrackingScreenState();
}

class _TripTrackingScreenState extends ConsumerState<TripTrackingScreen> {
  AmbulanceTripModel? _trip;
  bool _loading = true;
  int _selectedRating = 5;
  final _commentController = TextEditingController();

  static const List<String> _stages = [
    'requested',
    'searching',
    'accepted',
    'en_route_pickup',
    'arrived_pickup',
    'en_route_destination',
    'completed',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final t = await ref
          .read(ambulanceRepositoryProvider)
          .fetchTripDetail(widget.tripId);
      if (mounted) setState(() => _trip = t);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _cancelWithReason(String tripId) async {
    final reasonCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Ambulance Trip?'),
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
          .read(ambulanceRepositoryProvider)
          .cancelTrip(tripId, reason: reasonCtrl.text.trim());
      await _load();
    }
    reasonCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(wsChannelProvider(Endpoints.wsTrip(widget.tripId)), (_, next) {
      if (next.hasValue) {
        _load();
      }
    });

    final trip = _trip;
    final rawIdx = trip == null ? 0 : _stages.indexOf(trip.status);
    final stageIdx = rawIdx < 0 ? 0 : rawIdx.clamp(0, _stages.length - 1);

    return Scaffold(
      appBar: AppBar(title: const Text('Live Ambulance Tracking')),
      body: _loading
          ? const StateView.loading()
          : trip == null
              ? StateView.error(
                  message: 'Could not load trip status.',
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
                      if (trip.isSearching) ...[
                        Card(
                          color: AppColors.secondaryContainer
                              .withValues(alpha: 0.45),
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.cardPadding),
                            child: Row(
                              children: [
                                const SizedBox(
                                  width: 28,
                                  height: 28,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 3,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Dispatching Ambulance (Round ${trip.dispatchRound})',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const Text(
                                        'Contacting nearest available drivers...',
                                        style: TextStyle(
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      if (trip.status == 'no_ambulance_found') ...[
                        Card(
                          color: AppColors.primaryContainer,
                          child: const Padding(
                            padding: EdgeInsets.all(AppSpacing.cardPadding),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'No Ambulance Available Right Now',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.onPrimaryContainer,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Please call 108 (Kaniv Ambulance) or 112 immediately for emergency dispatch.',
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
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
                                      trip.vehicleType
                                          .replaceAll('_', ' ')
                                          .toUpperCase(),
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                  ),
                                  StatusBadge(
                                    label: trip.status
                                        .replaceAll('_', ' ')
                                        .toUpperCase(),
                                    color: trip.status == 'no_ambulance_found' ||
                                            trip.status == 'cancelled'
                                        ? AppColors.error
                                        : AppColors.secondary,
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text('Pickup: ${trip.pickupAddress}'),
                              if (trip.destinationHospitalName != null &&
                                  trip.destinationHospitalName!.isNotEmpty)
                                Text(
                                  'Destination: ${trip.destinationHospitalName}',
                                )
                              else if (trip.destinationAddress != null &&
                                  trip.destinationAddress!.isNotEmpty)
                                Text('Destination: ${trip.destinationAddress}'),
                              if (trip.providerName != null &&
                                  trip.providerName!.isNotEmpty)
                                Text('Provider: ${trip.providerName}'),
                              if (trip.registrationNumber != null &&
                                  trip.registrationNumber!.isNotEmpty)
                                Text('Vehicle: ${trip.registrationNumber}'),
                              if (trip.driverName != null &&
                                  trip.driverName!.isNotEmpty)
                                Text('Driver: ${trip.driverName}'),
                              if (trip.etaMinutes != null)
                                Text(
                                  'Estimated Arrival: ~${trip.etaMinutes} min',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.secondary,
                                  ),
                                ),
                              if (trip.driverPhone != null &&
                                  trip.driverPhone!.isNotEmpty) ...[
                                const SizedBox(height: AppSpacing.sm),
                                CallButton(
                                  phoneNumber: trip.driverPhone!,
                                  label: 'Call Driver',
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.cardPadding),
                          child: StatusTimeline(
                            steps: const [
                              'Request received',
                              'Searching nearby ambulances',
                              'Ambulance assigned',
                              'En route to pickup',
                              'Arrived at pickup',
                              'En route to destination',
                              'Completed',
                            ],
                            currentIndex: stageIdx,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (!trip.isTerminal)
                        AppButton(
                          label: 'Cancel Trip',
                          variant: AppButtonVariant.outlined,
                          onPressed: () => _cancelWithReason(trip.id),
                        ),
                      if (trip.status == 'completed' &&
                          trip.rating == null) ...[
                        const SectionHeader(title: 'Rate Your Trip'),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(
                            5,
                            (i) => IconButton(
                              icon: Icon(
                                i < _selectedRating
                                    ? Icons.star
                                    : Icons.star_border,
                                color: AppColors.warning,
                                size: 32,
                              ),
                              onPressed: () =>
                                  setState(() => _selectedRating = i + 1),
                            ),
                          ),
                        ),
                        TextField(
                          controller: _commentController,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Feedback comment (optional)',
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        AppButton(
                          label: 'Submit Rating',
                          onPressed: () async {
                            await ref.read(ambulanceRepositoryProvider).rateTrip(
                                  id: trip.id,
                                  rating: _selectedRating,
                                  comment: _commentController.text.trim(),
                                );
                            await _load();
                          },
                        ),
                      ],
                      if (trip.rating != null) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Card(
                          child: ListTile(
                            leading: const Icon(
                              Icons.star,
                              color: AppColors.warning,
                            ),
                            title: Text('Rated ${trip.rating} / 5'),
                            subtitle: const Text(
                              'Thank you for rating your ambulance service.',
                            ),
                          ),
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
