import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import 'buttons.dart';

/// Opens [child] as a bottom sheet with the app's sheet style (white, rounded,
/// grab handle) that follows the keyboard.
Future<T?> showAppSheet<T>(BuildContext context, {required WidgetBuilder builder}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: AppColors.textPrimary.withValues(alpha: 0.35),
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: builder(context),
    ),
  );
}

/// Confirmation after a transfer or a payment.
class SuccessSheet extends StatelessWidget {
  const SuccessSheet({
    super.key,
    required this.title,
    required this.message,
    this.illustration,
  });

  final String title;
  final String message;

  /// Replaces the check mark when a screen has its own celebration
  /// (for example the piggy bank receiving a coin).
  final Widget? illustration;

  static Future<void> show(
    BuildContext context, {
    required String title,
    required String message,
    Widget? illustration,
  }) =>
      showAppSheet<void>(
        context,
        builder: (_) => SuccessSheet(
          title: title,
          message: message,
          illustration: illustration,
        ),
      );

  @override
  Widget build(BuildContext context) {
    return ActionSheet(
      children: [
        const SizedBox(height: 8),
        if (illustration != null)
          illustration!
        else
          Center(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 650),
              curve: Curves.elasticOut,
              builder: (context, v, child) => Transform.scale(scale: v, child: child),
              child: Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.primary),
                child: const Icon(Icons.check_rounded, color: Colors.white, size: 38),
              ),
            ),
          ),
        const SizedBox(height: 8),
        Text(title, textAlign: TextAlign.center, style: AppTypography.cardTitle),
        Text(message, textAlign: TextAlign.center, style: AppTypography.bodySecondary),
        const SizedBox(height: 12),
        AppButton.primary(label: 'OK', onTap: () => Navigator.of(context).pop()),
      ],
    );
  }
}
