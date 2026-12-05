import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_scope.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/loan_link.dart';
import '../../core/utils/money_format.dart';
import '../../data/models/models.dart';
import '../../services/share_service.dart';
import '../../shared/widgets/buttons.dart';
import '../../shared/widgets/sheets.dart';
import '../../shared/widgets/surfaces.dart';

/// Shows the link that lets the borrower see the loan: it can be sent through
/// the phone's share sheet (WhatsApp, Messaggi, Mail…) or by email from BuckMe.
/// The loan stays saved in the app either way.
class LoanShareSheet extends StatefulWidget {
  const LoanShareSheet({super.key, required this.loan});

  final Loan loan;

  static Future<void> show(BuildContext context, Loan loan) =>
      showAppSheet<void>(context, builder: (_) => LoanShareSheet(loan: loan));

  @override
  State<LoanShareSheet> createState() => _LoanShareSheetState();
}

class _LoanShareSheetState extends State<LoanShareSheet> {
  final _email = TextEditingController();
  bool _emailOpen = false;
  bool _sending = false;
  String? _error;
  String? _sentTo;

  Loan get loan => widget.loan;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(behavior: SnackBarBehavior.floating, content: Text(message)));
  }

  Future<void> _copy(String link) async {
    try {
      await Clipboard.setData(ClipboardData(text: link));
      _toast('Link copiato: incollalo in un messaggio');
    } catch (_) {
      _toast('Copia il link a mano dal riquadro');
    }
  }

  Future<void> _send(String link) async {
    final text = loan.person.isEmpty
        ? 'Ti ho prestato ${MoneyFormat.amount(loan.amount)} su BuckMe. '
            'Apri il link: se hai BuckMe lo trovi nel tuo profilo.'
        : 'Ciao ${loan.person}, ti ho prestato ${MoneyFormat.amount(loan.amount)} '
            'su BuckMe. Apri il link: se hai BuckMe lo trovi nel tuo profilo.';
    final shared = await shareLink(title: 'Prestito BuckMe', text: '$text\n$link');
    // No share sheet (or dismissed): the link still has to reach the person.
    if (!shared) await _copy(link);
  }

  Future<void> _sendByEmail(String link) async {
    FocusScope.of(context).unfocus();
    final cloud = AppScope.of(context).cloud;
    final to = _email.text.trim();
    setState(() {
      _sending = true;
      _error = null;
    });
    final result = await cloud.sendLoanReceipt(
      to: to,
      person: loan.person,
      amount: loan.amount,
      link: link,
      note: loan.note,
    );
    if (!mounted) return;
    setState(() {
      _sending = false;
      _error = result.error;
      _sentTo = result.ok ? to : null;
    });
    if (result.ok) _toast('Ricevuta inviata a $to');
  }

  @override
  Widget build(BuildContext context) {
    final lender = AppScope.of(context).profile.name;
    final link = LoanLink.urlFor(loan, lender: lender);
    final canSendEmail = _email.text.contains('@') && _email.text.contains('.') && !_sending;

    return ActionSheet(
      children: [
        Center(
          child: Container(
            width: 52,
            height: 52,
            decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.primary),
            child: const Icon(Icons.check_rounded, color: Colors.white, size: 32),
          ),
        ),
        Text('Prestito segnato', textAlign: TextAlign.center, style: AppTypography.cardTitle),
        Text(
          '${MoneyFormat.amount(loan.amount)} a ${loan.person}',
          textAlign: TextAlign.center,
          style: AppTypography.bodySecondary,
        ),
        const SizedBox(height: 4),
        AppCard(
          radius: 12,
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: SelectableText(
            link,
            maxLines: 3,
            style: AppTypography.bodySecondary.copyWith(fontSize: 12),
          ),
        ),
        Text(
          'Mandalo a ${loan.person}: se ha BuckMe il prestito compare nel suo profilo '
          'come somma da restituire, altrimenti lo vede in sola lettura.',
          textAlign: TextAlign.center,
          style: AppTypography.bodySecondary.copyWith(fontSize: 14),
        ),
        AppButton.primary(
          label: 'Invia link',
          leading: const Icon(Icons.ios_share_rounded, size: 18, color: Colors.white),
          onTap: () => _send(link),
        ),
        if (!_emailOpen)
          AppButton(
            label: 'Invia per email',
            onTap: () => setState(() => _emailOpen = true),
          )
        else ...[
          TextField(
            controller: _email,
            onChanged: (_) => setState(() {}),
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            enableSuggestions: false,
            style: AppTypography.body,
            cursorColor: AppColors.primary,
            decoration: InputDecoration(
              hintText: 'Email di ${loan.person}',
              hintStyle: AppTypography.bodySecondary,
              prefixIcon: const Icon(Icons.mail_outline_rounded, color: AppColors.textSecondary),
              filled: true,
              fillColor: AppColors.surface,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.buttonBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.buttonBorder),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
              ),
            ),
          ),
          if (_error != null)
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: AppTypography.bodySecondary.copyWith(fontSize: 13, color: AppColors.warning),
            ),
          if (_sentTo != null)
            Text(
              'Ricevuta inviata a $_sentTo',
              textAlign: TextAlign.center,
              style: AppTypography.bodySecondary.copyWith(
                fontSize: 13,
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          AppButton.primary(
            label: _sending ? 'Invio\u2026' : 'Invia la ricevuta',
            onTap: canSendEmail ? () => _sendByEmail(link) : null,
          ),
        ],
        AppButton(
          label: 'Copia link',
          onTap: () => _copy(link),
        ),
        AppButton(label: 'Chiudi', onTap: () => Navigator.of(context).pop()),
      ],
    );
  }
}
