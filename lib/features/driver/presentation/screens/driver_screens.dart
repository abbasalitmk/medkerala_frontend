import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medkerala/core/l10n/app_localizations.dart';
import 'package:medkerala/core/location/location_provider.dart';
import 'package:medkerala/core/location/location_state.dart';
import 'package:medkerala/core/network/endpoints.dart';
import 'package:medkerala/core/realtime/ws_providers.dart';
import 'package:medkerala/core/theme/app_colors.dart';
import 'package:medkerala/core/theme/app_spacing.dart';
import 'package:medkerala/core/widgets/widgets.dart';
import 'package:medkerala/features/ambulance/data/ambulance_repository.dart';
import 'package:medkerala/features/driver/data/driver_repository.dart';

class DriverHomeScreen extends ConsumerStatefulWidget {
  const DriverHomeScreen({super.key});

  @override
  ConsumerState<DriverHomeScreen> createState() => _DriverHomeScreenState();
}

class _DriverHomeScreenState extends ConsumerState<DriverHomeScreen> {
  DriverStatusModel? _status;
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
      final repo = ref.read(driverRepositoryProvider);
      final st = await repo.fetchDriverProfile();
      if (mounted) {
        setState(() => _status = st);
      }
    } catch (err) {
      if (mounted) setState(() => _error = err.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleOnline(bool goOnline) async {
    try {
      final loc = ref.read(currentLocationProvider).valueOrNull ??
          UserLocation.keralaDefault;
      final updated = await ref.read(driverRepositoryProvider).updateStatus(
            goOnline ? 'available' : 'offline',
            lat: loc.lat,
            lng: loc.lng,
          );
      if (mounted) setState(() => _status = updated);
      if (goOnline) {
        await ref
            .read(driverRepositoryProvider)
            .pushLocation(lat: loc.lat, lng: loc.lng);
      }
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err.toString())),
      );
    }
  }

  String? _nextStatus(String current) {
    switch (current) {
      case 'accepted':
        return 'en_route_pickup';
      case 'en_route_pickup':
        return 'arrived_pickup';
      case 'arrived_pickup':
        return 'en_route_destination';
      case 'en_route_destination':
        return 'completed';
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    ref.listen(wsChannelProvider(Endpoints.wsDriver), (_, next) {
      if (next.hasValue) {
        _load();
      }
    });

    final st = _status;
    final activeTrip = st?.activeTrip;
    final offers = st?.pendingOffers ?? const <DriverOfferModel>[];

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navDriverHome),
        actions: [
          IconButton(
            tooltip: 'Sync GPS Location',
            icon: const Icon(Icons.my_location),
            onPressed: () async {
              final loc =
                  await ref.read(currentLocationProvider.notifier).refresh();
              await ref
                  .read(driverRepositoryProvider)
                  .pushLocation(lat: loc.lat, lng: loc.lng);
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Driver GPS location synced')),
              );
            },
          ),
        ],
      ),
      body: _loading
          ? const StateView.loading()
          : _error != null || st == null
              ? StateView.error(message: _error, onRetry: _load)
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
                        child: Column(
                          children: [
                            SwitchListTile(
                              value: st.isOnline,
                              title: Text(
                                '${st.registrationNumber} (${st.vehicleType.toUpperCase()})',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                '${st.providerName != null && st.providerName!.isNotEmpty ? '${st.providerName} • ' : ''}Duty: ${st.status.toUpperCase()}',
                              ),
                              onChanged: st.status == 'on_trip'
                                  ? null
                                  : (v) => _toggleOnline(v),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.md,
                                0,
                                AppSpacing.md,
                                AppSpacing.sm,
                              ),
                              child: Row(
                                children: [
                                  StatusBadge(
                                    label: st.isOnline ? 'ON DUTY' : 'OFFLINE',
                                    color: st.isOnline
                                        ? AppColors.success
                                        : AppColors.textSecondary,
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  StatusBadge(
                                    label: 'Today: ${st.todayTripsCount} trips',
                                    color: AppColors.moduleAmbulance,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (activeTrip != null && !activeTrip.isTerminal) ...[
                        Card(
                          color:
                              AppColors.primaryContainer.withValues(alpha: 0.35),
                          child: Padding(
                            padding:
                                const EdgeInsets.all(AppSpacing.cardPadding),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Active Trip: ${activeTrip.status.replaceAll('_', ' ').toUpperCase()}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Text('Pickup: ${activeTrip.pickupAddress}'),
                                if (activeTrip.destinationHospitalName !=
                                        null &&
                                    activeTrip
                                        .destinationHospitalName!.isNotEmpty)
                                  Text(
                                    'Destination: ${activeTrip.destinationHospitalName}',
                                  )
                                else if (activeTrip.destinationAddress !=
                                        null &&
                                    activeTrip.destinationAddress!.isNotEmpty)
                                  Text(
                                    'Destination: ${activeTrip.destinationAddress}',
                                  ),
                                if (activeTrip.patientName != null &&
                                    activeTrip.patientName!.isNotEmpty)
                                  Text('Patient: ${activeTrip.patientName}'),
                                const SizedBox(height: AppSpacing.sm),
                                Row(
                                  children: [
                                    if (activeTrip.patientPhone != null &&
                                        activeTrip.patientPhone!.isNotEmpty)
                                      Expanded(
                                        child: CallButton(
                                          phoneNumber: activeTrip.patientPhone!,
                                          label: 'Call Patient',
                                          compact: true,
                                        ),
                                      ),
                                    if (activeTrip.pickupLat != null &&
                                        activeTrip.pickupLng != null) ...[
                                      const SizedBox(width: AppSpacing.xs),
                                      Expanded(
                                        child: OutlinedButton.icon(
                                          onPressed: () {
                                            final goDest = activeTrip.status ==
                                                    'en_route_destination' &&
                                                activeTrip.destinationLat !=
                                                    null &&
                                                activeTrip.destinationLng !=
                                                    null;
                                            openMapsDirections(
                                              goDest
                                                  ? activeTrip.destinationLat!
                                                  : activeTrip.pickupLat!,
                                              goDest
                                                  ? activeTrip.destinationLng!
                                                  : activeTrip.pickupLng!,
                                            );
                                          },
                                          icon: const Icon(Icons.navigation),
                                          label: const Text('Navigate'),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.md),
                                if (_nextStatus(activeTrip.status) != null)
                                  AppButton(
                                    label:
                                        'Mark ${_nextStatus(activeTrip.status)!.replaceAll('_', ' ').toUpperCase()}',
                                    variant: AppButtonVariant.secondary,
                                    onPressed: () async {
                                      await ref
                                          .read(driverRepositoryProvider)
                                          .advanceTripStatus(
                                            tripId: activeTrip.id,
                                            status:
                                                _nextStatus(activeTrip.status)!,
                                          );
                                      await _load();
                                    },
                                  ),
                                if (activeTrip.status == 'accepted' ||
                                    activeTrip.status == 'en_route_pickup') ...[
                                  const SizedBox(height: AppSpacing.xs),
                                  AppButton(
                                    label: 'Cancel Trip',
                                    variant: AppButtonVariant.outlined,
                                    onPressed: () async {
                                      await ref
                                          .read(driverRepositoryProvider)
                                          .cancelTrip(tripId: activeTrip.id);
                                      await _load();
                                    },
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      SectionHeader(title: 'Incoming Offers (${offers.length})'),
                      const SizedBox(height: AppSpacing.xs),
                      if (offers.isEmpty)
                        const Card(
                          child: Padding(
                            padding: EdgeInsets.all(AppSpacing.cardPadding),
                            child: Text(
                              'No incoming dispatch offers right now. Stay online to receive live trip offers.',
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          ),
                        )
                      else
                        ...offers.map(
                          (offer) => Card(
                            child: Padding(
                              padding:
                                  const EdgeInsets.all(AppSpacing.cardPadding),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    offer.pickupAddress,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Type: ${offer.vehicleType.toUpperCase()}'
                                    '${offer.distanceKm != null ? ' • ${offer.distanceKm!.toStringAsFixed(1)} km' : ''}',
                                  ),
                                  const SizedBox(height: AppSpacing.sm),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: AppButton(
                                          label: 'Accept',
                                          variant: AppButtonVariant.secondary,
                                          onPressed: () async {
                                            await ref
                                                .read(driverRepositoryProvider)
                                                .acceptOffer(offer.id);
                                            await _load();
                                          },
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.xs),
                                      Expanded(
                                        child: AppButton(
                                          label: 'Reject',
                                          variant: AppButtonVariant.outlined,
                                          onPressed: () async {
                                            await ref
                                                .read(driverRepositoryProvider)
                                                .rejectOffer(offer.id);
                                            await _load();
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
    );
  }
}

class DriverTripsScreen extends ConsumerStatefulWidget {
  const DriverTripsScreen({super.key});

  @override
  ConsumerState<DriverTripsScreen> createState() => _DriverTripsScreenState();
}

class _DriverTripsScreenState extends ConsumerState<DriverTripsScreen> {
  List<AmbulanceTripModel> _trips = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final list =
          await ref.read(driverRepositoryProvider).fetchDriverTrips();
      if (mounted) setState(() => _trips = list);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navDriverTrips)),
      body: _loading
          ? const StateView.loading()
          : _trips.isEmpty
              ? StateView.empty(onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenPadding,
                      AppSpacing.screenPadding,
                      AppSpacing.screenPadding,
                      AppSpacing.xl,
                    ),
                    itemCount: _trips.length,
                    itemBuilder: (context, index) {
                      final t = _trips[index];
                      return Card(
                        child: ListTile(
                          leading: const Icon(
                            Icons.airport_shuttle,
                            color: AppColors.moduleAmbulance,
                          ),
                          title: Text(t.pickupAddress),
                          subtitle: Text(
                            '${t.vehicleType.toUpperCase()} • ${t.status.replaceAll('_', ' ').toUpperCase()}',
                          ),
                          trailing: t.rating != null
                              ? StatusBadge(
                                  label: '★ ${t.rating}',
                                  color: AppColors.warning,
                                )
                              : null,
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
