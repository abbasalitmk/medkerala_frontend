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

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: SvgPicture.asset(
                'assets/images/medkerala_logo.svg',
                width: 84,
                height: 84,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              l10n.appName,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: AppColors.onPrimary,
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.appTagline,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.onPrimary.withValues(alpha: 0.9),
                  ),
            ),
            const SizedBox(height: AppSpacing.xl),
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.onPrimary),
            ),
          ],
        ),
      ),
    );
  }
}

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _page = 0;
  bool _acceptedDisclaimer = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = ref.watch(localeProvider);
    final slides = [
      (
        icon: Icons.local_hospital_rounded,
        title: l10n.onboardingTitle1,
        body: l10n.onboardingBody1,
        color: AppColors.moduleHospital,
      ),
      (
        icon: Icons.bloodtype_rounded,
        title: l10n.onboardingTitle2,
        body: l10n.onboardingBody2,
        color: AppColors.moduleBlood,
      ),
      (
        icon: Icons.emergency_share_rounded,
        title: l10n.onboardingTitle3,
        body: l10n.onboardingBody3,
        color: AppColors.primary,
      ),
    ];

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    l10n.chooseLanguage,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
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
                ],
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: slides.length,
                  onPageChanged: (i) => setState(() => _page = i),
                  itemBuilder: (context, index) {
                    final s = slides[index];
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircleAvatar(
                          radius: 48,
                          backgroundColor: s.color.withValues(alpha: 0.12),
                          child: Icon(s.icon, size: 48, color: s.color),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        Text(
                          s.title,
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          s.body,
                          style: Theme.of(context)
                              .textTheme
                              .bodyLarge
                              ?.copyWith(color: AppColors.textSecondary),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(slides.length, (i) {
                  final active = i == _page;
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: active ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: active ? AppColors.primary : AppColors.outline,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  );
                }),
              ),
              const SizedBox(height: AppSpacing.md),
              const HelplineStrip(showHint: false),
              const SizedBox(height: AppSpacing.sm),
              CheckboxListTile(
                value: _acceptedDisclaimer,
                onChanged: (v) =>
                    setState(() => _acceptedDisclaimer = v ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  l10n.acceptDisclaimer,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                subtitle: Text(
                  l10n.emergencyDisclaimer,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: AppColors.textSecondary),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: l10n.actionContinue,
                onPressed: _acceptedDisclaimer
                    ? () async {
                        await ref
                            .read(sessionProvider.notifier)
                            .completeOnboarding();
                        if (context.mounted) {
                          context.go(AppRoutes.home);
                        }
                      }
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class UpgradeRequiredScreen extends StatelessWidget {
  const UpgradeRequiredScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.system_update_rounded,
                  size: 72,
                  color: AppColors.primary,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  l10n.updateRequiredTitle,
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.updateRequiredBody,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xl),
                const HelplineStrip(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
