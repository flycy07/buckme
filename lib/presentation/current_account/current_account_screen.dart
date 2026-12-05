import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/routing/app_router.dart';
import '../../core/theme/app_dimens.dart';
import '../../core/utils/money_format.dart';
import '../../shared/widgets/balance_card.dart';
import '../../shared/widgets/bars.dart';
import '../../shared/widgets/buttons.dart';
import '../../shared/widgets/surfaces.dart';

/// Conto corrente (7735).
class CurrentAccountScreen extends StatelessWidget {
  const CurrentAccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final accounts = AppScope.of(context).accounts;
    return Scaffold(
      body: Column(
        children: [
          const AppNavBar(title: 'Conto corrente'),
          Expanded(
            child: PatternBackground(
              child: Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                        AppDimens.screenPadding, 14, AppDimens.screenPadding, 0),
                    child: ListenableBuilder(
                      listenable: accounts,
                      builder: (context, _) {
                        final c = accounts.current;
                        return BalanceCard(
                          amount: c == null ? '' : MoneyFormat.amount(c.balance),
                          pillLabel: c == null ? '' : 'Limite: ${MoneyFormat.amount(c.limit)}',
                        );
                      },
                    ),
                  ),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: ActionSheet(
                      children: [
                        AppButton.primary(
                          label: 'Paga qualcuno',
                          onTap: () => Navigator.of(context).pushNamed(AppRoutes.pay),
                        ),
                        AppButton(
                          label: "Buckati 'sti soldi",
                          onTap: () => Navigator.of(context).pushNamed(AppRoutes.transfer),
                        ),
                        AppButton(
                          label: 'Vedi transazioni',
                          onTap: () => Navigator.of(context).pushNamed(AppRoutes.transactions),
                        ),
                      ],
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
