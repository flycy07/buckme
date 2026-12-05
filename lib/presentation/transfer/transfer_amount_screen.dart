import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/routing/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimens.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/money_format.dart';
import '../../shared/painters/line_icons.dart';
import '../../shared/widgets/bars.dart';
import '../../shared/widgets/buckme_logo.dart';
import '../../shared/widgets/buttons.dart';
import '../../shared/widgets/amount_field.dart';
import '../../shared/widgets/pressable.dart';
import '../../shared/widgets/sheets.dart';
import '../../shared/widgets/surfaces.dart';

/// Quantità (7848): amount to move from Conto corrente to Conto per famiglie,
/// with a live preview of both balances.
///
/// The amount is typed with the numeric keyboard (A4). "Buckati 'sti soldi"
/// is locked while the family goal is already reached (as in the photo) and
/// unlocks when the goal is raised above the balance from the Home avatars (A5).
class TransferAmountScreen extends StatefulWidget {
  const TransferAmountScreen({super.key});

  static const defaultAmount = 100;

  @override
  State<TransferAmountScreen> createState() => _TransferAmountScreenState();
}

class _TransferAmountScreenState extends State<TransferAmountScreen> {
  final _amountController = TextEditingController(
    text: '${TransferAmountScreen.defaultAmount}',
  );

  bool _sending = false;

  int get _amount => AmountField.valueOf(_amountController);

  Future<void> _confirm() async {
    final accounts = AppScope.of(context).accounts;
    final current = accounts.current;
    final amount = _amount;
    if (current == null || amount <= 0 || amount > current.balance) return;
    FocusScope.of(context).unfocus();
    setState(() => _sending = true);
    await accounts.transferToFamily(amount);
    if (!mounted) return;
    setState(() => _sending = false);
    await SuccessSheet.show(
      context,
      title: "Soldi buckati!",
      message: '${MoneyFormat.amount(amount)} spostati nel conto per famiglie',
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accounts = AppScope.of(context).accounts;
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Column(
        children: [
          const AppNavBar(title: 'Quantità'),
          Expanded(
            child: PatternBackground(
              child: Stack(
                children: [
                  ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppDimens.screenPadding,
                      14,
                      AppDimens.screenPadding,
                      180,
                    ),
                    children: [
                      AmountField(
                        controller: _amountController,
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 10),
                      ListenableBuilder(
                        listenable: accounts,
                        builder: (context, _) {
                          final c = accounts.current, f = accounts.savings;
                          if (c == null || f == null) {
                            return const SizedBox.shrink();
                          }
                          final newFamily = f.balance + _amount;
                          return _AccountsPreview(
                            currentAfter: c.balance - _amount,
                            familyAfter: newFamily,
                            goal: f.goal,
                            goalReachedAfter: newFamily >= f.goal,
                            progress: f.goal == 0 ? 0 : newFamily / f.goal,
                          );
                        },
                      ),
                    ],
                  ),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: ListenableBuilder(
                      listenable: accounts,
                      builder: (context, _) {
                        final family = accounts.savings,
                            current = accounts.current;
                        final locked = family == null || family.goalReached;
                        final validAmount =
                            current != null &&
                            _amount > 0 &&
                            _amount <= current.balance;
                        return ActionSheet(
                          children: [
                            if (locked)
                              AppButton(
                                label: "Buckati 'sti soldi",
                                locked: true,
                                onTap: () => _explainLock(context),
                              )
                            else
                              AppButton.primary(
                                label: "Buckati 'sti soldi",
                                loading: _sending,
                                onTap: validAmount ? _confirm : null,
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

void _explainLock(BuildContext context) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      const SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(
          'Obiettivo già raggiunto: aumentalo toccando gli avatar in Home',
        ),
      ),
    );
}

class _AccountsPreview extends StatelessWidget {
  const _AccountsPreview({
    required this.currentAfter,
    required this.familyAfter,
    required this.goal,
    required this.goalReachedAfter,
    required this.progress,
  });

  final int currentAfter;
  final int familyAfter;
  final int goal;
  final bool goalReachedAfter;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final label = AppTypography.body.copyWith(fontSize: 17);
    final value = AppTypography.bodyStrong.copyWith(fontSize: 17);
    return AppCard(
      radius: 14,
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _AccountRow(
            leading: const _MiniCard(),
            title: Text('Conto corrente', style: label),
            value: Text(MoneyFormat.amount(currentAfter), style: value),
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 30,
            child: Row(
              children: [
                const Expanded(
                  child: Divider(
                    height: 1,
                    thickness: 1,
                    color: AppColors.outline,
                  ),
                ),
                Pressable(
                  onTap: () =>
                      UndefinedFlow.notify(context, 'Chevron tra i conti'),
                  borderRadius: BorderRadius.circular(15),
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.surface,
                      border: Border.all(color: AppColors.outline),
                    ),
                    child: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 20,
                      color: AppColors.outline,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          _AccountRow(
            leading: Container(
              width: 44,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: AppColors.textPrimary, width: 1.3),
              ),
              child: const LineIcon(LineIconType.piggy, size: 22),
            ),
            title: Text('Conto per famiglie', style: label),
            value: Text(MoneyFormat.amount(familyAfter), style: value),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: goalReachedAfter
                      ? AppColors.primary
                      : Colors.transparent,
                  border: Border.all(color: AppColors.primary, width: 1.6),
                ),
                child: goalReachedAfter
                    ? const Icon(
                        Icons.check_rounded,
                        size: 15,
                        color: Colors.white,
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Text(
                'Obiettivo: ${MoneyFormat.amount(goal)}',
                style: label.copyWith(color: AppColors.primary),
              ),
            ],
          ),
          const SizedBox(height: 10),
          GoalProgressBar(value: progress),
        ],
      ),
    );
  }
}

class _AccountRow extends StatelessWidget {
  const _AccountRow({
    required this.leading,
    required this.title,
    required this.value,
  });

  final Widget leading;
  final Widget title;
  final Widget value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(padding: const EdgeInsets.only(top: 2), child: leading),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [title, const SizedBox(height: 4), value],
          ),
        ),
      ],
    );
  }
}

/// Tiny balance-card thumbnail (7848).
class _MiniCard extends StatelessWidget {
  const _MiniCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 28,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        gradient: const LinearGradient(
          colors: [AppColors.cardGradientStart, AppColors.cardGradientEnd],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            left: 4,
            top: -6,
            child: BuckmeLogo(
              height: 38,
              color: AppColors.cardWatermark.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }
}
