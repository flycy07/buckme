import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/widgets/buttons.dart';
import '../../shared/widgets/sheets.dart';

enum _Mode { signIn, signUp, recover }

/// Sign in, create the account, or set a new password with the recovery code.
class AccountSheet extends StatefulWidget {
  const AccountSheet({super.key, this.create = false});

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

  late _Mode _mode = widget.create ? _Mode.signUp : _Mode.signIn;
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
    switch (_mode) {
      case _Mode.signIn:
        return _validEmail && _password.text.isNotEmpty;
      case _Mode.signUp:
        return _validEmail && _validPassword;
      case _Mode.recover:
        return _validEmail && _code.text.trim().isNotEmpty && _validPassword;
    }
  }

  Future<void> _send() async {
    FocusScope.of(context).unfocus();
    final cloud = AppScope.of(context).cloud;
    setState(() {
      _saving = true;
      _error = null;
    });
    final email = _email.text.trim();
    final password = _password.text;
    final outcome = switch (_mode) {
      _Mode.signIn => await cloud.signIn(email, password),
      _Mode.signUp => await cloud.signUp(email, password),
      _Mode.recover => await cloud.recover(email, _code.text.trim(), password),
    };
    if (!mounted) return;
    setState(() {
      _saving = false;
      _error = outcome.error;
      _recoveryCode = outcome.recoveryCode;
    });
    if (outcome.ok && outcome.recoveryCode == null) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Account collegato: ${outcome.user?.label}'),
        ));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_recoveryCode != null) return _recoveryView(_recoveryCode!);
    final title = switch (_mode) {
      _Mode.signIn => 'Accedi al tuo account',
      _Mode.signUp => 'Crea il tuo account',
      _Mode.recover => 'Nuova password',
    };
    final subtitle = switch (_mode) {
      _Mode.signIn => 'I soldi, i prestiti e i contatti tornano su questo telefono.',
      _Mode.signUp => 'I dati di questo telefono diventano il primo salvataggio del tuo account.',
      _Mode.recover => 'Scrivi l\u2019email, il codice di recupero e la nuova password.',
    };

    return ActionSheet(
      children: [
        Text(title, textAlign: TextAlign.center, style: AppTypography.navTitle),
        const SizedBox(height: 2),
        Text(subtitle, textAlign: TextAlign.center, style: AppTypography.bodySecondary),
        _Field(
          controller: _email,
          hint: 'La tua email',
          icon: Icons.mail_outline_rounded,
          keyboardType: TextInputType.emailAddress,
          onChanged: () => setState(() {}),
        ),
        if (_mode == _Mode.recover)
          _Field(
            controller: _code,
            hint: 'Codice di recupero',
            icon: Icons.key_rounded,
            capitalization: TextCapitalization.characters,
            onChanged: () => setState(() {}),
          ),
        _Field(
          controller: _password,
          hint: _mode == _Mode.recover ? 'Nuova password (min. 8)' : 'Password (min. 8)',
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
              : switch (_mode) {
                  _Mode.signIn => 'Accedi',
                  _Mode.signUp => 'Crea account',
                  _Mode.recover => 'Imposta la password',
                },
          onTap: _canSend ? _send : null,
        ),
        _Switcher(
          mode: _mode,
          onMode: (mode) => setState(() {
            _mode = mode;
            _error = null;
          }),
        ),
        AppButton(label: 'Chiudi', onTap: () => Navigator.of(context).pop()),
      ],
    );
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

class _Switcher extends StatelessWidget {
  const _Switcher({required this.mode, required this.onMode});

  final _Mode mode;
  final ValueChanged<_Mode> onMode;

  @override
  Widget build(BuildContext context) {
    final (label, next) = switch (mode) {
      _Mode.signIn => ('Non hai un account? Creane uno', _Mode.signUp),
      _Mode.signUp => ('Hai già un account? Accedi', _Mode.signIn),
      _Mode.recover => ('Te la ricordi? Accedi', _Mode.signIn),
    };
    return Column(
      children: [
        TextButton(onPressed: () => onMode(next), child: Text(label)),
        if (mode == _Mode.signIn)
          TextButton(
            onPressed: () => onMode(_Mode.recover),
            child: Text(
              'Password dimenticata?',
              style: AppTypography.bodySecondary.copyWith(fontSize: 13),
            ),
          ),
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
    this.capitalization = TextCapitalization.none,
  });

  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final VoidCallback onChanged;
  final TextInputType? keyboardType;
  final bool obscure;
  final TextCapitalization capitalization;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: (_) => onChanged(),
      keyboardType: keyboardType,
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
