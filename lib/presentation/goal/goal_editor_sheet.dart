import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/money_format.dart';
import '../../shared/widgets/amount_field.dart';
import '../../shared/widgets/buttons.dart';
import '../../shared/widgets/sheets.dart';

/// Edit the savings goal ("Obiettivo"), opened from the profile button in the
/// Home header.
class GoalEditorSheet extends StatefulWidget {
  const GoalEditorSheet({super.key});

  static Future<void> show(BuildContext context) =>
      showAppSheet<void>(context, builder: (_) => const GoalEditorSheet());

  @override
  State<GoalEditorSheet> createState() => _GoalEditorSheetState();
}

class _GoalEditorSheetState extends State<GoalEditorSheet> {
  late final TextEditingController _goal;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final savings = AppScope.of(context).accounts.savings;
    _goal = TextEditingController(text: '${savings?.goal ?? 0}');
  }

  @override
  void dispose() {
    _goal.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final value = AmountField.valueOf(_goal);
    if (value <= 0) return;
    setState(() => _saving = true);
    await AppScope.of(context).accounts.updateGoal(value);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final accounts = AppScope.of(context).accounts;
    final savings = accounts.savings;
    final goal = AmountField.valueOf(_goal);
    final balance = savings?.balance ?? 0;
    final reached = balance >= goal;

    return ActionSheet(
      children: [
        Row(
          children: [
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary.withValues(alpha: 0.12),
              ),
              child: const Icon(Icons.flag_rounded, size: 18, color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text('Obiettivo di risparmio', style: AppTypography.navTitle)),
          ],
        ),
        const SizedBox(height: 4),
        AmountField(
          controller: _goal,
          autofocus: true,
          height: 88,
          onChanged: (_) => setState(() {}),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: Row(
            children: [
              Icon(
                reached ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                size: 20,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  reached
                      ? 'Obiettivo già raggiunto con ${MoneyFormat.amount(balance)}'
                      : 'Mancano ${MoneyFormat.amount(goal - balance)} all\'obiettivo',
                  style: AppTypography.bodySecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        AppButton.primary(label: 'Salva obiettivo', loading: _saving, onTap: goal > 0 ? _save : null),
        AppButton(label: 'Annulla', onTap: () => Navigator.of(context).pop()),
      ],
    );
  }
}
