import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_scope.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/widgets/buttons.dart';
import '../../shared/widgets/sheets.dart';

enum _Step { codeEmail, codeCode, password, signup, recover }

/// Sign in with a code sent by email, or with the password.
class AccountSheet extends StatefulWidget {
  const AccountSheet({super.key, this.create = false});

  /// Opens straight on the "create a password account" form.
  final bool create;

  static Future<void> show(BuildContext context, {bool create = false}) =>
      showAppSheet<void>(context, builder: (_) => AccountSheet(create: create));

  @override
  State<AccountSheet> createState() => _AccountSheetState();
}

class _AccountSheetState extends State<AccountSheet> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();

  late _Step _step = widget.create ? _Step.signup : _Step.codeEmail;
  String? _sentTo;
  bool _showPassword = false;
  bool _saving = false;
  String? _error;
  String? _recoveryCode;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _code.dispose();
    super.dispose();
  }

  bool get _validEmail => RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(_email.text.trim());
  bool get _validPassword => _password.text.length >= 8;

  bool get _canSend {
    if (_saving) return false;
    switch (_step) {
      case _Step.codeEmail:
        return _validEmail;
      case _Step.codeCode:
        return _code.text.trim().length >= 6;
      case _Step.password:
        return _validEmail && _password.text.isNotEmpty;
      case _Step.signup:
        return _validEmail && _validPassword;
      case _Step.recover:
        return _validEmail && _code.text.trim().isNotEmpty && _validPassword;
    }
  }

  Future<void> _askCode() async {
    FocusScope.of(context).unfocus();
    final cloud = AppScope.of(context).cloud;
    setState(() {
      _saving = true;
      _error = null;
    });
    final email = _email.text.trim();
    final result = await cloud.requestCode(email);
    if (!mounted) return;
    setState(() {
      _saving = false;
      _error = result.error;
      if (result.ok) {
        _sentTo = email;
        _step = _Step.codeCode;
        _code.clear();
      }
    });
  }

  Future<void> _enterWithCode() async {
    FocusScope.of(context).unfocus();
    final cloud = AppScope.of(context).cloud;
    setState(() {
      _saving = true;
      _error = null;
    });
    final outcome = await cloud.verifyCode(_sentTo ?? _email.text.trim(), _code.text.trim());
    if (!mounted) return;
    setState(() {
      _saving = false;
      _error = outcome.error;
    });
    if (outcome.ok) _done('Account collegato: ${outcome.user?.label}');
  }

  Future<void> _sendWithPassword() async {
    FocusScope.of(context).unfocus();
    final cloud = AppScope.of(context).cloud;
    setState(() {
      _saving = true;
      _error = null;
    });
    final email = _email.text.trim();
    final password = _password.text;
    final outcome = switch (_step) {
      _Step.signup => await cloud.signUp(email, password),
      _Step.recover => await cloud.recover(email, _code.text.trim(), password),
      _ => await cloud.signIn(email, password),
    };
    if (!mounted) return;
    setState(() {
      _saving = false;
      _error = outcome.error;
      _recoveryCode = outcome.recoveryCode;
    });
    if (outcome.ok && outcome.recoveryCode == null) {
      _done('Account collegato: ${outcome.user?.label}');
    }
  }

  void _done(String message) {
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(behavior: SnackBarBehavior.floating, content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    if (_recoveryCode != null) return _recoveryView(_recoveryCode!);

    final (title, subtitle) = switch (_step) {
      _Step.codeEmail => (
          'Accedi a BuckMe',
          'Ti mandiamo un codice via email: niente password da ricordare.',
        ),
      _Step.codeCode => (
          'Inserisci il codice',
          'L\u2019abbiamo mandato a ${_sentTo ?? 'la tua email'}. Vale 10 minuti.',
        ),
      _Step.password => (
          'Accedi con la password',
          'I soldi, i prestiti e i contatti tornano su questo telefono.',
        ),
      _Step.signup => (
          'Crea un account con password',
          'I dati di questo telefono diventano il primo salvataggio del tuo account.',
        ),
      _Step.recover => (
          'Nuova password',
          'Scrivi l\u2019email, il codice di recupero e la nuova password.',
        ),
    };

    return ActionSheet(
      children: [
        Text(title, textAlign: TextAlign.center, style: AppTypography.navTitle),
        const SizedBox(height: 2),
        Text(subtitle, textAlign: TextAlign.center, style: AppTypography.bodySecondary),
        if (_step != _Step.codeCode)
          _Field(
            controller: _email,
            hint: 'La tua email',
            icon: Icons.mail_outline_rounded,
            keyboardType: TextInputType.emailAddress,
            onChanged: () => setState(() {}),
          ),
        if (_step == _Step.codeCode)
          _Field(
            controller: _code,
            hint: 'Codice di 6 cifre',
            icon: Icons.pin_outlined,
            keyboardType: TextInputType.number,
            formatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
            onChanged: () => setState(() {}),
          ),
        if (_step == _Step.recover)
          _Field(
            controller: _code,
            hint: 'Codice di recupero',
            icon: Icons.key_rounded,
            capitalization: TextCapitalization.characters,
            onChanged: () => setState(() {}),
          ),
        if (_step == _Step.password || _step == _Step.signup || _step == _Step.recover) ...[
          _Field(
            controller: _password,
            hint: _step == _Step.recover ? 'Nuova password (min. 8)' : 'Password (min. 8)',
            icon: Icons.lock_outline_rounded,
            obscure: !_showPassword,
            onChanged: () => setState(() {}),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => setState(() => _showPassword = !_showPassword),
              child: Text(
                _showPassword ? 'Nascondi la password' : 'Mostra la password',
                style: AppTypography.bodySecondary.copyWith(fontSize: 13, color: AppColors.primary),
              ),
            ),
          ),
        ],
        if (_error != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              _error!,
              textAlign: TextAlign.center,
              style: AppTypography.bodySecondary.copyWith(fontSize: 13, color: AppColors.warning),
            ),
          ),
        AppButton.primary(
          label: _saving
              ? 'Un attimo\u2026'
              : switch (_step) {
                  _Step.codeEmail => 'Mandami il codice',
                  _Step.codeCode => 'Entra',
                  _Step.password => 'Accedi',
                  _Step.signup => 'Crea account',
                  _Step.recover => 'Imposta la password',
                },
          onTap: !_canSend
              ? null
              : switch (_step) {
                  _Step.codeEmail => _askCode,
                  _Step.codeCode => _enterWithCode,
                  _ => _sendWithPassword,
                },
        ),
        ..._links(context),
        AppButton(label: 'Chiudi', onTap: () => Navigator.of(context).pop()),
      ],
    );
  }

  List<Widget> _links(BuildContext context) {
    final link = TextStyle(fontSize: 13, color: AppColors.primary, fontWeight: FontWeight.w600);
    Widget go(String label, _Step step) => TextButton(
          onPressed: _saving
              ? null
              : () => setState(() {
                    _step = step;
                    _error = null;
                    _code.clear();
                  }),
          child: Text(label, style: link),
        );

    return switch (_step) {
      _Step.codeEmail => [go('Uso la password', _Step.password)],
      _Step.codeCode => [
          TextButton(
            onPressed: _saving
                ? null
                : () {
                    setState(() {
                      _step = _Step.codeEmail;
                      _error = null;
                    });
                  },
            child: Text('Cambia email o rimanda il codice', style: link),
          ),
        ],
      _Step.password => [go('Preferisco il codice via email', _Step.codeEmail)],
      _Step.signup => [go('Ho già un account', _Step.password)],
      _Step.recover => [go('Torna all\u2019accesso', _Step.password)],
    };
  }

  Widget _recoveryView(String code) {
    return ActionSheet(
      children: [
        Text('Account pronto', textAlign: TextAlign.center, style: AppTypography.navTitle),
        const SizedBox(height: 6),
        Text(
          'Il tuo codice di recupero. Scrivilo da parte: serve per rientrare se dimentichi la password.',
          textAlign: TextAlign.center,
          style: AppTypography.bodySecondary,
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.primary),
          ),
          child: Text(
            code,
            textAlign: TextAlign.center,
            style: AppTypography.amount.copyWith(fontSize: 22, letterSpacing: 2),
          ),
        ),
        AppButton.primary(label: 'Fatto', onTap: () => Navigator.of(context).pop()),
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
    this.obscure = false,
    this.formatters,
    this.capitalization = TextCapitalization.none,
  });

  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final VoidCallback onChanged;
  final TextInputType? keyboardType;
  final bool obscure;
  final List<TextInputFormatter>? formatters;
  final TextCapitalization capitalization;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: (_) => onChanged(),
      keyboardType: keyboardType,
      inputFormatters: formatters,
      obscureText: obscure,
      textCapitalization: capitalization,
      autocorrect: false,
      enableSuggestions: false,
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
