import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimens.dart';
import '../../core/theme/app_typography.dart';
import '../painters/line_icons.dart';
import 'buckme_logo.dart';
import 'pressable.dart';

/// Violet balance card (Home 7646 and Conto corrente 7735).
/// All inner positions are proportional to the card width, as measured.
class BalanceCard extends StatelessWidget {
  const BalanceCard({
    super.key,
    required this.amount,
    required this.pillLabel,
    this.onTap,
  });

  final String amount;
  final String pillLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppDimens.radiusCard);
    final card = AspectRatio(
      aspectRatio: AppDimens.balanceCardAspect,
      child: ClipRRect(
        borderRadius: radius,
        child: LayoutBuilder(builder: (context, c) {
          final w = c.maxWidth, h = c.maxHeight;
          final unit = 0.0064 * w; // logo units → px for the watermark
          return Stack(
            children: [
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.centerRight,
                      colors: [
                        AppColors.cardGradientStart,
                        Color(0xFF8E36E6),
                        AppColors.cardGradientEnd,
                      ],
                      stops: [0, 0.45, 1],
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: LogoPattern(color: Colors.white.withValues(alpha: 0.09), logoHeight: 13),
              ),
              // Large pink "b" watermark on the left.
              Positioned(
                left: -0.02 * w,
                top: -0.26 * h,
                child: ShaderMask(
                  shaderCallback: (r) => LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.cardWatermark.withValues(alpha: 0.85),
                      AppColors.cardWatermark.withValues(alpha: 0.35),
                    ],
                  ).createShader(r),
                  blendMode: BlendMode.srcIn,
                  child: BuckmeLogo(height: 112 * unit, color: Colors.white),
                ),
              ),
              Positioned(
                left: 0.06 * w,
                top: 0.11 * h,
                child: BuckmeWordmark(
                  height: 0.255 * w / BrandAssets.wordmarkAspect,
                  color: Colors.white.withValues(alpha: 0.78),
                ),
              ),
              Positioned(
                right: 0.065 * w,
                top: 0.45 * h,
                left: 0.3 * w,
                child: FittedBox(
                  alignment: Alignment.centerRight,
                  fit: BoxFit.scaleDown,
                  child: Text(amount, style: AppTypography.balance.copyWith(fontSize: 0.112 * w)),
                ),
              ),
              Positioned(
                left: 0.045 * w,
                right: 0.045 * w,
                bottom: 0.085 * h,
                child: _CardPill(label: pillLabel, height: 0.17 * h),
              ),
            ],
          );
        }),
      ),
    );
    if (onTap == null) return card;
    return Pressable(onTap: onTap, borderRadius: radius, semanticLabel: pillLabel, child: card);
  }
}

class _CardPill extends StatelessWidget {
  const _CardPill({required this.label, required this.height});

  final String label;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppDimens.radiusPill),
        border: Border.all(color: Colors.white.withValues(alpha: 0.55), width: 1.2),
      ),
      child: Row(
        children: [
          const LineIcon(LineIconType.card, size: 19, color: Colors.white),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.pillOnPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
