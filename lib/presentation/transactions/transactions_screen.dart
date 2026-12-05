import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimens.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/app_date.dart';
import '../../core/utils/money_format.dart';
import '../../data/models/models.dart';
import '../../shared/widgets/bars.dart';
import '../../shared/widgets/surfaces.dart';

/// Movimenti: everything that moved the savings balance.
class TransactionsScreen extends StatelessWidget {
  const TransactionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final accounts = AppScope.of(context).accounts;
    return Scaffold(
      body: Column(
        children: [
          const AppNavBar(title: 'Movimenti'),
          Expanded(
            child: PatternBackground(
              child: Scrollbar(
                child: ListenableBuilder(
                  listenable: accounts,
                  builder: (context, _) {
                    final items = accounts.moves;
                    if (items.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'Ancora nessun movimento: aggiungi il primo risparmio.',
                            textAlign: TextAlign.center,
                            style: AppTypography.bodySecondary,
                          ),
                        ),
                      );
                    }
                    return ListView.separated(
                      padding: EdgeInsets.fromLTRB(
                        AppDimens.screenPadding,
                        14,
                        AppDimens.screenPadding,
                        24 + MediaQuery.paddingOf(context).bottom,
                      ),
                      itemCount: items.length + 1,
                      separatorBuilder: (_, i) => SizedBox(height: i == 0 ? 10 : 12),
                      itemBuilder: (context, i) {
                        if (i == 0) {
                          return Padding(
                            padding: const EdgeInsets.only(left: 2),
                            child: Text('Tutti', style: AppTypography.bodySecondary),
                          );
                        }
                        return _MoveCard(move: items[i - 1]);
                      },
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MoveCard extends StatelessWidget {
  const _MoveCard({required this.move});

  final SavingsMove move;

  static const _radius = 14.0;

  @override
  Widget build(BuildContext context) {
    final incoming = move.isIncoming;
    final color = incoming ? AppColors.primary : AppColors.textPrimary;
    final icon = switch (move.kind) {
      SavingsMoveKind.deposit => Icons.south_west_rounded,
      SavingsMoveKind.withdrawal => Icons.north_east_rounded,
      SavingsMoveKind.loan => Icons.volunteer_activism_rounded,
    };
    return AppCard(
      radius: _radius,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withValues(alpha: 0.12),
                ),
                child: Icon(icon, size: 18, color: color),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  move.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.body,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                MoneyFormat.amount(move.signedAmount, signed: incoming),
                style: AppTypography.transactionAmount.copyWith(color: color),
              ),
            ],
          ),
          const SizedBox(height: 9),
          const Divider(height: 1, thickness: 1, color: AppColors.cardDivider),
          const SizedBox(height: 12),
          Text(
            incoming ? 'Entrata · ${AppDate.medium(move.date)}' : 'Uscita · ${AppDate.medium(move.date)}',
            style: AppTypography.bodySecondary.copyWith(fontSize: 13),
          ),
        ],
      ),
    );
  }
}
