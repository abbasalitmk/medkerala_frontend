import 'package:flutter/material.dart';
import 'package:medkerala/core/theme/app_colors.dart';

/// Official Med Kerala brand emblem (from Stitch Healthcare UI design system).
class MedKeralaLogo extends StatelessWidget {
  const MedKeralaLogo({
    this.size = 40,
    this.borderRadius,
    this.showVerifiedBadge = false,
    this.withGlow = false,
    super.key,
  });

  final double size;
  final double? borderRadius;
  final bool showVerifiedBadge;
  final bool withGlow;

  static const String assetPath = 'assets/images/medkerala_logo.png';

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? (size * 0.24);
    final image = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: withGlow
            ? [
                BoxShadow(
                  color: AppColors.emeraldBright.withValues(alpha: 0.35),
                  blurRadius: 28,
                  spreadRadius: 2,
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Image.asset(
          assetPath,
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      ),
    );

    if (!showVerifiedBadge) return image;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        image,
        Positioned(
          right: -4,
          bottom: -4,
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: const BoxDecoration(
              color: AppColors.secondary,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.verified_rounded,
              size: 16,
              color: AppColors.onSecondary,
            ),
          ),
        ),
      ],
    );
  }
}
