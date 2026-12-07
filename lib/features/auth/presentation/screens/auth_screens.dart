import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:medkerala/bootstrap.dart';
import 'package:medkerala/core/errors/app_exception.dart';
import 'package:medkerala/core/l10n/app_localizations.dart';
import 'package:medkerala/core/router/routes.dart';
import 'package:medkerala/core/router/session_provider.dart';
import 'package:medkerala/core/theme/app_colors.dart';
import 'package:medkerala/core/theme/app_spacing.dart';
import 'package:medkerala/core/widgets/widgets.dart';
import 'package:medkerala/features/auth/data/auth_repository.dart';
import 'package:medkerala/features/auth/data/user_model.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({this.nextRoute, super.key});

  final String? nextRoute;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _usePasswordMode = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _submitPasswordLogin() async {
    final identifier = _identifierController.text.trim();
    final password = _passwordController.text;
    if (identifier.isEmpty || password.isEmpty) {
      setState(() => _error = context.l10n.errValidation);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final deviceId = ref.read(sessionProvider).deviceId;
      final session = await ref.read(authRepositoryProvider).loginWithPassword(
            identifier: identifier,
            password: password,
            deviceId: deviceId,
          );
      ref.read(sessionProvider.notifier).setAuthenticatedUser(session.user);
      if (!mounted) return;
      final target = widget.nextRoute;
      if (target != null && target.isNotEmpty) {
        context.go(target);
        return;
      }
      context.go(
        session.user.isDriver
            ? AppRoutes.driverHome
            : session.user.needsProfileSetup
                ? AppRoutes.profileSetup
                : AppRoutes.home,
      );
    } on AppException catch (err) {
      setState(() => _error = context.l10n.messageForErrorCode(err.code));
    } catch (_) {
      setState(() => _error = context.l10n.errUnknown);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submitOtpRequest() async {
    final raw = _phoneController.text.replaceAll(RegExp(r'[^0-9+]'), '');
    final phone = raw.startsWith('+91') ? raw : '+91$raw';
    if (phone.length < 13) {
      setState(() => _error = context.l10n.errValidation);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).requestDevOtp(phone);
      if (!mounted) return;
      context.push(AppRoutes.otp, extra: phone);
    } on AppException catch (err) {
      setState(() => _error = context.l10n.messageForErrorCode(err.code));
    } catch (_) {
      setState(() => _error = context.l10n.errUnknown);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final config = ref.watch(appConfigProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.appName)),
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
            const SizedBox(height: AppSpacing.md),
            Text(
              l10n.signInWithMobile,
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.appTagline,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (config.isDev) ...[
              SegmentedButton<bool>(
                segments: [
                  ButtonSegment<bool>(
                    value: true,
                    label: Text(l10n.actionContinue),
                  ),
                  ButtonSegment<bool>(
                    value: false,
                    label: Text(l10n.useTestOtp),
                  ),
                ],
                selected: <bool>{_usePasswordMode},
                onSelectionChanged: (s) =>
                    setState(() => _usePasswordMode = s.first),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (_error != null) ...[
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _error!,
                  style: const TextStyle(color: AppColors.onPrimaryContainer),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (_usePasswordMode) ...[
              TextField(
                controller: _identifierController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: l10n.enterPhoneHint,
                  prefixIcon: const Icon(Icons.person_outline),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password',
                  prefixIcon: Icon(Icons.lock_outline),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppButton(
                label: l10n.actionContinue,
                isLoading: _loading,
                onPressed: _submitPasswordLogin,
              ),
            ] else ...[
              TextField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: l10n.enterPhoneHint,
                  prefixText: '+91 ',
                  prefixIcon: const Icon(Icons.phone_android),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppButton(
                label: l10n.actionContinue,
                isLoading: _loading,
                onPressed: _submitOtpRequest,
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 4,
              children: [
                TextButton(
                  onPressed: () {
                    final next = widget.nextRoute;
                    final route = (next != null && next.isNotEmpty)
                        ? '${AppRoutes.register}?next=${Uri.encodeComponent(next)}'
                        : AppRoutes.register;
                    context.push(route);
                  },
                  child: const Text('Create Account'),
                ),
                const Text('•'),
                TextButton(
                  onPressed: () => context.push(AppRoutes.hospitalRegister),
                  child: const Text('Register Hospital'),
                ),
              ],
            ),
            TextButton(
              onPressed: () => context.go(AppRoutes.home),
              child: const Text('Continue as Guest'),
            ),
            const SizedBox(height: AppSpacing.md),
            const HelplineStrip(),
          ],
        ),
      ),
    );
  }
}

class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({required this.phone, super.key});

  final String phone;

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  final _otpController = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final otp = _otpController.text.trim();
    if (otp.length < 4) {
      setState(() => _error = context.l10n.errValidation);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final session = await ref.read(authRepositoryProvider).verifyDevOtp(
            phone: widget.phone,
            otp: otp,
          );
      ref.read(sessionProvider.notifier).setAuthenticatedUser(session.user);
      if (!mounted) return;
      context.go(
        session.user.isDriver
            ? AppRoutes.driverHome
            : session.user.needsProfileSetup
                ? AppRoutes.profileSetup
                : AppRoutes.home,
      );
    } on AppException catch (err) {
      setState(() => _error = context.l10n.messageForErrorCode(err.code));
    } catch (_) {
      setState(() => _error = context.l10n.errUnknown);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.enterOtpTitle)),
      body: SafeArea(
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          children: [
            Text(widget.phone, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.md),
            if (_error != null) ...[
              Text(_error!, style: const TextStyle(color: AppColors.error)),
              const SizedBox(height: AppSpacing.sm),
            ],
            TextField(
              controller: _otpController,
              keyboardType: TextInputType.number,
              maxLength: 6,
              decoration: InputDecoration(labelText: l10n.enterOtpTitle),
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: l10n.verifyOtp,
              isLoading: _loading,
              onPressed: _verify,
            ),
            TextButton(
              onPressed: () => context.pop(),
              child: Text(l10n.changeNumber),
            ),
          ],
        ),
      ),
    );
  }
}

