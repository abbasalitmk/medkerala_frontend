import 'package:flutter/material.dart';
import 'package:medkerala/core/theme/app_colors.dart';
import 'package:medkerala/core/theme/app_radius.dart';
import 'package:medkerala/core/theme/app_spacing.dart';

enum AppButtonVariant { primary, secondary, danger, outlined }

class AppButton extends StatelessWidget {
  const AppButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = AppButtonVariant.primary,
    this.isLoading = false,
    this.fullWidth = true,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final AppButtonVariant variant;
  final bool isLoading;
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    final effectiveOnPressed = isLoading ? null : onPressed;
    final child = isLoading
        ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.onPrimary),
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20),
                const SizedBox(width: AppSpacing.xs),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          );

    final minSize = Size(
      fullWidth ? double.infinity : 0,
      AppSpacing.primaryButtonHeight,
    );

    if (variant == AppButtonVariant.outlined) {
      return OutlinedButton(
        onPressed: effectiveOnPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: minSize,
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
        ),
        child: child,
      );
    }

    final Color bg;
    final Color fg;
    switch (variant) {
      case AppButtonVariant.secondary:
        bg = AppColors.secondary;
        fg = AppColors.onSecondary;
      case AppButtonVariant.danger:
        bg = AppColors.error;
        fg = AppColors.onPrimary;
      case AppButtonVariant.primary:
      case AppButtonVariant.outlined:
        bg = AppColors.primary;
        fg = AppColors.onPrimary;
    }

    return FilledButton(
      onPressed: effectiveOnPressed,
      style: FilledButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: fg,
        minimumSize: minSize,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
      ),
      child: child,
    );
  }
}
