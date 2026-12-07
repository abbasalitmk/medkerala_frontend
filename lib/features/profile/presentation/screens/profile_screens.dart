import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:medkerala/core/l10n/app_localizations.dart';
import 'package:medkerala/core/l10n/locale_provider.dart';
import 'package:medkerala/core/router/routes.dart';
import 'package:medkerala/core/router/session_provider.dart';
import 'package:medkerala/core/theme/app_colors.dart';
import 'package:medkerala/core/theme/app_spacing.dart';
import 'package:medkerala/core/widgets/widgets.dart';
import 'package:medkerala/features/auth/data/auth_repository.dart';
import 'package:medkerala/features/auth/data/user_model.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final session = ref.watch(sessionProvider);
    final user = session.user;
    final isGuest = session.isGuest;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navProfile)),
      body: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenPadding,
          AppSpacing.screenPadding,
          AppSpacing.screenPadding,
          AppSpacing.xl,
        ),
        children: [
          Card(
            child: ListTile(
              leading: ClipOval(
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: (user?.avatarUrl != null &&
                          user!.avatarUrl!.trim().isNotEmpty)
                      ? Image.network(
                          user.avatarUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => SvgPicture.asset(
                            'assets/images/medkerala_logo.svg',
                            fit: BoxFit.cover,
                          ),
                        )
                      : SvgPicture.asset(
                          'assets/images/medkerala_logo.svg',
                          fit: BoxFit.cover,
                        ),
                ),
              ),
              title: Text(
                isGuest
                    ? 'Guest User'
                    : (user?.fullName.isNotEmpty == true
                        ? user!.fullName
                        : 'User'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                isGuest
                    ? 'Browsing freely — sign in only to register as a blood donor'
                    : (user?.phone ?? user?.email ?? ''),
              ),
              trailing: StatusBadge(
                label: isGuest ? 'GUEST' : (user?.role ?? 'citizen').toUpperCase(),
                color: AppColors.secondary,
              ),
            ),
          ),
          if (isGuest) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Sign In',
                    onPressed: () => context.push(AppRoutes.login),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: AppButton(
                    label: 'Create Account',
                    variant: AppButtonVariant.outlined,
                    onPressed: () => context.push(AppRoutes.register),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.contacts_outlined),
                  title: const Text('Emergency Contacts'),
                  subtitle: const Text('Up to 5 trusted contacts alerted on SOS'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.emergencyContacts),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.bloodtype_outlined),
                  title: Text(l10n.registerAsDonorPrompt),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.donorRegister),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.settings_outlined),
                  title: const Text('Settings & Language'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.settings),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const HelplineStrip(),
          if (!isGuest) ...[
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: 'Sign Out',
              variant: AppButtonVariant.outlined,
              icon: Icons.logout,
              onPressed: () async {
                await ref.read(sessionProvider.notifier).logout();
                if (context.mounted) context.go(AppRoutes.home);
              },
            ),
          ],
        ],
      ),
    );
  }
}

class EmergencyContactsScreen extends ConsumerStatefulWidget {
  const EmergencyContactsScreen({super.key});

  @override
  ConsumerState<EmergencyContactsScreen> createState() =>
      _EmergencyContactsScreenState();
}

