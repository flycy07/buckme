import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/app_scope.dart';
import '../../core/routing/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/widgets/buttons.dart';
import '../profile/account_sheet.dart';
import '../../shared/widgets/buckme_logo.dart';
import '../../shared/widgets/profile_avatar.dart';
import '../../shared/widgets/surfaces.dart';

/// First launch: the owner picks a name and a photo, then the savings start
/// from zero.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final _name = TextEditingController();
  final _picker = ImagePicker();
  Uint8List? _photo;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final profile = AppScope.of(context).profile.profile;
    if (profile != null) {
      _name.text = profile.name;
      _photo = profile.photoBytes;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 720,
        maxHeight: 720,
        imageQuality: 85,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() => _photo = bytes);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Non riesco ad aprire le foto: puoi iniziare anche senza'),
        ));
    }
  }

  Future<void> _start() async {
    final deps = AppScope.of(context);
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    await deps.profile.save(_name.text, _photo);
    // Bind the savings to the new profile: from now on the money is stored
    // under this account.
    await deps.accounts.load(profileId: deps.profile.profile?.id ?? '');
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(AppRoutes.home);
  }

  /// Already has an account (new phone): sign in and keep the saved money.
  Future<void> _signIn() async {
    final deps = AppScope.of(context);
    await AccountSheet.show(context);
    if (!mounted) return;
    if (deps.cloud.signedIn && deps.profile.profile != null) {
      Navigator.of(context).pushReplacementNamed(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canStart = _name.text.trim().isNotEmpty;
    return Scaffold(
      body: PatternBackground(
        child: SafeArea(
          // The first screen fills the phone: logo on top, form at the bottom,
          // whatever the height of the device.
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight - 52),
                // One block, vertically centred: brand and title on top, then
                // photo, name and button right below it.
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(
                      child: BuckmeLogo(height: 46, color: AppColors.primary),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Crea il tuo account',
                      textAlign: TextAlign.center,
                      style: AppTypography.cardTitle.copyWith(fontSize: 26),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Il tuo risparmio parte da zero: il nome e la foto servono a '
                      'rendere il conto tuo.',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodySecondary,
                    ),
                    const SizedBox(height: 26),
                    Center(
                      child: ProfileAvatar(
                        name: _name.text,
                        photo: _photo,
                        size: 104,
                        showCameraBadge: true,
                        onTap: _pickPhoto,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Tocca il cerchio per scegliere una foto',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodySecondary.copyWith(fontSize: 13),
                    ),
                    const SizedBox(height: 18),
                    _NameField(controller: _name, onChanged: () => setState(() {})),
                    const SizedBox(height: 12),
                    AppButton.primary(
                      label: canStart ? 'Inizia' : 'Scrivi il tuo nome',
                      loading: _saving,
                      onTap: canStart ? _start : null,
                    ),
                    const SizedBox(height: 10),
                    AppButton(
                      label: 'Ho già un account',
                      onTap: _saving ? null : _signIn,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Senza account, nome e foto restano su questo telefono.',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodySecondary.copyWith(fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NameField extends StatelessWidget {
  const _NameField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: (_) => onChanged(),
      textCapitalization: TextCapitalization.words,
      textInputAction: TextInputAction.done,
      style: AppTypography.body.copyWith(fontSize: 17),
      cursorColor: AppColors.primary,
      decoration: InputDecoration(
        hintText: 'Come ti chiami?',
        hintStyle: AppTypography.bodySecondary,
        prefixIcon: const Icon(Icons.person_outline_rounded, color: AppColors.textSecondary),
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.buttonBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.buttonBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
        ),
      ),
    );
  }
}