class ProfileSetupScreen extends ConsumerStatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  ConsumerState<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends ConsumerState<ProfileSetupScreen> {
  final _nameController = TextEditingController();
  String? _selectedDistrict;
  List<DistrictModel> _districts = const [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadDistricts();
  }

  Future<void> _loadDistricts() async {
    try {
      final list = await ref.read(authRepositoryProvider).fetchDistricts();
      if (mounted) {
        setState(() {
          _districts = list;
          if (list.isNotEmpty) _selectedDistrict ??= list.first.code;
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_nameController.text.trim().isEmpty) return;
    setState(() => _loading = true);
    try {
      final updated = await ref.read(authRepositoryProvider).updateMe({
        'full_name': _nameController.text.trim(),
        if (_selectedDistrict != null) 'district_code': _selectedDistrict,
      });
      ref.read(sessionProvider.notifier).setAuthenticatedUser(updated);
      if (mounted) context.go(AppRoutes.home);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.profileSetupTitle)),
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
            TextField(
              controller: _nameController,
              decoration: InputDecoration(labelText: l10n.fullNameLabel),
            ),
            const SizedBox(height: AppSpacing.md),
            if (_districts.isNotEmpty)
              DropdownButtonFormField<String>(
                initialValue: _selectedDistrict,
                decoration: InputDecoration(labelText: l10n.districtLabel),
                items: _districts
                    .map(
                      (d) => DropdownMenuItem<String>(
                        value: d.code,
                        child: Text(d.localizedName(lang)),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _selectedDistrict = v),
              ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: l10n.actionSave,
              isLoading: _loading,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}

class UserRegistrationScreen extends ConsumerStatefulWidget {
  const UserRegistrationScreen({this.nextRoute, super.key});

  final String? nextRoute;

  @override
  ConsumerState<UserRegistrationScreen> createState() =>
      _UserRegistrationScreenState();
}

class _UserRegistrationScreenState
    extends ConsumerState<UserRegistrationScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  String? _districtCode;
  List<DistrictModel> _districts = const [];
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadDistricts();
  }

  Future<void> _loadDistricts() async {
    try {
      final list = await ref.read(authRepositoryProvider).fetchDistricts();
      if (mounted) {
        setState(() {
          _districts = list;
          if (list.isNotEmpty) _districtCode ??= list.first.code;
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    final raw = _phoneController.text.replaceAll(RegExp(r'[^0-9+]'), '');
    final phone = raw.startsWith('+91') ? raw : '+91$raw';
    if (_nameController.text.trim().isEmpty ||
        phone.length < 13 ||
        _passwordController.text.length < 8) {
      setState(() => _error = context.l10n.errValidation);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final deviceId = ref.read(sessionProvider).deviceId;
      final session = await ref.read(authRepositoryProvider).registerUser(
            fullName: _nameController.text.trim(),
            phone: phone,
            email: _emailController.text.trim(),
            password: _passwordController.text,
            districtCode: _districtCode,
            deviceId: deviceId,
          );
      ref.read(sessionProvider.notifier).setAuthenticatedUser(session.user);
      if (mounted) {
        final target = widget.nextRoute;
        context.go(target != null && target.isNotEmpty ? target : AppRoutes.home);
      }
    } on AppException catch (err) {
      setState(() => _error = context.l10n.messageForErrorCode(err.code));
    } catch (_) {
      setState(() => _error = context.l10n.errUnknown);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    return Scaffold(
      appBar: AppBar(title: const Text('User Registration')),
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
              Text(_error!, style: const TextStyle(color: AppColors.error)),
              const SizedBox(height: AppSpacing.sm),
            ],
            TextField(
              controller: _nameController,
              decoration: InputDecoration(labelText: l10n.fullNameLabel),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: l10n.enterPhoneHint,
                prefixText: '+91 ',
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email (optional)'),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Password (min 8 characters)',
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (_districts.isNotEmpty)
              DropdownButtonFormField<String>(
                initialValue: _districtCode,
                decoration: InputDecoration(labelText: l10n.districtLabel),
                items: _districts
                    .map(
                      (d) => DropdownMenuItem<String>(
                        value: d.code,
                        child: Text(d.localizedName(lang)),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _districtCode = v),
              ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: 'Create Account',
              isLoading: _loading,
              onPressed: _register,
            ),
          ],
        ),
      ),
    );
  }
}
