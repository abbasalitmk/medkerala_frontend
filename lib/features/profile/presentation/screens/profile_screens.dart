import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:medkerala/core/errors/app_exception.dart';
import 'package:medkerala/core/l10n/app_localizations.dart';
import 'package:medkerala/core/l10n/locale_provider.dart';
import 'package:medkerala/core/router/routes.dart';
import 'package:medkerala/core/router/session_provider.dart';
import 'package:medkerala/core/theme/app_colors.dart';
import 'package:medkerala/core/theme/app_radius.dart';
import 'package:medkerala/core/theme/app_spacing.dart';
import 'package:medkerala/core/widgets/widgets.dart';
import 'package:medkerala/features/auth/data/auth_repository.dart';
import 'package:medkerala/features/auth/data/user_model.dart';
import 'package:url_launcher/url_launcher.dart';

const List<(String, String)> kContactRelations = [
  ('parent', 'Parent'),
  ('spouse', 'Spouse'),
  ('sibling', 'Sibling'),
  ('child', 'Child'),
  ('friend', 'Friend'),
  ('relative', 'Relative'),
  ('other', 'Other'),
];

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
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.cardPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ClipOval(
                        child: SizedBox(
                          width: 52,
                          height: 52,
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
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isGuest
                                  ? 'Guest User'
                                  : (user?.fullName.isNotEmpty == true
                                      ? user!.fullName
                                      : 'User'),
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              isGuest
                                  ? 'Browsing freely — sign in to save your profile or donate blood'
                                  : (user?.phone ?? user?.email ?? ''),
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      StatusBadge(
                        label: isGuest
                            ? 'GUEST'
                            : (user?.role ?? 'citizen').toUpperCase(),
                        color: AppColors.secondary,
                      ),
                    ],
                  ),
                  if (!isGuest) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xxs,
                      runSpacing: 4,
                      children: [
                        if (user?.districtName != null &&
                            user!.districtName!.isNotEmpty)
                          StatusBadge(
                            label: user.districtName!,
                            color: AppColors.info,
                          ),
                        if (user?.isDonor == true)
                          StatusBadge(
                            label:
                                'Donor${user?.donorBloodGroup != null ? ' (${user!.donorBloodGroup})' : ''}',
                            color: AppColors.moduleBlood,
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => context.push(AppRoutes.editProfile),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: Text(l10n.editProfileTitle),
                      ),
                    ),
                  ],
                ],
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
                  subtitle: const Text('Manage eligibility, availability & donations'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.donorRegister),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.medical_services_outlined),
                  title: Text(l10n.moduleEmergencyTitle),
                  subtitle: Text(l10n.moduleEmergencySubtitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.emergency),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.add_business_outlined),
                  title: const Text('Register a Hospital'),
                  subtitle: const Text('Add a Kerala hospital for verification'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.hospitalRegister),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.settings_outlined),
                  title: const Text('Settings & Language'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.settings),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: Text(l10n.aboutDisclaimerTitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.about),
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

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _dobController = TextEditingController();
  String? _gender;
  String? _districtId;
  List<DistrictModel> _districts = const [];
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final user = ref.read(sessionProvider).user;
    if (user != null) {
      _nameController.text = user.fullName;
      _emailController.text = user.email ?? '';
      _dobController.text = user.dateOfBirth ?? '';
      _gender = user.gender;
      _districtId = user.districtId;
    }
    _loadDistricts();
  }

  Future<void> _loadDistricts() async {
    try {
      final list = await ref.read(authRepositoryProvider).fetchDistricts();
      if (mounted) {
        setState(() {
          _districts = list;
          if (_districtId == null && list.isNotEmpty) {
            final userCode = ref.read(sessionProvider).user?.districtCode;
            final matched =
                list.where((d) => d.code == userCode).firstOrNull;
            _districtId = matched?.id ?? list.first.id;
          }
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _dobController.dispose();
    super.dispose();
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final initial = DateTime.tryParse(_dobController.text) ??
        DateTime(now.year - 25, 1, 1);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1930),
      lastDate: DateTime(now.year - 13, now.month, now.day),
    );
    if (picked != null) {
      _dobController.text =
          '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    }
  }

  Future<void> _save() async {
    if (_nameController.text.trim().isEmpty) {
      setState(() => _error = context.l10n.errValidation);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final payload = <String, dynamic>{
        'full_name': _nameController.text.trim(),
        if (_emailController.text.trim().isNotEmpty)
          'email': _emailController.text.trim(),
        if (_dobController.text.trim().isNotEmpty)
          'date_of_birth': _dobController.text.trim(),
        if (_gender != null && _gender!.isNotEmpty) 'gender': _gender,
        if (_districtId != null && _districtId!.isNotEmpty)
          'district_id': _districtId,
      };
      final updated = await ref.read(authRepositoryProvider).updateMe(payload);
      ref.read(sessionProvider.notifier).setAuthenticatedUser(updated);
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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.editProfileTitle)),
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
            TextField(
              controller: _nameController,
              decoration: InputDecoration(labelText: l10n.fullNameLabel),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email (optional)'),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _dobController,
              readOnly: true,
              onTap: _pickDob,
              decoration: InputDecoration(
                labelText: '${l10n.dateOfBirthLabel} (YYYY-MM-DD)',
                suffixIcon: const Icon(Icons.calendar_today),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<String>(
              initialValue: _gender,
              decoration: InputDecoration(labelText: l10n.genderLabel),
              items: const [
                DropdownMenuItem(value: 'male', child: Text('Male')),
                DropdownMenuItem(value: 'female', child: Text('Female')),
                DropdownMenuItem(value: 'other', child: Text('Other')),
                DropdownMenuItem(
                  value: 'prefer_not_to_say',
                  child: Text('Prefer not to say'),
                ),
              ],
              onChanged: (v) => setState(() => _gender = v),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (_districts.isNotEmpty)
              DropdownButtonFormField<String>(
                initialValue: _districts.any((d) => d.id == _districtId)
                    ? _districtId
                    : _districts.first.id,
                decoration: InputDecoration(labelText: l10n.districtLabel),
                items: _districts
                    .map(
                      (d) => DropdownMenuItem<String>(
                        value: d.id,
                        child: Text(d.localizedName(lang)),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _districtId = v),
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

  Future<void> _showContactDialog({EmergencyContactModel? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    var relation = existing?.relation ?? 'parent';
    if (!kContactRelations.any((r) => r.$1 == relation)) {
      relation = 'other';
    }
    var isPrimary = existing?.isPrimary ?? _contacts.isEmpty;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            existing != null ? 'Edit Emergency Contact' : 'Add Emergency Contact',
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Name *'),
                ),
                const SizedBox(height: AppSpacing.xs),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone (+91...) *',
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                DropdownButtonFormField<String>(
                  initialValue: relation,
                  decoration: const InputDecoration(labelText: 'Relation'),
                  items: kContactRelations
                      .map(
                        (r) => DropdownMenuItem(value: r.$1, child: Text(r.$2)),
                      )
                      .toList(),
                  onChanged: (v) =>
                      setDialogState(() => relation = v ?? 'other'),
                ),
                const SizedBox(height: AppSpacing.xs),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: isPrimary,
                  title: const Text('Primary SOS Contact'),
                  onChanged: (v) => setDialogState(() => isPrimary = v),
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
      ),
    );
    if (saved == true &&
        nameCtrl.text.trim().isNotEmpty &&
        phoneCtrl.text.trim().isNotEmpty) {
      final raw = phoneCtrl.text.replaceAll(RegExp(r'[^0-9+]'), '');
      final phone = raw.startsWith('+91') ? raw : '+91$raw';
      try {
        if (existing != null) {
          await ref.read(authRepositoryProvider).updateEmergencyContact(
                id: existing.id,
                name: nameCtrl.text.trim(),
                phone: phone,
                relation: relation,
                isPrimary: isPrimary,
              );
        } else {
          await ref.read(authRepositoryProvider).addEmergencyContact(
                name: nameCtrl.text.trim(),
                phone: phone,
                relation: relation,
                isPrimary: isPrimary,
              );
        }
        await _load();
      } catch (err) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(err.toString())),
          );
        }
      }
    }
    nameCtrl.dispose();
    phoneCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Emergency Contacts')),
      floatingActionButton: _contacts.length < 5
          ? FloatingActionButton.extended(
              onPressed: () => _showContactDialog(),
              icon: const Icon(Icons.add),
              label: const Text('Add Contact'),
            )
          : null,
      body: _loading
          ? const StateView.loading()
          : _contacts.isEmpty
              ? StateView.empty(
                  title: 'No emergency contacts yet',
                  message:
                      'Add up to 5 trusted family members or friends who will be alerted when you trigger an SOS.',
                  onRetry: _load,
                )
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
                          leading: CircleAvatar(
                            backgroundColor: c.isPrimary
                                ? AppColors.primaryContainer
                                : AppColors.secondaryContainer,
                            child: Icon(
                              c.isPrimary ? Icons.star : Icons.person,
                              color: c.isPrimary
                                  ? AppColors.primary
                                  : AppColors.secondary,
                            ),
                          ),
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  c.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (c.isPrimary)
                                const StatusBadge(
                                  label: 'PRIMARY',
                                  color: AppColors.primary,
                                ),
                            ],
                          ),
                          subtitle: Text(
                            '${c.phone} • ${c.relation.toUpperCase()}'
                            '${c.isAppUser ? ' • Med Kerala User' : ''}',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () =>
                                    _showContactDialog(existing: c),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () async {
                                  await ref
                                      .read(authRepositoryProvider)
                                      .deleteEmergencyContact(c.id);
                                  await _load();
                                },
                              ),
                            ],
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
  bool _bloodRequests = true;
  bool _tripUpdates = true;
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
          _bloodRequests = prefs['blood_requests'] != false;
          _tripUpdates = prefs['trip_updates'] != false;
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
    final isGuest = ref.watch(sessionProvider).isGuest;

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
              value: _bloodRequests,
              title: const Text('Blood request alerts'),
              subtitle: const Text('Nearby matching blood donor requests'),
              onChanged: (v) {
                setState(() => _bloodRequests = v);
                _updatePref('blood_requests', v);
              },
            ),
            SwitchListTile(
              value: _tripUpdates,
              title: const Text('Ambulance trip updates'),
              subtitle: const Text('Live dispatch and arrival notifications'),
              onChanged: (v) {
                setState(() => _tripUpdates = v);
                _updatePref('trip_updates', v);
              },
            ),
            SwitchListTile(
              value: _broadcasts,
              title: const Text('Public health broadcasts'),
              subtitle: const Text('District disaster and health alerts'),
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
            if (!isGuest) ...[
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
          ],
        ),
      ),
    );
  }
}

