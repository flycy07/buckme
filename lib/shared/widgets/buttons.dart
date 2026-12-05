import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimens.dart';
import '../../core/theme/app_typography.dart';
import 'pressable.dart';

/// Outlined rounded "pill" with a leading icon ("Conto corrente",
/// "Conto per famiglie", "Imposta la destinazione", "Bucko di un quattrino").
class OutlinePill extends StatelessWidget {
  const OutlinePill({
    super.key,
    required this.label,
    this.icon,
    this.onDark = false,
    this.centered = false,
    this.borderColor,
    this.height = AppDimens.pillHeight,
    this.onTap,
  });

  final String label;
  final Widget? icon;
  final bool onDark;
  final bool centered;
  final Color? borderColor;
  final double height;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = borderColor ??
        (onDark ? Colors.white.withValues(alpha: 0.6) : AppColors.outline);
    final radius = BorderRadius.circular(AppDimens.radiusPill);
    final content = Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: color, width: 1.2),
      ),
      child: Row(
        mainAxisSize: centered ? MainAxisSize.min : MainAxisSize.max,
        mainAxisAlignment: centered ? MainAxisAlignment.center : MainAxisAlignment.start,
        children: [
          if (icon != null) ...[icon!, const SizedBox(width: 8)],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: onDark ? AppTypography.pillOnPrimary : AppTypography.pill,
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return content;
    return Pressable(onTap: onTap, borderRadius: radius, child: content);
  }
}

enum AppButtonVariant { primary, secondary }

/// Full-width action button of the bottom sheets.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onTap,
    this.variant = AppButtonVariant.secondary,
    this.leading,
    this.locked = false,
    this.loading = false,
  });

  const AppButton.primary({
    super.key,
    required this.label,
    required this.onTap,
    this.leading,
    this.loading = false,
  })  : variant = AppButtonVariant.primary,
        locked = false;

  final String label;
  final VoidCallback? onTap;
  final AppButtonVariant variant;
  final Widget? leading;

  /// Locked state with padlock (Quantità, photo 7848).
  final bool locked;

  /// Shows a spinner and ignores taps (e.g. while a payment is sent).
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final primary = variant == AppButtonVariant.primary;
    final radius = BorderRadius.circular(AppDimens.radiusButton);
    final style = primary ? AppTypography.buttonOnPrimary : AppTypography.button;
    final lead = locked
        ? Icon(Icons.lock_outline_rounded, size: 17, color: style.color)
        : leading;
    return Pressable(
      onTap: loading ? null : onTap,
      borderRadius: radius,
      semanticLabel: label,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        height: AppDimens.buttonHeight,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: primary ? AppColors.primary : AppColors.surface,
          borderRadius: radius,
          border: Border.all(
            color: primary
                ? AppColors.primaryDark
                : (locked ? AppColors.outline : AppColors.buttonBorder),
            width: locked ? 1.4 : 1,
          ),
        ),
        child: loading
            ? SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2.2, color: style.color),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (lead != null) ...[lead, const SizedBox(width: 6)],
                  Text(label, style: style),
                ],
              ),
      ),
    );
  }
}

/// Bottom action area with grab handle (Conto corrente, Conto per famiglie,
/// Quantità).
class ActionSheet extends StatelessWidget {
  const ActionSheet({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    // On short screens the sheet scrolls instead of losing its buttons.
    final maxHeight = MediaQuery.sizeOf(context).height * 0.92;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.sheet,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(AppDimens.radiusSheet)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 12),
              child: Center(
                child: Container(
                  width: 150,
                  height: 3,
                  decoration: BoxDecoration(
                    color: AppColors.sheetHandle,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: AppDimens.sheetPadding.add(EdgeInsets.only(bottom: bottomInset)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < children.length; i++) ...[
                      if (i > 0) const SizedBox(height: 8),
                      children[i],
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
