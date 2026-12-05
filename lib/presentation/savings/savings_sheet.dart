import 'package:flutter/material.dart';

import '../../animations/piggy/piggy_coin_scene.dart';
import '../../app/app_scope.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/money_format.dart';
import '../../shared/widgets/amount_field.dart';
import '../../shared/widgets/buttons.dart';
import '../../shared/widgets/sheets.dart';

enum SavingsAction { deposit, withdraw }

/// Records money put aside ([SavingsAction.deposit]) or spent back
/// ([SavingsAction.withdraw]).
class SavingsSheet extends StatefulWidget {
  const SavingsSheet({super.key, required this.action});

  final SavingsAction action;

  static Future<void> show(BuildContext context, SavingsAction action) =>
      showAppSheet<void>(context, builder: (_) => SavingsSheet(action: action));

  @override
  State<SavingsSheet> createState() => _SavingsSheetState();
}

class _SavingsSheetState extends State<SavingsSheet> {
  final _amount = TextEditingController(text: '100');
  bool _saving = false;

  bool get _isDeposit => widget.action == SavingsAction.deposit;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _confirm(int balance) async {
    final accounts = AppScope.of(context).accounts;
    final amount = AmountField.valueOf(_amount);
    if (amount <= 0 || (!_isDeposit && amount > balance)) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    if (_isDeposit) {
      await accounts.addSavings(amount);
    } else {
      await accounts.withdrawSavings(amount);
    }
    if (!mounted) return;
    setState(() => _saving = false);
    await SuccessSheet.show(
      context,
      title: _isDeposit ? 'Soldi buckati!' : 'Prelievo fatto',
      message: _isDeposit
          ? '${MoneyFormat.amount(amount)} messi da parte'
          : '${MoneyFormat.amount(amount)} tolti dal risparmio',
      illustration:
          _isDeposit ? PiggyCoinScene(amount: amount) : null,
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final accounts = AppScope.of(context).accounts;
    final balance = accounts.balance;
    final amount = AmountField.valueOf(_amount);
    final enough = amount > 0 && amount <= balance;
    final valid = _isDeposit ? amount > 0 : enough;
    final label = !valid && !_isDeposit
        ? 'Saldo insufficiente'
        : amount <= 0
            ? 'Inserisci un importo'
            : _isDeposit
                ? 'Bucka ${MoneyFormat.amount(amount)}'
                : 'Preleva ${MoneyFormat.amount(amount)}';

    return ActionSheet(
      children: [
        Text(
          _isDeposit ? "Buckati 'sti soldi" : 'Quanto hai speso?',
          textAlign: TextAlign.center,
          style: AppTypography.navTitle,
        ),
        const SizedBox(height: 2),
        Text(
          _isDeposit
              ? 'Il saldo del tuo risparmio sale.'
              : 'Il saldo del tuo risparmio scende.',
          textAlign: TextAlign.center,
          style: AppTypography.bodySecondary,
        ),
        AmountField(
          controller: _amount,
          height: 88,
          autofocus: true,
          onChanged: (_) => setState(() {}),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              const Icon(Icons.account_balance_wallet_outlined,
                  size: 18, color: AppColors.textSecondary),
              const SizedBox(width: 8),
              Text('Risparmio disponibile: ${MoneyFormat.amount(balance)}',
                  style: AppTypography.bodySecondary),
            ],
          ),
        ),
        AppButton.primary(
          label: label,
          loading: _saving,
          onTap: valid ? () => _confirm(balance) : null,
        ),
        AppButton(label: 'Annulla', onTap: () => Navigator.of(context).pop()),
      ],
    );
  }
}
