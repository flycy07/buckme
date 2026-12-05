import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/pressable.dart';

/// FAQ row with chevron (7696).
class FaqTile extends StatelessWidget {
  const FaqTile({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  static const _radius = BorderRadius.all(Radius.circular(10));

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      borderRadius: _radius,
      semanticLabel: label,
      child: Container(
        constraints: const BoxConstraints(minHeight: 50),
        padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
        decoration: const BoxDecoration(color: AppColors.surfaceTranslucent, borderRadius: _radius),
        child: Row(
          children: [
            Expanded(child: Text(label, style: AppTypography.body)),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right_rounded, size: 28, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}
