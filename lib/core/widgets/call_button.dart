import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:medkerala/core/l10n/app_localizations.dart';
import 'package:medkerala/core/theme/app_colors.dart';
import 'package:medkerala/core/theme/app_radius.dart';
import 'package:medkerala/core/theme/app_spacing.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> dialPhoneNumber(String number) async {
  final sanitized = number.replaceAll(RegExp(r'[^0-9+]'), '');
  final uri = Uri(scheme: 'tel', path: sanitized);
  if (await canLaunchUrl(uri)) {
    await launchUrl(uri);
  }
}

Future<void> openMapsDirections(double lat, double lng) async {
  final uri = Uri.parse(
    'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng',
  );
  if (await canLaunchUrl(uri)) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

class CallButton extends StatelessWidget {
  const CallButton({
    required this.phoneNumber,
    this.label,
    this.compact = false,
    super.key,
  });

  final String phoneNumber;
  final String? label;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final text = label ?? '${context.l10n.actionCall} $phoneNumber';
    return FilledButton.icon(
      onPressed: () {
        HapticFeedback.mediumImpact();
        dialPhoneNumber(phoneNumber);
      },
      icon: const Icon(Icons.call, size: 18),
      label: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis),
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.secondary,
        foregroundColor: AppColors.onSecondary,
        minimumSize: Size(
          compact ? 0 : AppSpacing.minTouchTarget,
          AppSpacing.minTouchTarget,
        ),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
      ),
    );
  }
}

class HelplineStrip extends StatelessWidget {
  const HelplineStrip({this.showHint = true, super.key});

  final bool showHint;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.primaryContainer.withValues(alpha: 0.45),
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showHint) ...[
            Text(
              l10n.emergencyCall108Hint,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.onPrimaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () {
                    HapticFeedback.heavyImpact();
                    dialPhoneNumber('108');
                  },
                  icon: const Icon(Icons.local_hospital, size: 18),
                  label: Text(
                    l10n.call108,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.onPrimary,
                    minimumSize: const Size(0, AppSpacing.minTouchTarget),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    HapticFeedback.heavyImpact();
                    dialPhoneNumber('112');
                  },
                  icon: const Icon(Icons.emergency, size: 18),
                  label: Text(
                    l10n.call112,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    minimumSize: const Size(0, AppSpacing.minTouchTarget),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class SosButton extends StatelessWidget {
  const SosButton({
    required this.onTrigger,
    this.isLoading = false,
    super.key,
  });

  final VoidCallback onTrigger;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Semantics(
      button: true,
      label: l10n.sosButtonLabel,
      child: Material(
        color: AppColors.primary,
        borderRadius: AppRadius.lgAll,
        elevation: 4,
        child: InkWell(
          onTap: isLoading
              ? null
              : () {
                  HapticFeedback.heavyImpact();
                  onTrigger();
                },
          borderRadius: AppRadius.lgAll,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.onPrimary.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: isLoading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                AppColors.onPrimary,
                              ),
                            ),
                          )
                        : const Icon(
                            Icons.sos_rounded,
                            color: AppColors.onPrimary,
                            size: 32,
                          ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isLoading ? l10n.sendingSos : l10n.sosButtonLabel,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: AppColors.onPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.tapForEmergencyHelp,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.onPrimary.withValues(alpha: 0.9),
                            ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.onPrimary,
                  size: 28,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