class AboutDisclaimerScreen extends ConsumerStatefulWidget {
  const AboutDisclaimerScreen({super.key});

  @override
  ConsumerState<AboutDisclaimerScreen> createState() =>
      _AboutDisclaimerScreenState();
}

class _AboutDisclaimerScreenState extends ConsumerState<AboutDisclaimerScreen> {
  AppRemoteConfig _config = const AppRemoteConfig();

  @override
  void initState() {
    super.initState();
    _loadConfig();
  }

  Future<void> _loadConfig() async {
    final cfg = await ref.read(authRepositoryProvider).fetchAppConfig();
    if (mounted) setState(() => _config = cfg);
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.aboutDisclaimerTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenPadding,
          AppSpacing.screenPadding,
          AppSpacing.screenPadding,
          AppSpacing.xl,
        ),
        children: [
          Center(
            child: Column(
              children: [
                ClipRRect(
                  borderRadius: AppRadius.lgAll,
                  child: SvgPicture.asset(
                    'assets/images/medkerala_logo.svg',
                    width: 72,
                    height: 72,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.appName,
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.appTagline,
                  style: const TextStyle(color: AppColors.textSecondary),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Card(
            color: AppColors.primaryContainer.withValues(alpha: 0.35),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.cardPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.warning_amber_rounded, color: AppColors.primary),
                      SizedBox(width: AppSpacing.xs),
                      Text(
                        'Important Medical Disclaimer',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.onPrimaryContainer,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(l10n.emergencyDisclaimer),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.support_agent_outlined),
                  title: const Text('Health Support Helpline'),
                  subtitle: Text(_config.supportPhone),
                  trailing: CallButton(
                    phoneNumber: _config.supportPhone,
                    label: l10n.actionCall,
                    compact: true,
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: const Text('Privacy Policy'),
                  trailing: const Icon(Icons.open_in_new, size: 18),
                  onTap: () => _openUrl(_config.privacyPolicyUrl),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: const Text('Terms of Service'),
                  trailing: const Icon(Icons.open_in_new, size: 18),
                  onTap: () => _openUrl(_config.termsUrl),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const HelplineStrip(),
        ],
      ),
    );
  }
}
