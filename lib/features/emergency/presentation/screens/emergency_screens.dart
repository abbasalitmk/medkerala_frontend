import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:medkerala/core/errors/app_exception.dart';
import 'package:medkerala/core/firebase/firebase_auth_service.dart';
import 'package:medkerala/core/firebase/firestore_service.dart';
import 'package:medkerala/core/l10n/app_localizations.dart';
import 'package:medkerala/core/location/location_provider.dart';
import 'package:medkerala/core/location/location_state.dart';
import 'package:medkerala/core/network/endpoints.dart';
import 'package:medkerala/core/realtime/ws_providers.dart';
import 'package:medkerala/core/router/routes.dart';
import 'package:medkerala/core/theme/app_colors.dart';
import 'package:medkerala/core/theme/app_radius.dart';
import 'package:medkerala/core/theme/app_spacing.dart';
import 'package:medkerala/core/widgets/widgets.dart';
import 'package:medkerala/features/emergency/data/emergency_repository.dart';
import 'package:medkerala/features/hospitals/data/hospital_repository.dart';

IconData emergencyIconFor(String iconOrCode) {
  switch (iconOrCode.toLowerCase()) {
    case 'snake':
    case 'snake_bite':
      return Icons.pest_control_rounded;
    case 'dog':
    case 'dog_bite':
    case 'animal':
    case 'animal_bite':
      return Icons.pets_rounded;
    case 'accident':
    case 'road_accident':
      return Icons.car_crash_rounded;
    case 'burns':
      return Icons.local_fire_department_rounded;
    case 'heart':
    case 'cardiac':
      return Icons.favorite_rounded;
    case 'stroke':
      return Icons.psychology_rounded;
    case 'poison':
    case 'poisoning':
      return Icons.science_rounded;
    case 'drowning':
      return Icons.water_rounded;
    case 'pregnancy':
      return Icons.pregnant_woman_rounded;
    default:
      return Icons.medical_services_rounded;
  }
}

Color emergencyColorFor(String code) {
  switch (code.toUpperCase()) {
    case 'SNAKE_BITE':
      return AppColors.success;
    case 'DOG_BITE':
    case 'ANIMAL_BITE':
      return AppColors.moduleAmbulance;
    case 'ROAD_ACCIDENT':
    case 'CARDIAC':
      return AppColors.primary;
    case 'BURNS':
      return AppColors.error;
    case 'STROKE':
    case 'POISONING':
      return AppColors.moduleEmergency;
    case 'DROWNING':
      return AppColors.info;
    case 'PREGNANCY':
      return AppColors.moduleBlood;
    default:
      return AppColors.secondary;
  }
}

IconData helplineIconFor(String category) {
  switch (category.toLowerCase()) {
    case 'ambulance':
      return Icons.airport_shuttle_rounded;
    case 'police':
      return Icons.local_police_rounded;
    case 'fire':
      return Icons.local_fire_department_rounded;
    case 'health':
      return Icons.health_and_safety_rounded;
    case 'women':
      return Icons.support_agent_rounded;
    case 'child':
      return Icons.child_care_rounded;
    case 'disaster':
      return Icons.warning_amber_rounded;
    case 'poison':
      return Icons.science_rounded;
    default:
      return Icons.emergency_rounded;
  }
}

String formatFacilityLabel(String code) {
  switch (code.toUpperCase()) {
    case 'ASV':
      return 'Anti-Snake Venom (ASV)';
    case 'ARV':
      return 'Anti-Rabies Vaccine (ARV)';
    case 'RIG':
      return 'Rabies Immunoglobulin';
    case 'ICU':
      return 'ICU';
    case 'NICU':
      return 'NICU';
    case 'PICU':
      return 'PICU';
    case 'EMERGENCY_DEPT':
      return '24x7 Casualty';
    case 'TRAUMA_CARE':
      return 'Trauma Care';
    case 'CT_SCAN':
      return 'CT Scan';
    case 'MRI':
      return 'MRI Scan';
    case 'CATH_LAB':
      return 'Cath Lab';
    case 'STROKE_UNIT':
      return 'Stroke Unit';
    case 'BURNS_UNIT':
      return 'Burns Unit';
    case 'BLOOD_BANK':
      return 'Blood Bank';
    case 'VENTILATOR':
      return 'Ventilator';
    case 'OPERATION_THEATRE':
      return 'Emergency OT';
    case 'LABOUR_ROOM':
      return 'Labour Room';
    case 'POISON_TREATMENT':
      return 'Poison Centre';
    case 'DIALYSIS':
      return 'Dialysis';
    default:
      return code.replaceAll('_', ' ');
  }
}

