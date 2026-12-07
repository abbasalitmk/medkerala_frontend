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
import 'package:medkerala/features/emergency/data/emergency_repository.dart';
import 'package:medkerala/features/hospitals/data/hospital_repository.dart';

class EmergencyGuideScreen extends ConsumerStatefulWidget {
  const EmergencyGuideScreen({super.key});

  @override
  ConsumerState<EmergencyGuideScreen> createState() =>
      _EmergencyGuideScreenState();
}

class _EmergencyGuideScreenState extends ConsumerState<EmergencyGuideScreen> {
  List<EmergencyTypeModel> _types = const [];
  List<HelplineModel> _helplines = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final repo = ref.read(emergencyRepositoryProvider);
      final types = await repo.fetchEmergencyTypes();
      final helplines = await repo.fetchHelplines();
      if (mounted) {
        setState(() {
          _types = types;
          _helplines = helplines;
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
    return Scaffold(
      appBar: AppBar(title: Text(l10n.moduleEmergencyTitle)),
      body: _loading
          ? const StateView.loading()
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
                  const AppBannerArtwork(
                    assetPath: 'assets/images/hero_emergency.svg',
                    height: 108,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const HelplineStrip(),
                const SizedBox(height: AppSpacing.md),
                const SectionHeader(title: 'First-Aid Guides (Offline Ready)'),
                const SizedBox(height: AppSpacing.xs),
                ..._types.map(
                  (t) => Card(
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: AppColors.primaryContainer,
                        child: Icon(
                          Icons.medical_services,
                          color: AppColors.primary,
                        ),
                      ),
                      title: Text(t.localizedName(lang)),
                      subtitle: Text(
                        t.localizedDescription(lang),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () =>
                          context.push(AppRoutes.firstAidDetailPath(t.code)),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                const SectionHeader(title: 'Kerala Emergency Helplines'),
                const SizedBox(height: AppSpacing.xs),
                ..._helplines.map(
                  (hl) => Card(
                    child: ListTile(
                      title: Text(hl.localizedName(lang)),
                      subtitle: Text(hl.number),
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
  bool _sendingSos = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final repo = ref.read(emergencyRepositoryProvider);
      final types = await repo.fetchEmergencyTypes();
      final match = types.where((t) => t.code == widget.code).firstOrNull ??
          (types.isNotEmpty ? types.first : null);
      List<HospitalModel> hospitals = const [];
      try {
        final loc = ref.read(currentLocationProvider).valueOrNull ??
            UserLocation.keralaDefault;
        hospitals = await repo.fetchSuitableHospitals(
          emergencyCode: widget.code,
          lat: loc.lat,
          lng: loc.lng,
        );
      } catch (_) {}
      if (mounted) {
        setState(() {
          _type = match;
          _hospitals = hospitals;
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _sendSos() async {
    setState(() => _sendingSos = true);
    try {
      final loc =
          ref.read(currentLocationProvider).valueOrNull ?? UserLocation.keralaDefault;
      final sos = await ref.read(emergencyRepositoryProvider).triggerSos(
            emergencyTypeCode: widget.code,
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
    final lang = Localizations.localeOf(context).languageCode;
    final t = _type;
    return Scaffold(
      appBar: AppBar(title: Text(t?.localizedName(lang) ?? widget.code)),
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
                      SosButton(isLoading: _sendingSos, onTrigger: _sendSos),
                      const SizedBox(height: AppSpacing.md),
                      const SectionHeader(title: 'DO — Immediate Steps'),
                      ...t.localizedDos(lang).map(
                            (item) => ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(
                                Icons.check_circle,
                                color: AppColors.success,
                              ),
                              title: Text(item),
                            ),
                          ),
                      const SizedBox(height: AppSpacing.md),
                      const SectionHeader(title: "DON'T — Avoid"),
                      ...t.localizedDonts(lang).map(
                            (item) => ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(
                                Icons.cancel,
                                color: AppColors.error,
                              ),
                              title: Text(item),
                            ),
                          ),
                      if (_hospitals.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.md),
                        const SectionHeader(title: 'Suitable Nearby Hospitals'),
                        ..._hospitals.take(5).map(
                              (h) => Card(
                                child: ListTile(
                                  title: Text(h.localizedName(lang)),
                                  subtitle: Text(h.address),
                                  trailing: const Icon(Icons.chevron_right),
                                  onTap: () => context
                                      .push(AppRoutes.hospitalDetailPath(h.id)),
                                ),
                              ),
                            ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      const HelplineStrip(),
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
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final s = await ref
          .read(emergencyRepositoryProvider)
          .fetchSosDetail(widget.sosId);
      if (mounted) setState(() => _sos = s);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    ref.listen(wsChannelProvider(Endpoints.wsEmergency(widget.sosId)),
        (_, next) {
      if (next.hasValue) {
        _load();
      }
    });

    final sos = _sos;
    return Scaffold(
      appBar: AppBar(title: const Text('Active Emergency SOS')),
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
                            Text(
                              sos.emergencyTypeName,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 4),
                            StatusBadge(
                              label: sos.status.toUpperCase(),
                              color: sos.isActive
                                  ? AppColors.primary
                                  : AppColors.success,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(sos.address),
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
                    const SizedBox(height: AppSpacing.md),
                    SectionHeader(
                      title: 'Alerted Hospitals (${sos.hospitalAlerts.length})',
                    ),
                    ...sos.hospitalAlerts.map(
                      (a) => Card(
                        child: ListTile(
                          title: Text(a.hospitalName),
                          subtitle: Text('Alert: ${a.status.toUpperCase()}'),
                          trailing: a.hospitalPhone != null &&
                                  a.hospitalPhone!.isNotEmpty
                              ? CallButton(
                                  phoneNumber: a.hospitalPhone!,
                                  compact: true,
                                  label: 'Call',
                                )
                              : null,
                        ),
                      ),
                    ),
                    if (sos.isActive) ...[
                      const SizedBox(height: AppSpacing.lg),
                      AppButton(
                        label: l10n.iAmSafeNow,
                        variant: AppButtonVariant.outlined,
                        onPressed: () async {
                          await ref
                              .read(emergencyRepositoryProvider)
                              .resolveSos(sos.id);
                          await _load();
                        },
                      ),
                    ],
                  ],
                ),
              ),
    );
  }
}
