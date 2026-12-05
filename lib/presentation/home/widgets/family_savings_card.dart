import 'package:flutter/material.dart';

import '../../../animations/mascot/mascot_scene.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/money_format.dart';
import '../../../data/models/models.dart';
import '../../../shared/painters/line_icons.dart';
import '../../../shared/widgets/buttons.dart';
import '../../../shared/widgets/pressable.dart';
import '../../../shared/widgets/surfaces.dart';

/// Savings card with the mascot drop animation and the goal progress.
class SavingsCard extends StatelessWidget {
  const SavingsCard({
    super.key,
    required this.account,
    required this.playToken,
    required this.onTap,
  });

  final SavingsAccount? account;
  final int playToken;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final a = account;
    return Pressable(
      onTap: onTap,
      semanticLabel: 'Il mio risparmio',
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
        child: Column(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppDimens.radiusInner),
              child: AspectRatio(
                aspectRatio: 1 / 0.53,
                child: ColoredBox(
                  color: AppColors.illustrationGray,
                  child: LayoutBuilder(
                    builder: (context, c) => MascotScene(
                      mascotHeight: c.maxHeight * 0.6,
                      groundFraction: 0.85,
                      celebrate: a?.goalReached ?? false,
                      playToken: playToken,
                      delay: const Duration(milliseconds: 250),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            FractionallySizedBox(
              widthFactor: 0.7,
              child: GoalProgressBar(value: a?.progress ?? 0),
            ),
            const SizedBox(height: 9),
            Text(
              a == null
                  ? ''
                  : a.goalReached
                      ? 'Obiettivo di ${MoneyFormat.amount(a.goal)} raggiunto!'
                      : a.balance == 0
                          ? 'Obiettivo: ${MoneyFormat.amount(a.goal)}'
                          : 'Mancano ${MoneyFormat.amount(a.missingToGoal)} '
                              "all'obiettivo di ${MoneyFormat.amount(a.goal)}",
              style: AppTypography.bodySecondary,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const OutlinePill(
              label: 'Il mio risparmio',
              icon: LineIcon(LineIconType.piggy, size: 21),
            ),
          ],
        ),
      ),
    );
  }
}