class EmergencyGuideScreen extends ConsumerStatefulWidget {
  const EmergencyGuideScreen({super.key});

  @override
  ConsumerState<EmergencyGuideScreen> createState() =>
      _EmergencyGuideScreenState();
}

class _EmergencyGuideScreenState extends ConsumerState<EmergencyGuideScreen> {
  final _searchController = TextEditingController();
  List<EmergencyTypeModel> _types = const [];
  List<HelplineModel> _helplines = const [];
  bool _loading = true;
  String _query = '';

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
    setState(() => _loading = true);
    try {
      final repo = ref.read(emergencyRepositoryProvider);
      final loc = ref.read(currentLocationProvider).valueOrNull;
      final results = await Future.wait<dynamic>([
        repo.fetchEmergencyTypes(),
        repo.fetchHelplines(lat: loc?.lat, lng: loc?.lng),
      ]);
      if (mounted) {
        setState(() {
          _types = results[0] as List<EmergencyTypeModel>;
          _helplines = results[1] as List<HelplineModel>;
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final q = _query.trim().toLowerCase();
    final filteredTypes = q.isEmpty
        ? _types
        : _types.where((t) {
            return t.nameEn.toLowerCase().contains(q) ||
                t.nameMl.toLowerCase().contains(q) ||
                t.descriptionEn.toLowerCase().contains(q) ||
                t.requiredFacilities.any((f) => f.toLowerCase().contains(q));
          }).toList();
    final filteredHelplines = q.isEmpty
        ? _helplines
        : _helplines.where((h) {
            return h.nameEn.toLowerCase().contains(q) ||
                h.nameMl.toLowerCase().contains(q) ||
                h.number.contains(q) ||
                h.category.toLowerCase().contains(q);
          }).toList();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.moduleEmergencyTitle)),
      body: _loading
          ? const StateView.loading()
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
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
                    assetPath: 'assets/images/hero_emergency.svg',
                    height: 108,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SosButton(
                    onTrigger: () => context.push(AppRoutes.sosTriggerPath()),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const HelplineStrip(),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: _searchController,
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: '${l10n.actionSearch} (Snake bite, Cardiac, 108...)',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _query.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _query = '');
                              },
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SectionHeader(title: l10n.firstAidGuidesTitle),
                  const SizedBox(height: AppSpacing.xs),
                  if (filteredTypes.isEmpty)
                    StateView.empty(onRetry: _load)
                  else
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final cols = constraints.maxWidth >= 600 ? 3 : 2;
                        return GridView.builder(
                          shrinkWrap: true,
                          primary: false,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: cols,
                            crossAxisSpacing: AppSpacing.cardGap,
                            mainAxisSpacing: AppSpacing.cardGap,
                            mainAxisExtent: 176,
                          ),
                          itemCount: filteredTypes.length,
                          itemBuilder: (context, index) {
                            final t = filteredTypes[index];
                            final accent = emergencyColorFor(t.code);
                            final dosCount = t.localizedDos(lang).length;
                            return Card(
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                onTap: () => context.push(
                                  AppRoutes.firstAidDetailPath(t.code),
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
                                          Container(
                                            width: 40,
                                            height: 40,
                                            decoration: BoxDecoration(
                                              color: accent.withValues(
                                                alpha: 0.14,
                                              ),
                                              borderRadius: AppRadius.mdAll,
                                            ),
                                            child: Icon(
                                              emergencyIconFor(t.icon),
                                              color: accent,
                                              size: 22,
                                            ),
                                          ),
                                          const Spacer(),
                                          if (t.recommendedVehicleType != 'any')
                                            StatusBadge(
                                              label: t.recommendedVehicleType
                                                  .toUpperCase(),
                                              color: accent,
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: AppSpacing.xs),
                                      Text(
                                        t.localizedName(lang),
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Expanded(
                                        child: Text(
                                          t.localizedDescription(lang),
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                color: AppColors.textSecondary,
                                              ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.checklist_rounded,
                                            size: 14,
                                            color: accent,
                                          ),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              '$dosCount steps',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .labelSmall
                                                  ?.copyWith(
                                                    color: accent,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          const Icon(
                                            Icons.chevron_right,
                                            size: 18,
                                            color: AppColors.textSecondary,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  const SizedBox(height: AppSpacing.lg),
                  SectionHeader(title: l10n.keralaHelplinesTitle),
                  const SizedBox(height: AppSpacing.xs),
                  ...filteredHelplines.map(
                    (hl) => Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppColors.primaryContainer,
                          child: Icon(
                            helplineIconFor(hl.category),
                            color: AppColors.primary,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          hl.localizedName(lang),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${hl.number} • ${hl.category.toUpperCase()}',
                        ),
                        trailing: CallButton(
                          phoneNumber: hl.number,
                          label: hl.number,
                          compact: true,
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

class FirstAidDetailScreen extends ConsumerStatefulWidget {
  const FirstAidDetailScreen({required this.code, super.key});

  final String code;

  @override
  ConsumerState<FirstAidDetailScreen> createState() =>
      _FirstAidDetailScreenState();
}

class _FirstAidDetailScreenState extends ConsumerState<FirstAidDetailScreen> {
  EmergencyTypeModel? _type;
  List<HospitalModel> _hospitals = const [];
  bool _loading = true;
  bool _hospitalsLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _hospitalsLoading = true;
    });
    try {
      final repo = ref.read(emergencyRepositoryProvider);
      final types = await repo.fetchEmergencyTypes();
      final match = types
              .where((t) => t.code.toUpperCase() == widget.code.toUpperCase())
              .firstOrNull ??
          (types.isNotEmpty ? types.first : null);
      if (mounted) {
        setState(() {
          _type = match;
          _loading = false;
        });
      }

      List<HospitalModel> hospitals = const [];
      try {
        final loc = ref.read(currentLocationProvider).valueOrNull ??
            UserLocation.keralaDefault;
        hospitals = await repo.fetchSuitableHospitals(
          emergencyCode: match?.code ?? widget.code,
          lat: loc.lat,
          lng: loc.lng,
        );
      } catch (_) {}
      if (mounted) {
        setState(() {
          _hospitals = hospitals;
          _hospitalsLoading = false;
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _hospitalsLoading = false;
        });
      }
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
    final t = _type;
    final accent = emergencyColorFor(t?.code ?? widget.code);
    final dos = t?.localizedDos(lang) ?? const <String>[];
    final donts = t?.localizedDonts(lang) ?? const <String>[];
    final hasPartialMatch = _hospitals.any((h) => h.missingFacilities.isNotEmpty);

    return Scaffold(
      appBar: AppBar(
        title: Text(t?.localizedName(lang) ?? widget.code),
        actions: [
          IconButton(
            tooltip: l10n.actionRefresh,
            icon: const Icon(Icons.refresh),
            onPressed: _load,
          ),
        ],
      ),
      body: _loading
          ? const StateView.loading()
          : t == null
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
                      // Hero Header Card
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.cardPadding),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.08),
                          borderRadius: AppRadius.lgAll,
                          border: Border.all(
                            color: accent.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 52,
                                  height: 52,
                                  decoration: BoxDecoration(
                                    color: accent.withValues(alpha: 0.16),
                                    borderRadius: AppRadius.mdAll,
                                  ),
                                  child: Icon(
                                    emergencyIconFor(t.icon),
                                    color: accent,
                                    size: 28,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        t.localizedName(lang),
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleLarge
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        t.localizedDescription(lang),
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.copyWith(
                                              color: AppColors.textSecondary,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            if (t.requiredFacilities.isNotEmpty ||
                                t.recommendedVehicleType != 'any') ...[
                              const SizedBox(height: AppSpacing.sm),
                              Wrap(
                                spacing: AppSpacing.xs,
                                runSpacing: AppSpacing.xxs,
                                children: [
                                  if (t.recommendedVehicleType != 'any')
                                    StatusBadge(
                                      label:
                                          '${t.recommendedVehicleType.toUpperCase()} Ambulance',
                                      color: AppColors.moduleAmbulance,
                                    ),
                                  ...t.requiredFacilities.map(
                                    (f) => StatusBadge(
                                      label: formatFacilityLabel(f),
                                      color: accent,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),

                      // Prominent SOS Trigger CTA
                      SosButton(
                        onTrigger: () => context.push(
                          AppRoutes.sosTriggerPath(code: t.code),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),

                      // DO — Immediate Steps Card
                      _FirstAidChecklistCard(
                        title: l10n.doImmediateSteps,
                        items: dos,
                        accentColor: AppColors.success,
                        icon: Icons.check_circle_rounded,
                        numbered: true,
                      ),
                      const SizedBox(height: AppSpacing.md),

                      // DON'T — Avoid Card
                      _FirstAidChecklistCard(
                        title: l10n.dontAvoidSteps,
                        items: donts,
                        accentColor: AppColors.error,
                        icon: Icons.cancel_rounded,
                        numbered: false,
                      ),
                      const SizedBox(height: AppSpacing.lg),

                      // Suitable Nearby Hospitals
                      SectionHeader(
                        title:
                            '${l10n.suitableNearbyHospitals} (${_hospitals.length})',
                        actionLabel: l10n.viewAllLabel,
                        onAction: () => context.go(AppRoutes.hospitals),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      if (hasPartialMatch) ...[
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          decoration: BoxDecoration(
                            color: AppColors.warning.withValues(alpha: 0.14),
                            borderRadius: AppRadius.mdAll,
                            border: Border.all(
                              color: AppColors.warning.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.warning_amber_rounded,
                                color: AppColors.warning,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Expanded(
                                child: Text(
                                  l10n.partialMatchWarning,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                      if (_hospitalsLoading)
                        const Padding(
                          padding: EdgeInsets.all(AppSpacing.md),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (_hospitals.isEmpty)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.cardPadding),
                            child: Text(
                              l10n.emptyResultsBody,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        )
                      else
                        ..._hospitals.map(
                              (h) => _SuitableHospitalCard(
                                hospital: h,
                                lang: lang,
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

class _FirstAidChecklistCard extends StatelessWidget {
  const _FirstAidChecklistCard({
    required this.title,
    required this.items,
    required this.accentColor,
    required this.icon,
    required this.numbered,
  });

  final String title;
  final List<String> items;
  final Color accentColor;
  final IconData icon;
  final bool numbered;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.06),
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: accentColor.withValues(alpha: 0.28)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: accentColor, size: 22),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: accentColor,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            if (items.isEmpty)
              const Text(
                'Follow official 108 medical dispatcher guidance.',
                style: TextStyle(color: AppColors.textSecondary),
              )
            else
              ...items.asMap().entries.map((entry) {
                final idx = entry.key;
                final text = entry.value;
                return Padding(
                  padding: EdgeInsets.only(
                    bottom: idx == items.length - 1 ? 0 : AppSpacing.sm,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (numbered)
                        Container(
                          width: 24,
                          height: 24,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: accentColor,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '${idx + 1}',
                            style: const TextStyle(
                              color: AppColors.onPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        )
                      else
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Icon(icon, color: accentColor, size: 20),
                        ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          text,
                          style:
                              Theme.of(context).textTheme.bodyLarge?.copyWith(
                                    height: 1.4,
                                    color: AppColors.textPrimary,
                                  ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _SuitableHospitalCard extends StatelessWidget {
  const _SuitableHospitalCard({required this.hospital, required this.lang});

  final HospitalModel hospital;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final phone = (hospital.phoneEmergency?.isNotEmpty ?? false)
        ? hospital.phoneEmergency!
        : hospital.phonePrimary;

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: InkWell(
        borderRadius: AppRadius.mdAll,
        onTap: () => context.push(AppRoutes.hospitalDetailPath(hospital.id)),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.cardPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hospital.localizedName(lang),
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          hospital.fullAddress,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: AppColors.textSecondary),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  if (hospital.distanceKm != null) ...[
                    const SizedBox(width: AppSpacing.xs),
                    StatusBadge(
                      label: l10n.distanceKm(
                        hospital.distanceKm!.toStringAsFixed(1),
                      ),
                      color: AppColors.moduleHospital,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.xxs,
                runSpacing: 4,
                children: [
                  StatusBadge(
                    label: hospital.displayOwnership,
                    color: hospital.ownership == 'government'
                        ? AppColors.secondary
                        : AppColors.info,
                  ),
                  if (hospital.is24x7)
                    const StatusBadge(
                      label: '24x7',
                      color: AppColors.success,
                    ),
                  ...hospital.matchedFacilities.map(
                    (f) => StatusBadge(
                      label: '✓ $f',
                      color: AppColors.success,
                    ),
                  ),
                  ...hospital.missingFacilities.map(
                    (f) => StatusBadge(
                      label: 'Missing $f',
                      color: AppColors.warning,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  if (phone.isNotEmpty)
                    Expanded(
                      child: CallButton(
                        phoneNumber: phone,
                        label: l10n.actionCall,
                        compact: true,
                      ),
                    ),
                  if (hospital.lat != null && hospital.lng != null) ...[
                    if (phone.isNotEmpty) const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            openMapsDirections(hospital.lat!, hospital.lng!),
                        icon: const Icon(Icons.directions, size: 18),
                        label: Text(l10n.actionDirections),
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
  }
}

class SosTriggerScreen extends ConsumerStatefulWidget {
  const SosTriggerScreen({this.initialCode, super.key});

  final String? initialCode;

  @override
  ConsumerState<SosTriggerScreen> createState() => _SosTriggerScreenState();
}

class _SosTriggerScreenState extends ConsumerState<SosTriggerScreen> {
  List<EmergencyTypeModel> _types = const [];
  String _selectedCode = 'OTHER';
  bool _requestAmbulance = true;
  bool _notifyContacts = true;
  bool _forSelf = true;
  int _patientCount = 1;
  final _patientNameController = TextEditingController();
  final _descriptionController = TextEditingController();
  bool _loadingTypes = true;
  bool _countingDown = false;
  int _countdown = 5;
  Timer? _timer;
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.initialCode != null && widget.initialCode!.isNotEmpty) {
      _selectedCode = widget.initialCode!.toUpperCase();
    }
    _loadTypes();
  }

  Future<void> _loadTypes() async {
    try {
      final list =
          await ref.read(emergencyRepositoryProvider).fetchEmergencyTypes();
      if (mounted) {
        setState(() {
          _types = list;
          _loadingTypes = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingTypes = false);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _patientNameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _startCountdown() {
    HapticFeedback.heavyImpact();
    setState(() {
      _countingDown = true;
      _countdown = 5;
      _error = null;
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_countdown <= 1) {
        timer.cancel();
        _sendSosNow();
      } else {
        HapticFeedback.mediumImpact();
        setState(() => _countdown--);
      }
    });
  }

  void _cancelCountdown() {
    _timer?.cancel();
    setState(() => _countingDown = false);
  }

  Future<void> _sendSosNow() async {
    _timer?.cancel();
    setState(() {
      _countingDown = false;
      _sending = true;
      _error = null;
    });

    try {
      final loc = ref.read(currentLocationProvider).valueOrNull ??
          UserLocation.keralaDefault;
      final sos = await ref.read(emergencyRepositoryProvider).triggerSos(
            emergencyTypeCode: _selectedCode,
            lat: loc.lat,
            lng: loc.lng,
            address: loc.detailedAddress,
            description: _descriptionController.text.trim(),
            forSelf: _forSelf,
            patientName: _forSelf ? '' : _patientNameController.text.trim(),
            patientCount: _patientCount,
            requestAmbulance: _requestAmbulance,
            notifyContacts: _notifyContacts,
          );
      final fbUid = ref.read(firebaseAuthServiceProvider).currentUid;
      if (fbUid != null) {
        unawaited(
          ref.read(firestoreServiceProvider).upsertLiveSos(
                sosId: sos.id,
                uid: fbUid,
                emergencyTypeCode: _selectedCode,
                lat: loc.lat,
                lng: loc.lng,
                address: loc.detailedAddress,
              ),
        );
      }
      if (mounted) {
        context.pushReplacement(AppRoutes.sosActivePath(sos.id));
      }
    } on AppException catch (err) {
      if (err.code == 'ACTIVE_SOS_EXISTS') {
        final active =
            await ref.read(emergencyRepositoryProvider).fetchActiveEmergency();
        if (mounted && active != null) {
          context.pushReplacement(AppRoutes.sosActivePath(active.id));
          return;
        }
      }
      if (mounted) {
        setState(() => _error = context.l10n.messageForErrorCode(err.code));
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = context.l10n.couldNotSendSos);
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final loc = ref.watch(currentLocationProvider).valueOrNull ??
        UserLocation.keralaDefault;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.triggerSosTitle)),
      body: SafeArea(
        child: _countingDown
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 120,
                        height: 120,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                          border:
                              Border.all(color: AppColors.primary, width: 4),
                        ),
                        child: Text(
                          '$_countdown',
                          style: Theme.of(context)
                              .textTheme
                              .displaySmall
                              ?.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w900,
                              ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        l10n.sendingSos,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        loc.address,
                        style: const TextStyle(color: AppColors.textSecondary),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      AppButton(
                        label: l10n.sendSosNow,
                        icon: Icons.sos_rounded,
                        onPressed: _sendSosNow,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      AppButton(
                        label: l10n.actionCancel,
                        variant: AppButtonVariant.outlined,
                        onPressed: _cancelCountdown,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      const HelplineStrip(),
                    ],
                  ),
                ),
              )
            : ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenPadding,
                  AppSpacing.screenPadding,
                  AppSpacing.screenPadding,
                  AppSpacing.xl,
                ),
                children: [
                  const HelplineStrip(),
                  const SizedBox(height: AppSpacing.md),
                  if (_error != null) ...[
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: AppColors.primaryContainer,
                        borderRadius: AppRadius.mdAll,
                      ),
                      child: Text(
                        _error!,
                        style: const TextStyle(
                          color: AppColors.onPrimaryContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  Card(
                    child: ListTile(
                      leading: const Icon(
                        Icons.my_location,
                        color: AppColors.primary,
                      ),
                      title: const Text('SOS Location'),
                      subtitle: Text(loc.detailedAddress),
                      trailing: TextButton(
                        onPressed: () =>
                            ref.read(currentLocationProvider.notifier).refresh(),
                        child: Text(l10n.actionRefresh),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const SectionHeader(title: 'Select Emergency Type'),
                  const SizedBox(height: AppSpacing.xs),
                  if (_loadingTypes)
                    const LinearProgressIndicator()
                  else
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: _types.map((t) {
                        final selected = _selectedCode == t.code;
                        final accent = emergencyColorFor(t.code);
                        return ChoiceChip(
                          avatar: Icon(
                            emergencyIconFor(t.icon),
                            size: 18,
                            color: selected ? AppColors.onPrimary : accent,
                          ),
                          label: Text(t.localizedName(lang)),
                          selected: selected,
                          selectedColor: accent,
                          labelStyle: TextStyle(
                            color: selected
                                ? AppColors.onPrimary
                                : AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) =>
                              setState(() => _selectedCode = t.code),
                        );
                      }).toList(),
                    ),
                  const SizedBox(height: AppSpacing.md),
                  Card(
                    child: Column(
                      children: [
                        SwitchListTile(
                          value: _requestAmbulance,
                          title: Text(l10n.requestAmbulanceOption),
                          secondary: const Icon(
                            Icons.airport_shuttle_rounded,
                            color: AppColors.moduleAmbulance,
                          ),
                          onChanged: (v) =>
                              setState(() => _requestAmbulance = v),
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          value: _notifyContacts,
                          title: Text(l10n.notifyContactsOption),
                          secondary: const Icon(
                            Icons.contacts_rounded,
                            color: AppColors.secondary,
                          ),
                          onChanged: (v) => setState(() => _notifyContacts = v),
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          value: _forSelf,
                          title: Text(l10n.forMyselfOption),
                          secondary: const Icon(
                            Icons.person_outline,
                            color: AppColors.info,
                          ),
                          onChanged: (v) => setState(() => _forSelf = v),
                        ),
                      ],
                    ),
                  ),
                  if (!_forSelf) ...[
                    const SizedBox(height: AppSpacing.sm),
                    TextField(
                      controller: _patientNameController,
                      decoration: const InputDecoration(
                        labelText: 'Patient Name (optional)',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      children: [
                        const Text('Number of patients:'),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline),
                          onPressed: _patientCount > 1
                              ? () => setState(() => _patientCount--)
                              : null,
                        ),
                        Text(
                          '$_patientCount',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline),
                          onPressed: _patientCount < 20
                              ? () => setState(() => _patientCount++)
                              : null,
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: _descriptionController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Situation notes / landmark (optional)',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppButton(
                    label: l10n.sendSosNow,
                    icon: Icons.sos_rounded,
                    isLoading: _sending,
                    onPressed: _startCountdown,
                  ),
                ],
              ),
      ),
    );
  }
}

class SosActiveScreen extends ConsumerStatefulWidget {
  const SosActiveScreen({required this.sosId, super.key});

  final String sosId;

  @override
  ConsumerState<SosActiveScreen> createState() => _SosActiveScreenState();
}

class _SosActiveScreenState extends ConsumerState<SosActiveScreen> {
  EmergencyRequestModel? _sos;
  EmergencyTypeModel? _firstAid;
  bool _loading = true;
  Timer? _elapsedTimer;
  Duration _elapsed = Duration.zero;

  @override
  void initState() {
    super.initState();
    _load();
    _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      final created = _sos?.createdAt;
      if (created != null && mounted) {
        setState(() {
          final diff = DateTime.now().difference(created);
          _elapsed = diff.isNegative ? Duration.zero : diff;
        });
      }
    });
  }

  @override
  void dispose() {
    _elapsedTimer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final repo = ref.read(emergencyRepositoryProvider);
      final s = await repo.fetchSosDetail(widget.sosId);
      EmergencyTypeModel? matchedAid = _firstAid;
      if (matchedAid == null && s.emergencyTypeCode.isNotEmpty) {
        final types = await repo.fetchEmergencyTypes();
        matchedAid = types
            .where((t) => t.code.toUpperCase() == s.emergencyTypeCode.toUpperCase())
            .firstOrNull;
      }
      if (mounted) {
        setState(() {
          _sos = s;
          _firstAid = matchedAid;
          if (s.createdAt != null) {
            final diff = DateTime.now().difference(s.createdAt!);
            _elapsed = diff.isNegative ? Duration.zero : diff;
          }
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _cancelWithReason(String sosId) async {
    final reasonCtrl = TextEditingController();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.l10n.cancelSosLabel),
        content: TextField(
          controller: reasonCtrl,
          decoration: const InputDecoration(
            labelText: 'Reason (e.g. Accidental trigger, help arrived)',
          ),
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
    if (confirm == true) {
      await ref
          .read(emergencyRepositoryProvider)
          .cancelSos(sosId, reason: reasonCtrl.text.trim());
      final fbUid = ref.read(firebaseAuthServiceProvider).currentUid;
      final currentSos = _sos;
      if (fbUid != null && currentSos != null) {
        final loc = ref.read(currentLocationProvider).valueOrNull ??
            UserLocation.keralaDefault;
        unawaited(
          ref.read(firestoreServiceProvider).upsertLiveSos(
                sosId: sosId,
                uid: fbUid,
                emergencyTypeCode: currentSos.emergencyTypeCode,
                lat: loc.lat,
                lng: loc.lng,
                address: currentSos.address,
                status: 'cancelled',
              ),
        );
      }
      await _load();
    }
    reasonCtrl.dispose();
  }

  String _formatElapsed(Duration d) {
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    ref.listen(wsChannelProvider(Endpoints.wsEmergency(widget.sosId)),
        (_, next) {
      if (next.hasValue) {
        _load();
      }
    });

    final sos = _sos;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.activeSosBannerTitle)),
      body: _loading
          ? const StateView.loading()
          : sos == null
              ? StateView.error(
                  message: l10n.couldNotSendSos,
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
                      const HelplineStrip(),
                      const SizedBox(height: AppSpacing.md),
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
                                      sos.emergencyTypeName,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                  ),
                                  StatusBadge(
                                    label: sos.status.toUpperCase(),
                                    color: sos.isActive
                                        ? AppColors.primary
                                        : AppColors.success,
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.timer_outlined,
                                    size: 16,
                                    color: AppColors.textSecondary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Elapsed: ${_formatElapsed(_elapsed)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                              if (sos.address.isNotEmpty) ...[
                                const SizedBox(height: AppSpacing.xs),
                                Text(sos.address),
                              ],
                              if (sos.description != null &&
                                  sos.description!.isNotEmpty) ...[
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  sos.description!,
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      if (sos.ambulanceTripId != null &&
                          sos.ambulanceTripId!.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.sm),
                        AppButton(
                          label: 'Track Dispatched Ambulance',
                          icon: Icons.airport_shuttle,
                          variant: AppButtonVariant.secondary,
                          onPressed: () => context.push(
                            AppRoutes.ambulanceTripPath(sos.ambulanceTripId!),
                          ),
                        ),
                      ],
                      if (_firstAid != null &&
                          _firstAid!.localizedDos(lang).isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.md),
                        _FirstAidChecklistCard(
                          title: l10n.doImmediateSteps,
                          items: _firstAid!.localizedDos(lang),
                          accentColor: AppColors.success,
                          icon: Icons.check_circle_rounded,
                          numbered: true,
                        ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      SectionHeader(
                        title:
                            'Alerted Hospitals (${sos.hospitalAlerts.length})',
                      ),
                      if (sos.hospitalAlerts.isEmpty)
                        const Card(
                          child: Padding(
                            padding: EdgeInsets.all(AppSpacing.cardPadding),
                            child: Text(
                              'Alerting nearest suitable hospitals...',
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          ),
                        )
                      else
                        ...sos.hospitalAlerts.map(
                          (a) => Card(
                            child: ListTile(
                              title: Text(
                                a.hospitalName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Alert: ${a.status.toUpperCase()}'
                                    '${a.distanceKm != null ? ' • ${a.distanceKm!.toStringAsFixed(1)} km' : ''}',
                                  ),
                                  if (a.responseNote != null &&
                                      a.responseNote!.isNotEmpty)
                                    Text(a.responseNote!),
                                ],
                              ),
                              trailing: a.hospitalPhone != null &&
                                      a.hospitalPhone!.isNotEmpty
                                  ? CallButton(
                                      phoneNumber: a.hospitalPhone!,
                                      compact: true,
                                      label: l10n.actionCall,
                                    )
                                  : null,
                            ),
                          ),
                        ),
                      if (sos.isActive) ...[
                        const SizedBox(height: AppSpacing.lg),
                        AppButton(
                          label: l10n.iAmSafeNow,
                          variant: AppButtonVariant.secondary,
                          icon: Icons.check_circle_outline,
                          onPressed: () async {
                            await ref
                                .read(emergencyRepositoryProvider)
                                .resolveSos(sos.id);
                            final fbUid =
                                ref.read(firebaseAuthServiceProvider).currentUid;
                            if (fbUid != null) {
                              final loc =
                                  ref.read(currentLocationProvider).valueOrNull ??
                                      UserLocation.keralaDefault;
                              unawaited(
                                ref.read(firestoreServiceProvider).upsertLiveSos(
                                      sosId: sos.id,
                                      uid: fbUid,
                                      emergencyTypeCode: sos.emergencyTypeCode,
                                      lat: loc.lat,
                                      lng: loc.lng,
                                      address: sos.address,
                                      status: 'resolved',
                                    ),
                              );
                            }
                            await _load();
                          },
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        AppButton(
                          label: l10n.cancelSosLabel,
                          variant: AppButtonVariant.outlined,
                          onPressed: () => _cancelWithReason(sos.id),
                        ),
                      ],
                    ],
                  ),
                ),
    );
  }
}
