import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/routing/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/app_date.dart';
import '../../core/utils/loan_link.dart';
import '../../core/utils/money_format.dart';
import '../../data/models/models.dart';
import '../../shared/widgets/buckme_logo.dart';
import '../../shared/widgets/buttons.dart';
import '../../shared/widgets/sheets.dart';
import '../../shared/widgets/surfaces.dart';

/// What the other person sees when they open a shared loan link.
///
/// With a BuckMe profile on the device the loan becomes a debt inside that
/// profile ("Devi restituire … a Luca"); without a profile it stays a read-only
/// card.
class LoanViewScreen extends StatefulWidget {
  const LoanViewScreen({super.key, required this.loan});

  final SharedLoan? loan;

  @override
  State<LoanViewScreen> createState() => _LoanViewScreenState();
}

class _LoanViewScreenState extends State<LoanViewScreen> {
  bool _started = false;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _register();
  }

  /// Records the debt once: opening the same link twice keeps one entry.
  Future<void> _register() async {
    final shared = widget.loan;
    final deps = AppScope.of(context);
    if (shared == null || !deps.profile.isSignedIn) return;
    final debt = shared.toDebt();
    await deps.ready;
    if (!mounted) return;
    await deps.accounts.receiveSharedDebt(
      id: debt.id,
      person: debt.person,
      amount: debt.amount,
      date: debt.date,
      note: debt.note,
    );
  }

  Future<void> _settle(Debt debt) async {
    final accounts = AppScope.of(context).accounts;
    setState(() => _saving = true);
    try {
      await accounts.settleDebt(debt);
      if (!mounted) return;
      await SuccessSheet.show(
        context,
        title: 'Debito saldato',
        message: '${MoneyFormat.amount(debt.amount)} restituiti a ${debt.person}',
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Nel risparmio non c\u2019è abbastanza: bucka prima la somma'),
        ));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _goHome() => Navigator.of(context).pushReplacementNamed(AppRoutes.home);

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final shared = widget.loan;
    final signedIn = deps.profile.isSignedIn;
    return Scaffold(
      body: PatternBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const BuckmeLogo(height: 34, color: AppColors.primary),
                  const SizedBox(height: 18),
                  if (shared == null)
                    const _InvalidLoan()
                  else if (signedIn)
                    ListenableBuilder(
                      listenable: deps.accounts,
                      builder: (context, _) {
                        final debts = deps.accounts.debts;
                        final index = debts.indexWhere((d) => d.id == shared.id);
                        final debt = index == -1 ? shared.toDebt() : debts[index];
                        return _MyDebtCard(
                          debt: debt,
                          saving: _saving,
                          onSettle: () => _settle(debt),
                        );
                      },
                    )
                  else
                    _SharedLoanCard(loan: shared),
                  const SizedBox(height: 18),
                  if (signedIn)
                    AppButton(
                      label: 'Torna al mio risparmio',
                      leading: const Icon(Icons.arrow_forward_rounded, size: 18),
                      onTap: _goHome,
                    )
                  else
                    AppButton(
                      label: 'Apri BuckMe',
                      leading: const Icon(Icons.arrow_forward_rounded, size: 18),
                      onTap: _goHome,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shown to someone who already has a profile: the loan is their debt.
class _MyDebtCard extends StatelessWidget {
  const _MyDebtCard({required this.debt, required this.onSettle, required this.saving});

  final Debt debt;
  final VoidCallback onSettle;
  final bool saving;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            debt.settled ? 'PRESTITO RESTITUITO' : 'DEVI RESTITUIRE',
            textAlign: TextAlign.center,
            style: AppTypography.bodySecondary.copyWith(fontSize: 12, letterSpacing: 1.2),
          ),
          const SizedBox(height: 8),
          Text(
            MoneyFormat.amount(debt.amount),
            textAlign: TextAlign.center,
            style: AppTypography.amountLarge,
          ),
          const SizedBox(height: 6),
          Text(
            'a ${debt.person}',
            textAlign: TextAlign.center,
            style: AppTypography.cardTitle.copyWith(fontSize: 18),
          ),
          const SizedBox(height: 6),
          Text(
            AppDate.long(debt.date),
            textAlign: TextAlign.center,
            style: AppTypography.bodySecondary,
          ),
          if (debt.note.isNotEmpty) ...[
            const SizedBox(height: 12),
            AppCard(
              radius: 12,
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Text('"${debt.note}"', style: AppTypography.bodySecondary),
            ),
          ],
          const SizedBox(height: 14),
          const Divider(height: 1, thickness: 1, color: AppColors.cardDivider),
          const SizedBox(height: 12),
          Text(
            debt.settled
                ? 'La somma è già uscita dal tuo risparmio: il prestito è chiuso.'
                : '${debt.person} ti ha prestato questa somma. Restituendola esce dal tuo '
                    'risparmio e il prestito si chiude.',
            style: AppTypography.bodySecondary.copyWith(fontSize: 14),
          ),
          if (!debt.settled) ...[
            const SizedBox(height: 14),
            AppButton.primary(
              label: 'Segna come restituito',
              loading: saving,
              onTap: onSettle,
            ),
          ],
        ],
      ),
    );
  }
}

/// Read-only card for someone without a profile on this device.
class _SharedLoanCard extends StatelessWidget {
  const _SharedLoanCard({required this.loan});

  final SharedLoan loan;

  @override
  Widget build(BuildContext context) {
    final from = loan.lender.isEmpty ? loan.person : loan.lender;
    return AppCard(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'PRESTITO CONDIVISO',
            textAlign: TextAlign.center,
            style: AppTypography.bodySecondary.copyWith(fontSize: 12, letterSpacing: 1.2),
          ),
          const SizedBox(height: 8),
          Text(
            MoneyFormat.amount(loan.amount),
            textAlign: TextAlign.center,
            style: AppTypography.amountLarge,
          ),
          const SizedBox(height: 6),
          Text(
            'da $from',
            textAlign: TextAlign.center,
            style: AppTypography.cardTitle.copyWith(fontSize: 18),
          ),
          const SizedBox(height: 6),
          Text(
            AppDate.long(loan.date),
            textAlign: TextAlign.center,
            style: AppTypography.bodySecondary,
          ),
          if (loan.note.isNotEmpty) ...[
            const SizedBox(height: 12),
            AppCard(
              radius: 12,
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Text('"${loan.note}"', style: AppTypography.bodySecondary),
            ),
          ],
          const SizedBox(height: 14),
          const Divider(height: 1, thickness: 1, color: AppColors.cardDivider),
          const SizedBox(height: 12),
          Text(
            'Crea il tuo profilo BuckMe e questo prestito compare tra le somme che '
            'devi restituire, con il tasto per segnarlo saldato.',
            style: AppTypography.bodySecondary.copyWith(fontSize: 14),
          ),
        ],
      ),
    );
  }
}

class _InvalidLoan extends StatelessWidget {
  const _InvalidLoan();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
      child: Column(
        children: [
          const Icon(Icons.link_off_rounded, size: 34, color: AppColors.textSecondary),
          const SizedBox(height: 10),
          Text('Link non valido', textAlign: TextAlign.center, style: AppTypography.cardTitle),
          const SizedBox(height: 4),
          Text(
            'Questo link non contiene un prestito leggibile: chiedi alla persona '
            'che te l\u2019ha mandato di copiarlo di nuovo.',
            textAlign: TextAlign.center,
            style: AppTypography.bodySecondary,
          ),
        ],
      ),
    );
  }
}
