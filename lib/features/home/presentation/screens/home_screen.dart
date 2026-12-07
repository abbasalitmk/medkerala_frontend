import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:medkerala/core/l10n/app_localizations.dart';
import 'package:medkerala/core/location/location_provider.dart';
import 'package:medkerala/core/location/location_state.dart';
import 'package:medkerala/core/router/routes.dart';
import 'package:medkerala/core/router/session_provider.dart';
import 'package:medkerala/core/theme/app_colors.dart';
import 'package:medkerala/core/theme/app_spacing.dart';
import 'package:medkerala/core/widgets/widgets.dart';
import 'package:medkerala/features/emergency/data/emergency_repository.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _sendingSos = false;
  bool _didInitialSync = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_didInitialSync) return;
      _didInitialSync = true;
      unawaited(_fetchLocationAndSyncGuest());
    });
  }

  Future<void> _fetchLocationAndSyncGuest() async {
    final loc = await ref.read(currentLocationProvider.notifier).refresh();
    await ref.read(sessionProvider.notifier).syncDeviceLocationAndToken(
          lat: loc.lat,
          lng: loc.lng,
        );
  }

  Future<void> _triggerQuickSos() async {
    setState(() => _sendingSos = true);
    try {
      final loc =
          ref.read(currentLocationProvider).valueOrNull ?? UserLocation.keralaDefault;
      final sos = await ref.read(emergencyRepositoryProvider).triggerSos(
            emergencyTypeCode: 'OTHER',
            lat: loc.lat,
            lng: loc.lng,
            address: loc.address,
          );
      if (mounted) {
        context.push(AppRoutes.sosActivePath(sos.id));
      }
    } catch (_) {
      if (!mounted) return;
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(context.l10n.couldNotSendSos),
          content: const SingleChildScrollView(
            child: HelplineStrip(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(context.l10n.actionClose),
            ),
          ],
        ),
      );
    } finally {
      if (mounted) setState(() => _sendingSos = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final session = ref.watch(sessionProvider);
    final locationAsync = ref.watch(currentLocationProvider);
    final loc = locationAsync.valueOrNull;
    final locAddress = (loc != null && loc.address.trim().isNotEmpty)
        ? loc.address
        : (session.user?.districtName?.trim().isNotEmpty ?? false)
            ? '${session.user!.districtName}, Kerala'
            : loc != null
                ? '${loc.lat.toStringAsFixed(4)}, ${loc.lng.toStringAsFixed(4)}'
                : UserLocation.keralaDefault.address;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SvgPicture.asset(
                'assets/images/medkerala_logo.svg',
                width: 34,
                height: 34,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.appName),
                  Text(
                    locAddress,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: AppColors.textSecondary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => context.push(AppRoutes.notifications),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _fetchLocationAndSyncGuest,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenPadding,
            AppSpacing.screenPadding,
            AppSpacing.screenPadding,
            AppSpacing.xl,
          ),
          children: [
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
              isLoading: _sendingSos,
              onTrigger: _triggerQuickSos,
            ),
            const SizedBox(height: AppSpacing.md),
            const AppBannerArtwork(
              assetPath: 'assets/images/hero_emergency.svg',
              height: 108,
            ),
            const SizedBox(height: AppSpacing.md),
            GridView(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: AppSpacing.cardGap,
                mainAxisSpacing: AppSpacing.cardGap,
                mainAxisExtent: 168,
              ),
              primary: false,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                ModuleCard(
                  title: l10n.moduleHospitalsTitle,
                  subtitle: l10n.moduleHospitalsSubtitle,
                  icon: Icons.local_hospital_rounded,
                  accentColor: AppColors.moduleHospital,
                  onTap: () => context.go(AppRoutes.hospitals),
                ),
                ModuleCard(
                  title: l10n.moduleBloodTitle,
                  subtitle: l10n.moduleBloodSubtitle,
                  icon: Icons.bloodtype_rounded,
                  accentColor: AppColors.moduleBlood,
                  onTap: () => context.go(AppRoutes.blood),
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
            const SectionHeader(title: 'Quick Emergency Protocols'),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                ActionChip(
                  avatar: const Icon(Icons.warning_amber, size: 18),
                  label: const Text('Snake Bite (ASV)'),
                  onPressed: () => context
                      .push(AppRoutes.firstAidDetailPath('SNAKE_BITE')),
                ),
                ActionChip(
                  avatar: const Icon(Icons.pets, size: 18),
                  label: const Text('Rabies / Animal Bite'),
                  onPressed: () =>
                      context.push(AppRoutes.firstAidDetailPath('DOG_BITE')),
                ),
                ActionChip(
                  avatar: const Icon(Icons.car_crash, size: 18),
                  label: const Text('Road Accident'),
                  onPressed: () => context
                      .push(AppRoutes.firstAidDetailPath('ROAD_ACCIDENT')),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            const HelplineStrip(),
          ],
        ),
      ),
    );
  }
}
