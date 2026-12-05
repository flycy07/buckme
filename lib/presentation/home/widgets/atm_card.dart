import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/painters/line_icons.dart';
import '../../../shared/widgets/buttons.dart';
import '../../../shared/widgets/surfaces.dart';

/// "Trova sportello" card (7696).
class AtmCard extends StatelessWidget {
  const AtmCard({super.key, required this.onSetDestination});

  final VoidCallback onSetDestination;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 16, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const LineIcon(LineIconType.atm, size: 58, accent: AppColors.primary),
              Expanded(
                child: Align(
                  alignment: Alignment.bottomRight,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('Trova sportello', style: AppTypography.cardTitle),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          OutlinePill(
            label: 'Imposta la destinazione',
            icon: const LineIcon(LineIconType.cash, size: 21),
            onTap: onSetDestination,
          ),
        ],
      ),
    );
  }
}
