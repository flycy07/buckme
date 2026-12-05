import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimens.dart';
import 'buckme_logo.dart';

/// White rounded card used across Home, Transazioni and Quantità.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppDimens.cardPadding),
    this.radius = AppDimens.radiusCard,
    this.color = AppColors.surfaceTranslucent,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(radius)),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// Light lilac page background with the faint "b" pattern.
class PatternBackground extends StatelessWidget {
  const PatternBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,
      child: Stack(
        children: [
          const Positioned.fill(child: LogoPattern(color: AppColors.patternOnLight)),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}

/// Rounded progress bar (goal progress).
class GoalProgressBar extends StatelessWidget {
  const GoalProgressBar({super.key, required this.value, this.width, this.animate = true});

  final double value;
  final double? width;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: AppDimens.progressThickness,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppDimens.progressThickness),
        child: Stack(
          children: [
            Positioned.fill(
              child: ColoredBox(color: AppColors.primary.withValues(alpha: 0.15)),
            ),
            TweenAnimationBuilder<double>(
              tween: Tween(end: value.clamp(0, 1)),
              duration: animate ? const Duration(milliseconds: 700) : Duration.zero,
              curve: Curves.easeOutCubic,
              builder: (context, v, _) => FractionallySizedBox(
                widthFactor: v,
                heightFactor: 1,
                child: const ColoredBox(color: AppColors.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
