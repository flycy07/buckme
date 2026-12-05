import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/routing/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimens.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/money_format.dart';
import '../../data/models/models.dart';
import '../../shared/painters/line_icons.dart';
import '../../shared/widgets/amount_field.dart';
import '../../shared/widgets/avatar.dart';
import '../../shared/widgets/bars.dart';
import '../../shared/widgets/buttons.dart';
import '../../shared/widgets/sheets.dart';
import '../../shared/widgets/surfaces.dart';

/// Amount to pay to a contact, from the current account.
class PayAmountScreen extends StatefulWidget {
  const PayAmountScreen({super.key, required this.contact});

  final Contact contact;

  @override
  State<PayAmountScreen> createState() => _PayAmountScreenState();
}

class _PayAmountScreenState extends State<PayAmountScreen> {
  final _amount = TextEditingController(text: '50');
  bool _sending = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _pay() async {
    final accounts = AppScope.of(context).accounts;
    final amount = AmountField.valueOf(_amount);
    FocusScope.of(context).unfocus();
    setState(() => _sending = true);
    await accounts.payContact(widget.contact, amount);
    if (!mounted) return;
    setState(() => _sending = false);
    await SuccessSheet.show(
      context,
      title: 'Pagamento inviato',
      message: '${MoneyFormat.amount(amount)} a ${widget.contact.name}',
    );
    if (!mounted) return;
    // Back to Conto corrente, whose card already shows the new balance.
    Navigator.of(context).popUntil(
      (r) => r.settings.name == AppRoutes.currentAccount || r.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    final accounts = AppScope.of(context).accounts;
    final c = widget.contact;
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Column(
        children: [
          const AppNavBar(title: 'Paga qualcuno'),
          Expanded(
            child: PatternBackground(
              child: Stack(
                children: [
                  ListView(
                    padding: const EdgeInsets.fromLTRB(
                        AppDimens.screenPadding, 18, AppDimens.screenPadding, 180),
                    children: [
                      Center(child: MemberAvatar(member: c.asMember, size: 72)),
                      const SizedBox(height: 10),
                      Text(c.name, textAlign: TextAlign.center, style: AppTypography.cardTitle),
                      Text(c.handle, textAlign: TextAlign.center, style: AppTypography.bodySecondary),
                      const SizedBox(height: 16),
                      AmountField(controller: _amount, onChanged: (_) => setState(() {})),
                      const SizedBox(height: 10),
                      ListenableBuilder(
                        listenable: accounts,
                        builder: (context, _) => _FromAccount(balance: accounts.current?.balance ?? 0),
                      ),
                    ],
                  ),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: ListenableBuilder(
                      listenable: accounts,
                      builder: (context, _) {
                        final amount = AmountField.valueOf(_amount);
                        final balance = accounts.current?.balance ?? 0;
                        final valid = amount > 0 && amount <= balance;
                        return ActionSheet(
                          children: [
                            AppButton.primary(
                              label: valid
                                  ? 'Paga ${MoneyFormat.amount(amount)}'
                                  : (amount > balance ? 'Saldo insufficiente' : 'Inserisci un importo'),
                              loading: _sending,
                              onTap: valid ? _pay : null,
                            ),
                            AppButton(
                              label: 'Annulla',
                              onTap: () => Navigator.of(context).maybePop(),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FromAccount extends StatelessWidget {
  const _FromAccount({required this.balance});

  final int balance;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: 14,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 28,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              gradient: const LinearGradient(
                colors: [AppColors.cardGradientStart, AppColors.cardGradientEnd],
              ),
            ),
            alignment: Alignment.center,
            child: const LineIcon(LineIconType.card, size: 18, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Da: Conto corrente', style: AppTypography.body),
                const SizedBox(height: 2),
                Text('Disponibile ${MoneyFormat.amount(balance)}', style: AppTypography.bodySecondary.copyWith(fontSize: 14)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
