import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_scope.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/money_format.dart';
import '../../data/models/models.dart';
import '../../shared/widgets/buttons.dart';
import '../../shared/widgets/sheets.dart';
import 'loan_share_sheet.dart';

/// Records money lent to someone: it leaves the savings balance and stays
/// linked to that person until it comes back.
class LoanSheet extends StatefulWidget {
  const LoanSheet({super.key, this.person = ''});

  /// Name already filled in, when lending again to a saved contact.
  final String person;

  /// Opens the form, then offers the link to send to the borrower.
  static Future<void> show(BuildContext context, {String person = ''}) async {
    final loan = await showAppSheet<Loan>(
      context,
      builder: (_) => LoanSheet(person: person),
    );
    if (loan == null || !context.mounted) return;
    await LoanShareSheet.show(context, loan);
  }

  @override
  State<LoanSheet> createState() => _LoanSheetState();
}

class _LoanSheetState extends State<LoanSheet> {
  late final _person = TextEditingController(text: widget.person);
  final _amount = TextEditingController(text: '50');
  final _note = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _person.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  int get _value => int.tryParse(_amount.text) ?? 0;

  Future<void> _confirm(int balance) async {
    final accounts = AppScope.of(context).accounts;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    await accounts.lend(_person.text.trim(), _value, note: _note.text.trim());
    if (!mounted) return;
    setState(() => _saving = false);
    final loan = accounts.loans.isNotEmpty ? accounts.loans.first : null;
    Navigator.of(context).pop(loan);
  }

  @override
  Widget build(BuildContext context) {
    final accounts = AppScope.of(context).accounts;
    final balance = accounts.balance;
    final valid = _person.text.trim().isNotEmpty && _value > 0 && _value <= balance;
    final label = _value > balance
        ? 'Saldo insufficiente'
        : _person.text.trim().isEmpty
            ? 'Scrivi a chi lo presti'
            : _value <= 0
                ? 'Inserisci un importo'
                : 'Presta ${MoneyFormat.amount(_value)}';

    return ActionSheet(
      children: [
        Text('Presta a qualcuno', textAlign: TextAlign.center, style: AppTypography.navTitle),
        const SizedBox(height: 2),
        Text(
          'La somma esce dal risparmio e resta segnata tra i prestiti.',
          textAlign: TextAlign.center,
          style: AppTypography.bodySecondary,
        ),
        _Field(
          controller: _person,
          hint: 'A chi lo presti?',
          icon: Icons.person_outline_rounded,
          capitalization: TextCapitalization.words,
          onChanged: () => setState(() {}),
        ),
        _Field(
          controller: _amount,
          hint: 'Quanto?',
          icon: Icons.payments_outlined,
          keyboardType: TextInputType.number,
          formatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ],
          onChanged: () => setState(() {}),
        ),
        _Field(
          controller: _note,
          hint: 'Nota (facoltativa)',
          icon: Icons.edit_note_rounded,
          onChanged: () => setState(() {}),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            'Risparmio disponibile: ${MoneyFormat.amount(balance)}',
            style: AppTypography.bodySecondary,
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

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.hint,
    required this.icon,
    required this.onChanged,
    this.keyboardType,
    this.formatters,
    this.capitalization = TextCapitalization.none,
  });

  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final VoidCallback onChanged;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? formatters;
  final TextCapitalization capitalization;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: (_) => onChanged(),
      keyboardType: keyboardType,
      inputFormatters: formatters,
      textCapitalization: capitalization,
      style: AppTypography.body,
      cursorColor: AppColors.primary,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: AppTypography.bodySecondary,
        prefixIcon: Icon(icon, color: AppColors.textSecondary),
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
    );
  }
}
