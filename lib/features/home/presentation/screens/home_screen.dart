import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:medkerala/core/firebase/firestore_service.dart';
import 'package:medkerala/core/l10n/app_localizations.dart';
import 'package:medkerala/core/l10n/locale_provider.dart';
import 'package:medkerala/core/location/location_provider.dart';
import 'package:medkerala/core/location/location_state.dart';
import 'package:medkerala/core/push/push_service.dart';
import 'package:medkerala/core/router/routes.dart';
import 'package:medkerala/core/router/session_provider.dart';
import 'package:medkerala/core/theme/app_colors.dart';
import 'package:medkerala/core/theme/app_radius.dart';
import 'package:medkerala/core/theme/app_spacing.dart';
import 'package:medkerala/core/widgets/widgets.dart';
import 'package:medkerala/features/ambulance/data/ambulance_repository.dart';
import 'package:medkerala/features/auth/data/auth_repository.dart';
import 'package:medkerala/features/auth/data/user_model.dart';
import 'package:medkerala/features/emergency/data/emergency_repository.dart';
import 'package:medkerala/features/emergency/presentation/screens/emergency_screens.dart';
import 'package:medkerala/features/hospitals/data/hospital_repository.dart';
import 'package:medkerala/features/notifications/data/notification_repository.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with WidgetsBindingObserver {
  bool _locating = false;
  int _unreadCount = 0;
  EmergencyRequestModel? _activeSos;
  AmbulanceTripModel? _activeTrip;
  List<EmergencyTypeModel> _protocols = const [];
  List<HospitalModel> _nearbyHospitals = const [];
  List<DistrictModel> _districts = const [];
  StreamSubscription<dynamic>? _fcmSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _fcmSub = ref.read(pushServiceProvider).onForegroundMessage.listen((_) {
      if (mounted) unawaited(_loadDashboard());
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_loadDashboard());
    });
  }

  @override
  void dispose() {
    unawaited(_fcmSub?.cancel());
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      unawaited(_loadDashboard());
    }
  }

  Future<void> _loadDashboard() async {
    if (mounted) setState(() => _locating = true);
    try {
      final loc = await ref.read(currentLocationProvider.notifier).refresh();
      unawaited(
        ref.read(sessionProvider.notifier).syncDeviceLocationAndToken(
              lat: loc.lat,
              lng: loc.lng,
              address: loc.detailedAddress,
            ),
      );
      await _loadHomeData(loc);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _loadHomeData(UserLocation loc) async {
    final emergencyRepo = ref.read(emergencyRepositoryProvider);
    final hospitalRepo = ref.read(hospitalRepositoryProvider);
    final ambulanceRepo = ref.read(ambulanceRepositoryProvider);
    final notifRepo = ref.read(notificationRepositoryProvider);
    final authRepo = ref.read(authRepositoryProvider);

    final results = await Future.wait<dynamic>([
      emergencyRepo
          .fetchEmergencyTypes()
          .catchError((_) => <EmergencyTypeModel>[]),
      hospitalRepo
          .searchHospitals(lat: loc.lat, lng: loc.lng)
          .catchError((_) => <HospitalModel>[]),
      emergencyRepo.fetchActiveEmergency().catchError((_) => null),
      ambulanceRepo.fetchActiveTrip().catchError((_) => null),
      notifRepo.fetchUnreadCount().catchError((_) => 0),
      authRepo
          .fetchDistricts(lat: loc.lat, lng: loc.lng)
          .catchError((_) => <DistrictModel>[]),
    ]);

    if (!mounted) return;
    setState(() {
      _protocols = results[0] as List<EmergencyTypeModel>;
      _nearbyHospitals = results[1] as List<HospitalModel>;
      _activeSos = results[2] as EmergencyRequestModel?;
      _activeTrip = results[3] as AmbulanceTripModel?;
      _unreadCount = results[4] as int;
      _districts = results[5] as List<DistrictModel>;
    });
  }

  Future<void> _openLocationPicker() async {
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final currentLoc = ref.read(currentLocationProvider).valueOrNull;
    var districts = _districts;
    if (districts.isEmpty) {
      try {
        districts = await ref.read(authRepositoryProvider).fetchDistricts(
              lat: currentLoc?.lat,
              lng: currentLoc?.lng,
            );
        if (mounted) setState(() => _districts = districts);
      } catch (_) {}
    }
    if (!mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.65,
          maxChildSize: 0.9,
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
                    const Icon(Icons.location_on, color: AppColors.primary),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        'Select Location / District',
                        style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                  ],
                ),
              ),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.secondaryContainer,
                  child: Icon(Icons.my_location, color: AppColors.secondary),
                ),
                title: const Text('Detect Current GPS Location'),
                subtitle: Text(l10n.actionRefresh),
                onTap: () async {
                  Navigator.of(ctx).pop();
                  await _loadDashboard();
                },
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView.builder(
                  controller: scrollCtrl,
                  itemCount: districts.length,
                  itemBuilder: (ctx, idx) {
                    final d = districts[idx];
                    return ListTile(
                      leading: const Icon(Icons.place_outlined),
                      title: Text(d.localizedName(lang)),
                      subtitle: Text(d.code),
                      onTap: () async {
                        Navigator.of(ctx).pop();
                        final lat =
                            d.centroidLat ?? UserLocation.keralaDefault.lat;
                        final lng =
                            d.centroidLng ?? UserLocation.keralaDefault.lng;
                        await ref
                            .read(currentLocationProvider.notifier)
                            .setManualLocation(
                              lat: lat,
                              lng: lng,
                              address: '${d.nameEn}, Kerala',
                              districtCode: d.code,
                              districtName: d.nameEn,
                            );
                        final updated =
                            ref.read(currentLocationProvider).valueOrNull ??
                                UserLocation.keralaDefault;
                        await _loadHomeData(updated);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatUpdatedTime(DateTime? dt) {
    if (dt == null) return 'Auto-detected';
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 45) return 'Updated just now';
    if (diff.inMinutes < 60) return 'Updated ${diff.inMinutes}m ago';
    return 'Updated ${diff.inHours}h ago';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final session = ref.watch(sessionProvider);
    final locationAsync = ref.watch(currentLocationProvider);
    final loc = locationAsync.valueOrNull ?? UserLocation.keralaDefault;
    final firestoreUnread =
        ref.watch(firestoreUnreadCountProvider).valueOrNull ?? 0;
    final totalUnread =
        _unreadCount > firestoreUnread ? _unreadCount : firestoreUnread;

    // Auto-detect detailed GPS location each time the user returns to Home tab.
    ref.listen<int>(homeTabVisitTickProvider, (_, __) {
      unawaited(_loadDashboard());
    });

    final sourceLabel = loc.source == LocationSource.gps
        ? 'LIVE GPS'
        : loc.source == LocationSource.manual
            ? 'SELECTED'
            : 'DISTRICT';

    final displayName = (!session.isGuest &&
            (session.user?.fullName.trim().isNotEmpty ?? false))
        ? session.user!.fullName.trim().split(' ').first
        : 'Guest';

    return Scaffold(
      appBar: AppBar(
        title: InkWell(
          onTap: _openLocationPicker,
          borderRadius: AppRadius.smAll,
          child: Row(
            children: [
              const MedKeralaLogo(size: 36, borderRadius: 10),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          l10n.appName,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppColors.brandNavy,
                              ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.secondaryContainer,
                            borderRadius: AppRadius.pillAll,
                          ),
                          child: const Text(
                            'LIVE',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: AppColors.secondary,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on,
                          size: 13,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 2),
                        Flexible(
                          child: Text(
                            _locating
                                ? 'Detecting live location...'
                                : loc.compactAddress,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: AppColors.textSecondary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const Icon(
                          Icons.keyboard_arrow_down,
                          size: 15,
                          color: AppColors.secondary,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              final next =
                  lang == 'ml' ? const Locale('en') : const Locale('ml');
              ref.read(localeProvider.notifier).setLocale(next);
            },
            style: TextButton.styleFrom(
              minimumSize: const Size(44, 36),
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            child: Text(
              lang == 'ml' ? 'EN' : 'മല',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: AppColors.brandNavy,
              ),
            ),
          ),
          IconButton(
            icon: Badge(
              isLabelVisible: totalUnread > 0,
              label: Text('$totalUnread'),
              child: const Icon(Icons.notifications_outlined),
            ),
            onPressed: () => context
                .push(AppRoutes.notifications)
                .then((_) => _loadDashboard()),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadDashboard,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenPadding,
            AppSpacing.sm,
            AppSpacing.screenPadding,
            AppSpacing.xl,
          ),
          children: [
            // Stitch Greeting Row
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hi, $displayName',
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: AppColors.brandNavy,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        session.isGuest
                            ? 'Tap Profile to sign in & save your family contacts'
                            : 'Protected on Kerala Emergency Healthcare Grid',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                      ),
                    ],
                  ),
                ),
                InkWell(
                  onTap: () => context.go(AppRoutes.profile),
                  borderRadius: AppRadius.pillAll,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: AppColors.secondaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      session.isGuest
                          ? Icons.person_outline_rounded
                          : Icons.verified_user_rounded,
                      color: AppColors.secondary,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),

            // Detailed Auto-Detected Live Location Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          loc.source == LocationSource.gps
                              ? Icons.my_location
                              : Icons.location_on,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        StatusBadge(
                          label: _locating ? 'LOCATING...' : sourceLabel,
                          color: loc.source == LocationSource.gps
                              ? AppColors.success
                              : AppColors.secondary,
                        ),
                        if (loc.districtName != null &&
                            loc.districtName!.isNotEmpty) ...[
                          const SizedBox(width: AppSpacing.xxs),
                          StatusBadge(
                            label: loc.districtName!,
                            color: AppColors.info,
                          ),
                        ],
                        const Spacer(),
                        if (_locating)
                          const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        else
                          IconButton(
                            tooltip: 'Refresh GPS',
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.refresh, size: 18),
                            onPressed: _loadDashboard,
                          ),
                        TextButton(
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                          ),
                          onPressed: _openLocationPicker,
                          child: const Text('Change'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      loc.detailedAddress,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${loc.lat.toStringAsFixed(4)}, ${loc.lng.toStringAsFixed(4)}'
                      '${loc.pincode.isNotEmpty ? ' • PIN ${loc.pincode}' : ''}'
                      ' • ${_formatUpdatedTime(loc.updatedAt)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),

            if (_activeSos != null && _activeSos!.isActive) ...[
              Card(
                color: AppColors.primaryContainer,
                child: ListTile(
                  leading: const Icon(
                    Icons.emergency_share_rounded,
                    color: AppColors.primary,
                  ),
                  title: Text(
                    '${l10n.activeSosBannerTitle}: ${_activeSos!.emergencyTypeName}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.onPrimaryContainer,
                    ),
                  ),
                  subtitle: Text(
                    'Status: ${_activeSos!.status.toUpperCase()} • Tap to view live alerts',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () =>
                      context.push(AppRoutes.sosActivePath(_activeSos!.id)),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
            ],
            if (_activeTrip != null && !_activeTrip!.isTerminal) ...[
              Card(
                color: AppColors.secondaryContainer,
                child: ListTile(
                  leading: const Icon(
                    Icons.airport_shuttle_rounded,
                    color: AppColors.secondary,
                  ),
                  title: Text(
                    l10n.activeTripBannerTitle,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSecondaryContainer,
                    ),
                  ),
                  subtitle: Text(
                    '${_activeTrip!.vehicleType.toUpperCase()} • ${_activeTrip!.status.replaceAll('_', ' ').toUpperCase()}',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context
                      .push(AppRoutes.ambulanceTripPath(_activeTrip!.id)),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
            ],
            if (session.isDriver) ...[
              Card(
                color: AppColors.moduleAmbulance.withValues(alpha: 0.1),
                child: ListTile(
                  leading: const Icon(
                    Icons.local_shipping_rounded,
                    color: AppColors.moduleAmbulance,
                  ),
                  title: Text(l10n.navDriverHome),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.go(AppRoutes.driverHome),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            SosButton(
              onTrigger: () => context.push(AppRoutes.sosTriggerPath()),
            ),
            const SizedBox(height: AppSpacing.md),

            // Stitch Statewide Rapid Response Hero Banner
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                borderRadius: AppRadius.lgAll,
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.brandNavyDark,
                    AppColors.brandNavy,
                    AppColors.secondary,
                  ],
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.emeraldBright.withValues(alpha: 0.25),
                            borderRadius: AppRadius.pillAll,
                          ),
                          child: const Text(
                            'STATEWIDE NETWORK',
                            style: TextStyle(
                              color: AppColors.onPrimary,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        const Text(
                          '24/7 Rapid Response',
                          style: TextStyle(
                            color: AppColors.onPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Instant triage, antivenom & verified emergency hospitals across 14 districts.',
                          style: TextStyle(
                            color: AppColors.onPrimary.withValues(alpha: 0.88),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  const MedKeralaLogo(size: 56, borderRadius: 14),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            SectionHeader(
              title: 'Services',
              actionLabel: 'INSTANT ACCESS',
              onAction: () => context.push(AppRoutes.emergency),
            ),
            const SizedBox(height: AppSpacing.xs),
            GridView(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: AppSpacing.cardGap,
                mainAxisSpacing: AppSpacing.cardGap,
                mainAxisExtent: 162,
              ),
              primary: false,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                ModuleCard(
                  title: l10n.moduleBloodTitle,
                  subtitle: l10n.moduleBloodSubtitle,
                  icon: Icons.bloodtype_rounded,
                  accentColor: AppColors.moduleBlood,
                  onTap: () => context.go(AppRoutes.blood),
                ),
                ModuleCard(
                  title: l10n.moduleHospitalsTitle,
                  subtitle: l10n.moduleHospitalsSubtitle,
                  icon: Icons.local_hospital_rounded,
                  accentColor: AppColors.moduleHospital,
                  onTap: () => context.go(AppRoutes.hospitals),
                ),
                ModuleCard(
                  title: l10n.moduleAmbulanceTitle,
                  subtitle: l10n.moduleAmbulanceSubtitle,
                  icon: Icons.airport_shuttle_rounded,
                  accentColor: AppColors.moduleAmbulance,
                  onTap: () => context.go(AppRoutes.ambulance),
                ),
                ModuleCard(
                  title: l10n.moduleEmergencyTitle,
                  subtitle: l10n.moduleEmergencySubtitle,
                  icon: Icons.medical_services_rounded,
                  accentColor: AppColors.moduleEmergency,
                  onTap: () => context.push(AppRoutes.emergency),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            SectionHeader(
              title: l10n.quickEmergencyProtocols,
              actionLabel: l10n.viewAllLabel,
              onAction: () => context.push(AppRoutes.emergency),
            ),
            const SizedBox(height: AppSpacing.xs),
            SizedBox(
              height: 112,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _protocols.isNotEmpty ? _protocols.take(7).length : 4,
                separatorBuilder: (_, __) =>
                    const SizedBox(width: AppSpacing.xs),
                itemBuilder: (context, index) {
                  if (_protocols.isEmpty) {
                    const fallback = [
                      ('SNAKE_BITE', 'Snake Bite (ASV)', 'snake'),
                      ('DOG_BITE', 'Dog Bite (ARV)', 'dog'),
                      ('ROAD_ACCIDENT', 'Road Accident', 'accident'),
                      ('CARDIAC', 'Heart Attack', 'heart'),
                    ];
                    final item = fallback[index];
                    final accent = emergencyColorFor(item.$1);
                    return _ProtocolTile(
                      label: item.$2,
                      icon: emergencyIconFor(item.$3),
                      accent: accent,
                      onTap: () =>
                          context.push(AppRoutes.firstAidDetailPath(item.$1)),
                    );
                  }
                  final t = _protocols[index];
                  final accent = emergencyColorFor(t.code);
                  return _ProtocolTile(
                    label: t.localizedName(lang),
                    icon: emergencyIconFor(t.icon),
                    accent: accent,
                    badge: t.requiredFacilities.isNotEmpty
                        ? t.requiredFacilities.first
                        : null,
                    onTap: () =>
                        context.push(AppRoutes.firstAidDetailPath(t.code)),
                  );
                },
              ),
            ),
            if (_nearbyHospitals.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              SectionHeader(
                title:
                    '${l10n.nearbyHospitalsTitle} (${_nearbyHospitals.length})',
                actionLabel: l10n.viewAllLabel,
                onAction: () => context.go(AppRoutes.hospitals),
              ),
              const SizedBox(height: AppSpacing.xs),
              ..._nearbyHospitals.take(5).map((h) {
                final phone = (h.phoneEmergency?.isNotEmpty ?? false)
                    ? h.phoneEmergency!
                    : h.phonePrimary;
                return Card(
                  margin: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: InkWell(
                    borderRadius: AppRadius.lgAll,
                    onTap: () =>
                        context.push(AppRoutes.hospitalDetailPath(h.id)),
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceTint,
                                  borderRadius: AppRadius.smAll,
                                ),
                                child: const Icon(
                                  Icons.local_hospital_rounded,
                                  color: AppColors.brandNavy,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            h.localizedName(lang),
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.brandNavy,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        if (h.is24x7)
                                          const StatusBadge(
                                            label: '24/7',
                                            color: AppColors.secondary,
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${h.distanceKm != null ? l10n.distanceKm(h.distanceKm!.toStringAsFixed(1)) : h.address} • ${h.displayOwnership}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: AppColors.textSecondary,
                                          ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Row(
                            children: [
                              if (phone.isNotEmpty)
                                Expanded(
                                  child: FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppColors.brandNavy,
                                      foregroundColor: AppColors.onPrimary,
                                      minimumSize: const Size(0, 40),
                                    ),
                                    onPressed: () => dialPhoneNumber(phone),
                                    icon: const Icon(Icons.call, size: 16),
                                    label: Text(l10n.actionCall),
                                  ),
                                ),
                              if (phone.isNotEmpty &&
                                  h.lat != null &&
                                  h.lng != null)
                                const SizedBox(width: AppSpacing.xs),
                              if (h.lat != null && h.lng != null)
                                Expanded(
                                  child: FilledButton.tonalIcon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppColors.surfaceTint,
                                      foregroundColor: AppColors.brandNavy,
                                      minimumSize: const Size(0, 40),
                                    ),
                                    onPressed: () =>
                                        openMapsDirections(h.lat!, h.lng!),
                                    icon:
                                        const Icon(Icons.directions, size: 16),
                                    label: Text(l10n.actionDirections),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: AppColors.surfaceTint,
                borderRadius: AppRadius.mdAll,
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.verified_rounded,
                    color: AppColors.secondary,
                    size: 20,
                  ),
                  SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      'Directly synchronized with the Kerala State Health Directory for instant emergency validity.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            const HelplineStrip(),
          ],
        ),
      ),
    );
  }
}

class _ProtocolTile extends StatelessWidget {
  const _ProtocolTile({
    required this.label,
    required this.icon,
    required this.accent,
    required this.onTap,
    this.badge,
  });

  final String label;
  final IconData icon;
  final Color accent;
  final String? badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 124,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.14),
                        borderRadius: AppRadius.smAll,
                      ),
                      child: Icon(icon, color: accent, size: 20),
                    ),
                    const Spacer(),
                    if (badge != null) StatusBadge(label: badge!, color: accent),
                  ],
                ),
                const Spacer(),
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
