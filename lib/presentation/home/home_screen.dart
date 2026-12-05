import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_scope.dart';
import '../../core/routing/app_router.dart';
import '../../core/theme/app_dimens.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/money_format.dart';
import '../../data/models/models.dart';
import '../../shared/widgets/balance_card.dart';
import '../../shared/widgets/bars.dart';
import '../../shared/widgets/surfaces.dart';
import '../profile/profile_sheet.dart';
import '../savings/loan_sheet.dart';
import 'widgets/faq_tile.dart';
import 'widgets/family_savings_card.dart';
import 'widgets/loans_card.dart';

/// Home: the owner's savings, the goal progress and what is lent out.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with RouteAware {
  /// Incremented when Home becomes visible again → the mascot replays.
  int _mascotPlay = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null) appRouteObserver.subscribe(this, route);
  }

  @override
  void dispose() {
    appRouteObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  void didPopNext() => setState(() => _mascotPlay++);

  void _openSavings() => Navigator.of(context).pushNamed(AppRoutes.savings);

  void _openLoans() => Navigator.of(context).pushNamed(AppRoutes.loans);

  void _openFaq(FaqItem item) {
    if (item.kind == FaqKind.video) {
      Navigator.of(context).pushNamed(AppRoutes.video);
    } else {
      Navigator.of(context).pushNamed(AppRoutes.faq, arguments: item);
    }
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final accounts = deps.accounts;
    final content = deps.content;
    final profile = deps.profile;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.lightOverlay,
      child: Scaffold(
        body: Column(
          children: [
            ListenableBuilder(
              listenable: profile,
              builder: (context, _) => HomeHeader(
                profile: profile.profile,
                onProfileTap: () => ProfileSheet.show(context),
              ),
            ),
            Expanded(
              child: PatternBackground(
                child: Scrollbar(
                  child: ListenableBuilder(
                    listenable: Listenable.merge([accounts, content, profile]),
                    builder: (context, _) {
                      final savings = accounts.savings;
                      final name = profile.name;
                      return ListView(
                        padding: EdgeInsets.fromLTRB(
                          AppDimens.screenPadding,
                          12,
                          AppDimens.screenPadding,
                          24 + MediaQuery.paddingOf(context).bottom,
                        ),
                        children: [
                          BalanceCard(
                            amount: savings == null ? '' : MoneyFormat.amount(savings.balance),
                            pillLabel:
                                name.isEmpty ? 'Il mio risparmio' : 'Risparmio di $name',
                            onTap: _openSavings,
                          ),
                          const SizedBox(height: AppDimens.cardGap),
                          SavingsCard(
                            account: savings,
                            playToken: _mascotPlay,
                            onTap: _openSavings,
                          ),
                          const SizedBox(height: AppDimens.cardGap),
                          LoansCard(
                            loans: accounts.activeLoans,
                            owed: accounts.pendingDebts,
                            onOpen: _openLoans,
                            onLend: () => LoanSheet.show(context),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(4, 16, 4, 10),
                            child: Text('Domande frequenti', style: AppTypography.sectionLabel),
                          ),
                          for (final item in content.faqs) ...[
                            FaqTile(label: item.question, onTap: () => _openFaq(item)),
                            const SizedBox(height: 8),
                          ],
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
