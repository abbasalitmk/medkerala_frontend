import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:medkerala/core/l10n/app_localizations.dart';
import 'package:medkerala/core/location/location_provider.dart';
import 'package:medkerala/core/location/location_state.dart';
import 'package:medkerala/core/network/endpoints.dart';
import 'package:medkerala/core/realtime/ws_providers.dart';
import 'package:medkerala/core/router/routes.dart';
import 'package:medkerala/core/theme/app_colors.dart';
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
  final _notesController = TextEditingController();
  List<NearbyAmbulanceModel> _nearby = const [];
  AmbulanceTripModel? _activeTrip;
  bool _loading = true;
  bool _booking = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _pickupController.dispose();
    _destinationController.dispose();
    _notesController.dispose();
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
      if (_pickupController.text.isEmpty) {
        _pickupController.text = loc.address;
      }
      final repo = ref.read(ambulanceRepositoryProvider);
      final active = await repo.fetchActiveTrip();
      final nearby = await repo.fetchNearby(
        lat: loc.lat,
        lng: loc.lng,
        vehicleType: _vehicleType,
      );
      if (mounted) {
        setState(() {
          _activeTrip = active;
          _nearby = nearby;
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
      final loc =
          ref.read(currentLocationProvider).valueOrNull ?? UserLocation.keralaDefault;
      final trip = await ref.read(ambulanceRepositoryProvider).bookTrip(
            pickupLat: loc.lat,
            pickupLng: loc.lng,
            pickupAddress: _pickupController.text.trim().isEmpty
                ? loc.address
                : _pickupController.text.trim(),
            vehicleType: _vehicleType,
            destinationAddress: _destinationController.text.trim(),
            patientNotes: _notesController.text.trim(),
          );
      if (mounted) {
        context.push(AppRoutes.ambulanceTripPath(trip.id));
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
    return Scaffold(
      appBar: AppBar(title: Text(l10n.moduleAmbulanceTitle)),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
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
              color: AppColors.secondaryContainer.withValues(alpha: 0.45),
              child: ListTile(
                leading: const Icon(
                  Icons.airport_shuttle,
                  color: AppColors.secondary,
                ),
                title: const Text('Active Ambulance Trip'),
                subtitle: Text('Status: ${_activeTrip!.status}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () =>
                    context.push(AppRoutes.ambulanceTripPath(_activeTrip!.id)),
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
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final t in const ['als', 'bls', 'patient_transport', 'neonatal'])
                ChoiceChip(
                  label: Text(t.replaceAll('_', ' ').toUpperCase()),
                  selected: _vehicleType == t,
                  onSelected: (_) {
                    setState(() => _vehicleType = t);
                    _load();
                  },
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _pickupController,
            decoration: const InputDecoration(
              labelText: 'Pickup Address',
              prefixIcon: Icon(Icons.my_location),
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
          TextField(
            controller: _notesController,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Patient Condition Notes (optional)',
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            _loading
                ? 'Checking nearby ambulances...'
                : '${_nearby.length} ambulances available nearby',
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: 'Book Ambulance Now',
            icon: Icons.airport_shuttle,
            isLoading: _booking,
            onPressed: _book,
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

  static const List<String> _stages = [
    'requested',
    'accepted',
    'en_route_pickup',
    'arrived_pickup',
    'en_route_hospital',
    'completed',
  ];

  @override
  void initState() {
    super.initState();
    _load();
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

  @override
  Widget build(BuildContext context) {
    ref.listen(wsChannelProvider(Endpoints.wsTrip(widget.tripId)), (_, next) {
      if (next.hasValue) {
        _load();
      }
    });

    final trip = _trip;
    final stageIdx = trip == null
        ? 0
        : _stages.indexOf(trip.status).clamp(0, _stages.length - 1);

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
                                      trip.vehicleType.toUpperCase(),
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge
                                          ?.copyWith(fontWeight: FontWeight.w800),
                                    ),
                                  ),
                                  StatusBadge(
                                    label: trip.status.toUpperCase(),
                                    color: trip.status == 'no_ambulance_found'
                                        ? AppColors.error
                                        : AppColors.secondary,
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text('Pickup: ${trip.pickupAddress}'),
                              if (trip.registrationNumber != null)
                                Text('Vehicle: ${trip.registrationNumber}'),
                              if (trip.driverName != null)
                                Text('Driver: ${trip.driverName}'),
                              if (trip.etaMinutes != null)
                                Text('ETA: ${trip.etaMinutes} min'),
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
                      StatusTimeline(
                        steps: const [
                          'Request received & dispatching',
                          'Ambulance assigned',
                          'En route to pickup',
                          'Arrived at pickup',
                          'En route to hospital',
                          'Completed',
                        ],
                        currentIndex: stageIdx,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (!trip.isTerminal)
                        AppButton(
                          label: 'Cancel Trip',
                          variant: AppButtonVariant.outlined,
                          onPressed: () async {
                            await ref
                                .read(ambulanceRepositoryProvider)
                                .cancelTrip(trip.id);
                            await _load();
                          },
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
                              ),
                              onPressed: () =>
                                  setState(() => _selectedRating = i + 1),
                            ),
                          ),
                        ),
                        AppButton(
                          label: 'Submit Rating',
                          onPressed: () async {
                            await ref.read(ambulanceRepositoryProvider).rateTrip(
                                  id: trip.id,
                                  rating: _selectedRating,
                                );
                            await _load();
                          },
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
