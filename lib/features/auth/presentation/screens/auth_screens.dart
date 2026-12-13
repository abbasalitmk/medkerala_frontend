import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:medkerala/bootstrap.dart';
import 'package:medkerala/core/errors/app_exception.dart';
import 'package:medkerala/core/firebase/firebase_auth_service.dart';
import 'package:medkerala/core/l10n/app_localizations.dart';
import 'package:medkerala/core/router/routes.dart';
import 'package:medkerala/core/router/session_provider.dart';
import 'package:medkerala/core/theme/app_colors.dart';
import 'package:medkerala/core/theme/app_radius.dart';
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
  bool _obscurePassword = true;
  bool _loading = false;
  bool _googleLoading = false;
  String? _error;

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _navigateAfterAuth(UserModel user) {
    final target = widget.nextRoute;
    if (target != null && target.isNotEmpty) {
      context.go(target);
      return;
    }
    context.go(
      user.isDriver
          ? AppRoutes.driverHome
          : user.needsProfileSetup
              ? AppRoutes.profileSetup
              : AppRoutes.home,
    );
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
      final user = await ref
          .read(sessionProvider.notifier)
          .signInWithEmailOrPhone(identifier: identifier, password: password);
      if (!mounted) return;
      _navigateAfterAuth(user);
    } on FirebaseAuthException catch (err) {
      setState(() => _error = err.message ?? context.l10n.errUnknown);
    } on AppException catch (err) {
      setState(() => _error = context.l10n.messageForErrorCode(err.code));
    } catch (_) {
      setState(() => _error = context.l10n.errUnknown);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submitGoogleSignIn() async {
    setState(() {
      _googleLoading = true;
      _error = null;
    });
    try {
      final user = await ref.read(sessionProvider.notifier).signInWithGoogle();
      if (!mounted) return;
      _navigateAfterAuth(user);
    } on FirebaseAuthException catch (err) {
      setState(() => _error = err.message ?? context.l10n.errUnknown);
    } on AppException catch (err) {
      setState(() => _error = context.l10n.messageForErrorCode(err.code));
    } catch (err) {
      setState(() => _error = err.toString().replaceFirst('Bad state: ', ''));
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  Future<void> _sendPasswordReset() async {
    final email = _identifierController.text.trim();
    if (!email.contains('@')) {
      setState(() => _error = 'Enter your registered email address first.');
      return;
    }
    try {
      await ref.read(firebaseAuthServiceProvider).sendPasswordResetEmail(email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Password reset email sent to $email')),
      );
    } on FirebaseAuthException catch (err) {
      setState(() => _error = err.message ?? context.l10n.errUnknown);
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
    final isGuest = ref.watch(sessionProvider).isGuest;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Login'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: AppSpacing.md),
            child: Center(
              child: MedKeralaLogo(size: 32, borderRadius: 8),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenPadding,
            AppSpacing.sm,
            AppSpacing.screenPadding,
            AppSpacing.xl,
          ),
          children: [
            // Stitch Immediate Crisis Guest SOS Banner
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: AppColors.primaryContainer.withValues(alpha: 0.75),
                borderRadius: AppRadius.mdAll,
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: AppRadius.smAll,
                    ),
                    child: const Icon(
                      Icons.emergency_rounded,
                      color: AppColors.onPrimary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'IMMEDIATE CRISIS?',
                          style: Theme.of(context)
                              .textTheme
                              .labelSmall
                              ?.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.6,
                              ),
                        ),
                        Text(
                          'Emergency SOS & 108 Help',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                color: AppColors.onPrimaryContainer,
                                fontWeight: FontWeight.w700,
                              ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onPrimary,
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    onPressed: () => context.push(AppRoutes.sosTriggerPath()),
                    child: const Text('Guest SOS'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // Brand emblem & welcome header
            Center(
              child: Column(
                children: [
                  const MedKeralaLogo(
                    size: 76,
                    borderRadius: 18,
                    showVerifiedBadge: true,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceTint,
                      borderRadius: AppRadius.pillAll,
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.circle,
                          size: 7,
                          color: AppColors.secondary,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Kerala Emergency Healthcare Grid',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.brandNavy,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Welcome to ${l10n.appName}',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.brandNavy,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isGuest
                        ? 'Sign in or register to upgrade your guest profile & sync realtime alerts'
                        : l10n.appTagline,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Stitch Login Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.cardPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (config.isDev) ...[
                      SegmentedButton<bool>(
                        segments: [
                          ButtonSegment<bool>(
                            value: true,
                            icon: const Icon(Icons.lock_outline, size: 16),
                            label: const Text('Email / Password'),
                          ),
                          ButtonSegment<bool>(
                            value: false,
                            icon: const Icon(Icons.sms_outlined, size: 16),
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
                          borderRadius: AppRadius.smAll,
                        ),
                        child: Text(
                          _error!,
                          style: const TextStyle(
                            color: AppColors.onPrimaryContainer,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    if (_usePasswordMode) ...[
                      TextField(
                        controller: _identifierController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email or Mobile Number',
                          prefixIcon: Icon(Icons.alternate_email_rounded),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      TextField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                          ),
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _sendPasswordReset,
                          child: const Text('Forgot password?'),
                        ),
                      ),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.brandNavy,
                          foregroundColor: AppColors.onPrimary,
                        ),
                        onPressed:
                            (_loading || _googleLoading) ? null : _submitPasswordLogin,
                        child: _loading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.onPrimary,
                                ),
                              )
                            : Text(l10n.actionContinue),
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
                    const Row(
                      children: [
                        Expanded(child: Divider()),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            'OR',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        Expanded(child: Divider()),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: AppColors.surface,
                        foregroundColor: AppColors.textPrimary,
                        side: const BorderSide(color: AppColors.outline),
                      ),
                      onPressed:
                          (_loading || _googleLoading) ? null : _submitGoogleSignIn,
                      icon: _googleLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(
                              Icons.g_mobiledata_rounded,
                              size: 28,
                              color: AppColors.brandNavy,
                            ),
                      label: const Text('Continue with Google'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Stitch Role Enrollment Cards
            _EnrollmentTile(
              icon: Icons.person_add_alt_1_rounded,
              title: 'Citizen & Blood Donor',
              subtitle: 'Upgrade guest profile, save contacts & donate blood',
              actionLabel: 'Register',
              onTap: () {
                final next = widget.nextRoute;
                final route = (next != null && next.isNotEmpty)
                    ? '${AppRoutes.register}?next=${Uri.encodeComponent(next)}'
                    : AppRoutes.register;
                context.push(route);
              },
            ),
            const SizedBox(height: AppSpacing.xs),
            _EnrollmentTile(
              icon: Icons.local_hospital_rounded,
              title: 'Hospital / Clinic Partner',
              subtitle: 'Connect ICU beds, antivenom & blood bank inventory',
              actionLabel: 'Enroll',
              onTap: () => context.push(AppRoutes.hospitalRegister),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              onPressed: () => context.go(AppRoutes.home),
              child: const Text('Continue as Guest'),
            ),
            const SizedBox(height: AppSpacing.xs),
            const Wrap(
              alignment: WrapAlignment.center,
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                StatusBadge(
                  label: 'Firebase Auth Protected',
                  color: AppColors.secondary,
                ),
                StatusBadge(
                  label: 'Kerala DHS Aligned',
                  color: AppColors.brandNavy,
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

class _EnrollmentTile extends StatelessWidget {
  const _EnrollmentTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceTint,
      borderRadius: AppRadius.mdAll,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.mdAll,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppRadius.smAll,
                ),
                child: Icon(icon, color: AppColors.brandNavy, size: 22),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.brandNavy,
                          ),
                    ),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                '$actionLabel ›',
                style: const TextStyle(
                  color: AppColors.secondary,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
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
          if (list.isNotEmpty) _selectedDistrict ??= list.first.id;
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
        if (_selectedDistrict != null) 'district_id': _selectedDistrict,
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
                        value: d.id,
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
  bool _googleLoading = false;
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
      await ref.read(sessionProvider.notifier).registerAndUpgradeGuest(
            fullName: _nameController.text.trim(),
            phone: phone,
            email: _emailController.text.trim(),
            password: _passwordController.text,
            districtCode: _districtCode,
          );
      if (mounted) {
        final target = widget.nextRoute;
        context.go(target != null && target.isNotEmpty ? target : AppRoutes.home);
      }
    } on FirebaseAuthException catch (err) {
      setState(() => _error = err.message ?? context.l10n.errUnknown);
    } on AppException catch (err) {
      setState(() => _error = context.l10n.messageForErrorCode(err.code));
    } catch (_) {
      setState(() => _error = context.l10n.errUnknown);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _signUpWithGoogle() async {
    setState(() {
      _googleLoading = true;
      _error = null;
    });
    try {
      await ref.read(sessionProvider.notifier).signInWithGoogle();
      if (mounted) {
        final target = widget.nextRoute;
        context.go(target != null && target.isNotEmpty ? target : AppRoutes.home);
      }
    } on FirebaseAuthException catch (err) {
      setState(() => _error = err.message ?? context.l10n.errUnknown);
    } on AppException catch (err) {
      setState(() => _error = context.l10n.messageForErrorCode(err.code));
    } catch (err) {
      setState(() => _error = err.toString().replaceFirst('Bad state: ', ''));
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Account'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: AppSpacing.md),
            child: Center(
              child: MedKeralaLogo(size: 32, borderRadius: 8),
            ),
          ),
        ],
      ),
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
            Card(
              color: AppColors.secondaryContainer.withValues(alpha: 0.45),
              child: const ListTile(
                leading: Icon(
                  Icons.upgrade_rounded,
                  color: AppColors.secondary,
                ),
                title: Text(
                  'Seamless Guest Account Upgrade',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  'Your device settings, location & push alerts carry over automatically.',
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (_error != null) ...[
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer,
                  borderRadius: AppRadius.smAll,
                ),
                child: Text(
                  _error!,
                  style: const TextStyle(color: AppColors.onPrimaryContainer),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: l10n.fullNameLabel,
                prefixIcon: const Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: l10n.enterPhoneHint,
                prefixText: '+91 ',
                prefixIcon: const Icon(Icons.phone_outlined),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email (recommended for Firebase sync)',
                prefixIcon: Icon(Icons.email_outlined),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Password (min 8 characters)',
                prefixIcon: Icon(Icons.lock_outline),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (_districts.isNotEmpty)
              DropdownButtonFormField<String>(
                initialValue: _districtCode,
                decoration: InputDecoration(
                  labelText: l10n.districtLabel,
                  prefixIcon: const Icon(Icons.location_city_outlined),
                ),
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
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.secondary,
                foregroundColor: AppColors.onSecondary,
              ),
              onPressed: (_loading || _googleLoading) ? null : _register,
              child: _loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.onSecondary,
                      ),
                    )
                  : const Text('Create Account & Upgrade'),
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              onPressed:
                  (_loading || _googleLoading) ? null : _signUpWithGoogle,
              icon: _googleLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(
                      Icons.g_mobiledata_rounded,
                      size: 28,
                      color: AppColors.brandNavy,
                    ),
              label: const Text('Continue with Google'),
            ),
            const SizedBox(height: AppSpacing.md),
            const HelplineStrip(),
          ],
        ),
      ),
    );
  }
}
