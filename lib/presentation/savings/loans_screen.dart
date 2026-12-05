import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimens.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/app_date.dart';
import '../../core/utils/money_format.dart';
import '../../data/models/models.dart';
import '../../shared/widgets/bars.dart';
import '../../shared/widgets/buttons.dart';
import '../../shared/widgets/pressable.dart';
import '../../shared/widgets/sheets.dart';
import '../../shared/widgets/surfaces.dart';
import 'loan_share_sheet.dart';
import 'loan_sheet.dart';

/// Who owes me money, and which loans are already closed.
class LoansScreen extends StatelessWidget {
  const LoansScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final accounts = AppScope.of(context).accounts;
    return Scaffold(
      body: Column(
        children: [
          const AppNavBar(title: 'Prestiti'),
          Expanded(
            child: PatternBackground(
              child: ListenableBuilder(
                listenable: accounts,
                builder: (context, _) {
                  final active = accounts.activeLoans;
                  final closed = accounts.returnedLoans;
                  final owed = accounts.pendingDebts;
                  final contacts = accounts.loanContacts;
                  return ListView(
                    padding: EdgeInsets.fromLTRB(
                      AppDimens.screenPadding,
                      14,
                      AppDimens.screenPadding,
                      24 + MediaQuery.paddingOf(context).bottom,
                    ),
                    children: [
                      if (owed.isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.only(left: 2, bottom: 8),
                          child: Text(
                            'Da restituire · ${MoneyFormat.amount(accounts.oweTotal)}',
                            style: AppTypography.sectionLabel,
                          ),
                        ),
                        for (final debt in owed) ...[
                          _DebtCard(debt: debt, onSettle: () => _settleDebt(context, debt)),
                          const SizedBox(height: 10),
                        ],
                        const SizedBox(height: 4),
                      ],
                      if (active.isEmpty)
                        const _EmptyLoans()
                      else ...[
                        Padding(
                          padding: const EdgeInsets.only(left: 2, bottom: 8),
                          child: Text(
                            'In corso · ${MoneyFormat.amount(accounts.lentTotal)}',
                            style: AppTypography.sectionLabel,
                          ),
                        ),
                        for (final loan in active) ...[
                          _LoanCard(
                            loan: loan,
                            onShare: () => LoanShareSheet.show(context, loan),
                            onReturn: () => _markReturned(context, loan),
                          ),
                          const SizedBox(height: 10),
                        ],
                      ],
                      if (closed.isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(2, 14, 2, 8),
                          child: Text('Restituiti', style: AppTypography.sectionLabel),
                        ),
                        for (final loan in closed) ...[
                          _LoanCard(loan: loan),
                          const SizedBox(height: 10),
                        ],
                      ],
                      if (contacts.isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(2, 14, 2, 8),
                          child: Text('Contatti', style: AppTypography.sectionLabel),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(left: 2, bottom: 8),
                          child: Text(
                            'Chi ha già ricevuto soldi da te: tocca un nome per prestargli di nuovo.',
                            style: AppTypography.bodySecondary.copyWith(fontSize: 13),
                          ),
                        ),
                        for (final contact in contacts) ...[
                          _ContactTile(
                            contact: contact,
                            onTap: () => LoanSheet.show(context, person: contact.name),
                          ),
                          const SizedBox(height: 10),
                        ],
                      ],
                      const SizedBox(height: 4),
                      AppButton.primary(
                        label: 'Presta a qualcuno',
                        onTap: () => LoanSheet.show(context),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _settleDebt(BuildContext context, Debt debt) async {
    final accounts = AppScope.of(context).accounts;
    try {
      await accounts.settleDebt(debt);
      if (!context.mounted) return;
      await SuccessSheet.show(
        context,
        title: 'Debito saldato',
        message: '${MoneyFormat.amount(debt.amount)} restituiti a ${debt.person}',
      );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Nel risparmio non c\u2019è abbastanza: bucka prima la somma'),
        ));
    }
  }

  Future<void> _markReturned(BuildContext context, Loan loan) async {
    final accounts = AppScope.of(context).accounts;
    await accounts.markLoanReturned(loan);
    if (!context.mounted) return;
    await SuccessSheet.show(
      context,
      title: 'Prestito chiuso',
      message: '${MoneyFormat.amount(loan.amount)} di ${loan.person} tornati nel risparmio',
    );
  }
}

/// A loan someone else made to me: money I have to give back.
class _DebtCard extends StatelessWidget {
  const _DebtCard({required this.debt, required this.onSettle});

  final Debt debt;
  final VoidCallback onSettle;

  @override
  Widget build(BuildContext context) {
    final initial = debt.person.isEmpty ? '?' : debt.person[0].toUpperCase();
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary.withValues(alpha: 0.14),
                ),
                child: Text(initial, style: AppTypography.bodyStrong.copyWith(color: AppColors.primary)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Devi a ${debt.person}', style: AppTypography.bodyStrong),
                    Text(
                      'dal ${AppDate.medium(debt.date)}',
                      style: AppTypography.bodySecondary.copyWith(fontSize: 13),
                    ),
                    if (debt.overdue)
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text(
                          'Da ${debt.daysOld} giorni · ricordati di restituire',
                          style: AppTypography.bodySecondary.copyWith(
                            fontSize: 13,
                            color: AppColors.warning,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Text(
                MoneyFormat.amount(debt.amount),
                style: AppTypography.amount.copyWith(fontSize: 18, color: AppColors.primary),
              ),
            ],
          ),
          if (debt.note.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(debt.note, style: AppTypography.bodySecondary.copyWith(fontSize: 14)),
          ],
          const SizedBox(height: 12),
          OutlinePill(
            label: 'Restituito',
            icon: const Icon(Icons.check_rounded, size: 18),
            borderColor: AppColors.primary,
            onTap: onSettle,
          ),
        ],
      ),
    );
  }
}

/// Saved person: one tap lends to them again with the name already filled in.
class _ContactTile extends StatelessWidget {
  const _ContactTile({required this.contact, required this.onTap});

  final LoanContact contact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final times = contact.loansCount == 1 ? 'prestito' : 'prestiti';
    final detail = contact.hasPending
        ? '${contact.loansCount} $times · ${MoneyFormat.amount(contact.pendingTotal)} in corso'
        : '${contact.loansCount} $times · tutto restituito';
    return Pressable(
      onTap: onTap,
      semanticLabel: 'Presta di nuovo a ${contact.name}',
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary.withValues(alpha: 0.14),
              ),
              child: Text(
                contact.initial,
                style: AppTypography.bodyStrong.copyWith(color: AppColors.primary),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    contact.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyStrong,
                  ),
                  Text(
                    detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySecondary.copyWith(fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Row(
              children: [
                const Icon(Icons.add_rounded, size: 16, color: AppColors.primary),
                const SizedBox(width: 2),
                Text(
                  'Presta',
                  style: AppTypography.bodySecondary.copyWith(
                    fontSize: 13,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyLoans extends StatelessWidget {
  const _EmptyLoans();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
      child: Column(
        children: [
          const Icon(Icons.volunteer_activism_outlined, size: 34, color: AppColors.primary),
          const SizedBox(height: 10),
          Text('Nessun prestito in corso', textAlign: TextAlign.center, style: AppTypography.bodyStrong),
          const SizedBox(height: 4),
          Text(
            'Quando presti dei soldi a qualcuno, la somma esce dal risparmio e '
            'resta qui finché non te la ridanno.',
            textAlign: TextAlign.center,
            style: AppTypography.bodySecondary.copyWith(fontSize: 14),
          ),
        ],
      ),
    );
  }
}

class _LoanCard extends StatelessWidget {
  const _LoanCard({required this.loan, this.onShare, this.onReturn});

  final Loan loan;
  final VoidCallback? onShare;
  final VoidCallback? onReturn;

  @override
  Widget build(BuildContext context) {
    final initial = loan.person.isEmpty ? '?' : loan.person[0].toUpperCase();
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary.withValues(alpha: loan.returned ? 0.08 : 0.14),
                ),
                child: Text(
                  initial,
                  style: AppTypography.bodyStrong.copyWith(
                    color: loan.returned ? AppColors.textSecondary : AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(loan.person, style: AppTypography.bodyStrong),
                    Text(
                      'dal ${AppDate.medium(loan.date)}',
                      style: AppTypography.bodySecondary.copyWith(fontSize: 13),
                    ),
                  ],
                ),
              ),
              Text(
                MoneyFormat.amount(loan.amount),
                style: AppTypography.amount.copyWith(
                  fontSize: 18,
                  color: loan.returned ? AppColors.textSecondary : AppColors.primary,
                ),
              ),
            ],
          ),
          if (loan.note.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              loan.note,
              style: AppTypography.bodySecondary.copyWith(fontSize: 14),
            ),
          ],
          const SizedBox(height: 12),
          if (loan.returned)
            Row(
              children: [
                const Icon(Icons.check_circle_rounded, size: 18, color: AppColors.primary),
                const SizedBox(width: 6),
                Text('Restituito', style: AppTypography.bodySecondary.copyWith(fontSize: 14)),
              ],
            )
          else
            Row(
              children: [
                Expanded(
                  child: OutlinePill(
                    label: 'Condividi',
                    icon: const Icon(Icons.link_rounded, size: 18),
                    onTap: onShare,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinePill(
                    label: 'Restituito',
                    icon: const Icon(Icons.check_rounded, size: 18),
                    borderColor: AppColors.primary,
                    onTap: onReturn,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