class _EmergencyContactsScreenState
    extends ConsumerState<EmergencyContactsScreen> {
  List<EmergencyContactModel> _contacts = const [];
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
          await ref.read(authRepositoryProvider).fetchEmergencyContacts();
      if (mounted) setState(() => _contacts = list);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _showAddDialog() async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final relCtrl = TextEditingController(text: 'Family');
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Emergency Contact'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Name'),
              ),
              const SizedBox(height: AppSpacing.xs),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone (+91...)',
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              TextField(
                controller: relCtrl,
                decoration: const InputDecoration(labelText: 'Relationship'),
              ),
            ],
          ),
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
    if (saved == true &&
        nameCtrl.text.trim().isNotEmpty &&
        phoneCtrl.text.trim().isNotEmpty) {
      await ref.read(authRepositoryProvider).addEmergencyContact(
            name: nameCtrl.text.trim(),
            phone: phoneCtrl.text.trim(),
            relationship: relCtrl.text.trim(),
          );
      await _load();
    }
    nameCtrl.dispose();
    phoneCtrl.dispose();
    relCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Emergency Contacts')),
      floatingActionButton: _contacts.length < 5
          ? FloatingActionButton(
              onPressed: _showAddDialog,
              child: const Icon(Icons.add),
            )
          : null,
      body: _loading
          ? const StateView.loading()
          : _contacts.isEmpty
              ? StateView.empty(onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenPadding,
                      AppSpacing.screenPadding,
                      AppSpacing.screenPadding,
                      88,
                    ),
                    itemCount: _contacts.length,
                    itemBuilder: (context, index) {
                      final c = _contacts[index];
                      return Card(
                        child: ListTile(
                          title: Text(c.name),
                          subtitle: Text('${c.phone} • ${c.relationship}'),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () async {
                              await ref
                                  .read(authRepositoryProvider)
                                  .deleteEmergencyContact(c.id);
                              await _load();
                            },
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _bloodAlerts = true;
  bool _sosAlerts = true;
  bool _ambulanceAlerts = true;
  bool _broadcasts = true;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    try {
      final prefs = await ref
          .read(authRepositoryProvider)
          .fetchNotificationPreferences();
      if (mounted) {
        setState(() {
          _bloodAlerts = prefs['blood_alerts'] != false;
          _sosAlerts = prefs['sos_alerts'] != false;
          _ambulanceAlerts = prefs['ambulance_alerts'] != false;
          _broadcasts = prefs['broadcasts'] != false;
        });
      }
    } catch (_) {}
  }

  Future<void> _updatePref(String key, bool value) async {
    try {
      await ref
          .read(authRepositoryProvider)
          .updateNotificationPreferences(<String, dynamic>{key: value});
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = ref.watch(localeProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenPadding,
            AppSpacing.screenPadding,
            AppSpacing.screenPadding,
            AppSpacing.xl,
          ),
          children: [
          SectionHeader(title: l10n.chooseLanguage),
          const SizedBox(height: AppSpacing.xs),
          SegmentedButton<String>(
            segments: [
              ButtonSegment<String>(
                value: 'en',
                label: Text(l10n.languageEnglish),
              ),
              ButtonSegment<String>(
                value: 'ml',
                label: Text(l10n.languageMalayalam),
              ),
            ],
            selected: <String>{locale.languageCode},
            onSelectionChanged: (set) {
              ref.read(localeProvider.notifier).setLocale(Locale(set.first));
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          const SectionHeader(title: 'Notification Preferences'),
          SwitchListTile(
            value: _bloodAlerts,
            title: const Text('Blood request alerts'),
            onChanged: (v) {
              setState(() => _bloodAlerts = v);
              _updatePref('blood_alerts', v);
            },
          ),
          SwitchListTile(
            value: _ambulanceAlerts,
            title: const Text('Ambulance trip updates'),
            onChanged: (v) {
              setState(() => _ambulanceAlerts = v);
              _updatePref('ambulance_alerts', v);
            },
          ),
          SwitchListTile(
            value: _sosAlerts,
            title: const Text('Emergency SOS alerts'),
            onChanged: (v) {
              setState(() => _sosAlerts = v);
              _updatePref('sos_alerts', v);
            },
          ),
          SwitchListTile(
            value: _broadcasts,
            title: const Text('Public health broadcasts'),
            onChanged: (v) {
              setState(() => _broadcasts = v);
              _updatePref('broadcasts', v);
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            l10n.emergencyDisclaimer,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),
          AppButton(
            label: 'Delete Account',
            variant: AppButtonVariant.danger,
            onPressed: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Delete Account?'),
                  content: const Text(
                    'Your account will be scheduled for anonymisation.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      child: Text(l10n.actionCancel),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.of(ctx).pop(true),
                      child: Text(l10n.actionConfirm),
                    ),
                  ],
                ),
              );
              if (confirmed == true) {
                await ref.read(authRepositoryProvider).deleteAccount();
                await ref.read(sessionProvider.notifier).logout();
                if (context.mounted) context.go(AppRoutes.login);
              }
            },
          ),
        ],
      ),
      ),
    );
  }
}
