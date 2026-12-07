import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:medkerala/core/l10n/app_localizations.dart';
import 'package:medkerala/core/theme/app_colors.dart';
import 'package:medkerala/core/theme/app_radius.dart';
import 'package:medkerala/core/theme/app_spacing.dart';
import 'package:medkerala/core/widgets/call_button.dart';

class AppBannerArtwork extends StatelessWidget {
  const AppBannerArtwork({
    required this.assetPath,
    this.height = 116,
    this.borderRadius = AppRadius.lgAll,
    super.key,
  });

  final String assetPath;
  final double height;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      child: SizedBox(
        width: double.infinity,
        height: height,
        child: SvgPicture.asset(
          assetPath,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}

class AppPhotoBox extends StatelessWidget {
  const AppPhotoBox({
    required this.fallbackAsset,
    this.imageUrl,
    this.width,
    this.height = 120,
    this.borderRadius = AppRadius.mdAll,
    super.key,
  });

  final String? imageUrl;
  final String fallbackAsset;
  final double? width;
  final double height;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final url = imageUrl?.trim();
    return ClipRRect(
      borderRadius: borderRadius,
      child: SizedBox(
        width: width ?? double.infinity,
        height: height,
        child: (url != null && url.isNotEmpty)
            ? Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => SvgPicture.asset(
                  fallbackAsset,
                  fit: BoxFit.cover,
                ),
              )
            : SvgPicture.asset(
                fallbackAsset,
                fit: BoxFit.cover,
              ),
      ),
    );
  }
}

class ModuleCard extends StatelessWidget {
  const ModuleCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.onTap,
    super.key,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.cardPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.12),
                  borderRadius: AppRadius.mdAll,
                ),
                child: Icon(icon, color: accentColor, size: 24),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                title,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: AppSpacing.xxs),
              Flexible(
                child: Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class StateView extends StatelessWidget {
  const StateView.loading({this.message, super.key})
      : isLoading = true,
        isError = false,
        title = null,
        onRetry = null,
        showEmergencyFallback = false;

  const StateView.empty({
    this.title,
    this.message,
    this.onRetry,
    super.key,
  })  : isLoading = false,
        isError = false,
        showEmergencyFallback = false;

  const StateView.error({
    required this.message,
    this.title,
    this.onRetry,
    this.showEmergencyFallback = false,
    super.key,
  })  : isLoading = false,
        isError = true;

  final bool isLoading;
  final bool isError;
  final String? title;
  final String? message;
  final VoidCallback? onRetry;
  final bool showEmergencyFallback;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (isLoading) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: AppSpacing.sm),
              Text(message ?? l10n.loadingLabel),
            ],
          ),
        ),
      );
    }

    return Center(
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isError ? Icons.error_outline_rounded : Icons.inbox_outlined,
              size: 48,
              color: isError ? AppColors.error : AppColors.textSecondary,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              title ?? (isError ? l10n.errUnknown : l10n.emptyResultsTitle),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              message ?? l10n.emptyResultsBody,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
              textAlign: TextAlign.center,
              maxLines: 6,
              overflow: TextOverflow.ellipsis,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: AppSpacing.md),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh, size: 18),
                label: Text(l10n.actionRetry),
              ),
            ],
            if (showEmergencyFallback) ...[
              const SizedBox(height: AppSpacing.md),
              const HelplineStrip(),
            ],
          ],
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    required this.title,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(onPressed: onAction, child: Text(actionLabel!)),
      ],
    );
  }
}

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    required this.label,
    required this.color,
    super.key,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: AppRadius.pillAll,
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

class FreshnessBadge extends StatelessWidget {
  const FreshnessBadge({required this.updatedAt, super.key});

  final DateTime? updatedAt;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (updatedAt == null) {
      return StatusBadge(
        label: l10n.staleDataLabel,
        color: AppColors.textSecondary,
      );
    }
    final diff = DateTime.now().difference(updatedAt!);
    final isStale = diff.inHours >= 6;
    final String text;
    if (diff.inMinutes < 1) {
      text = 'just now';
    } else if (diff.inMinutes < 60) {
      text = '${diff.inMinutes}m';
    } else if (diff.inHours < 24) {
      text = '${diff.inHours}h';
    } else {
      text = '${diff.inDays}d';
    }
    return StatusBadge(
      label: isStale ? l10n.staleDataLabel : l10n.updatedAgo(text),
      color: isStale ? AppColors.warning : AppColors.success,
    );
  }
}

class StatusTimeline extends StatelessWidget {
  const StatusTimeline({
    required this.steps,
    required this.currentIndex,
    super.key,
  });

  final List<String> steps;
  final int currentIndex;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(steps.length, (index) {
        final isCompleted = index < currentIndex;
        final isCurrent = index == currentIndex;
        final color = isCompleted || isCurrent
            ? AppColors.secondary
            : AppColors.outline;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Icon(
                isCompleted
                    ? Icons.check_circle
                    : isCurrent
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                size: 20,
                color: color,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  steps[index],
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight:
                            isCurrent ? FontWeight.w700 : FontWeight.w400,
                        color: isCompleted || isCurrent
                            ? AppColors.textPrimary
                            : AppColors.textSecondary,
                      ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}
