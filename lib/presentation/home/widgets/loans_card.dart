import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/app_date.dart';
import '../../../core/utils/money_format.dart';
import '../../../data/models/models.dart';
import '../../../shared/painters/line_icons.dart';
import '../../../shared/widgets/buttons.dart';
import '../../../shared/widgets/pressable.dart';
import '../../../shared/widgets/surfaces.dart';

/// "Prestiti" card: what I lent out, and a shortcut to lend more.
class LoansCard extends StatelessWidget {
  const LoansCard({
    super.key,
    required this.loans,
    this.owed = const [],
    required this.onOpen,
    required this.onLend,
  });

  /// Active (not yet returned) loans.
  final List<Loan> loans;

  /// Debts received through a link: money I have to give back.
  final List<Debt> owed;
  final VoidCallback onOpen;
  final VoidCallback onLend;

  int get _total => loans.fold(0, (sum, loan) => sum + loan.amount);

  int get _owedTotal => owed.fold(0, (sum, debt) => sum + debt.amount);

  /// Reminder for the oldest debt that is at least 15 days old.
  String get _overdueText {
    final late = owed.where((debt) => debt.overdue).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final debt = late.first;
    final days = debt.daysOld;
    return 'Ricordati di restituire ${MoneyFormat.amount(debt.amount)} a '
        '${debt.person}: sono ${days} giorni.';
  }

  String get _subtitle {
    final parts = <String>[
      if (loans.isNotEmpty) '${loans.length} in corso · ${MoneyFormat.amount(_total)}',
      if (owed.isNotEmpty) 'devi ${MoneyFormat.amount(_owedTotal)} a ${owed.first.person}',
    ];
    return parts.isEmpty ? 'Nessun prestito in corso' : parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Pressable(
            onTap: onOpen,
            borderRadius: BorderRadius.circular(12),
            semanticLabel: 'Prestiti',
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.primary.withValues(alpha: 0.12),
                  ),
                  child: const LineIcon(LineIconType.cash, size: 21, color: AppColors.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Prestiti', style: AppTypography.cardTitle.copyWith(fontSize: 18)),
                      const SizedBox(height: 2),
                      Text(
                        _subtitle,
                        style: AppTypography.bodySecondary.copyWith(fontSize: 14),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, size: 26, color: AppColors.textSecondary),
              ],
            ),
          ),
          if (owed.any((debt) => debt.overdue)) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.notifications_active_outlined,
                      size: 18, color: AppColors.warning),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _overdueText,
                      style: AppTypography.bodySecondary.copyWith(
                        fontSize: 13,
                        color: AppColors.warning,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          for (final loan in loans.take(2)) ...[
            const SizedBox(height: 10),
            const Divider(height: 1, thickness: 1, color: AppColors.cardDivider),
            const SizedBox(height: 9),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(loan.person, style: AppTypography.bodyStrong),
                      Text(
                        'dal ${AppDate.short(loan.date)}',
                        style: AppTypography.bodySecondary.copyWith(fontSize: 13),
                      ),
                    ],
                  ),
                ),
                Text(MoneyFormat.amount(loan.amount), style: AppTypography.amount.copyWith(fontSize: 18)),
              ],
            ),
          ],
          const SizedBox(height: 12),
          OutlinePill(
            label: 'Presta a qualcuno',
            icon: const LineIcon(LineIconType.cash, size: 20),
            onTap: onLend,
          ),
        ],
      ),
    );
  }
}
