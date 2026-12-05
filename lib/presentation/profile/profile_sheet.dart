import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/app_scope.dart';
import '../../core/routing/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/widgets/buttons.dart';
import '../../shared/widgets/profile_avatar.dart';
import '../../shared/widgets/sheets.dart';
import 'account_sheet.dart';

/// Edit the profile shown in the Home header.
/// Sign in once and the money follows the account on every phone.
class _AccountSection extends StatelessWidget {
  const _AccountSection();

  @override
  Widget build(BuildContext context) {
    final cloud = AppScope.of(context).cloud;
    return ListenableBuilder(
      listenable: cloud,
      builder: (context, _) {
        final signedIn = cloud.signedIn;
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.buttonBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    signedIn ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
                    size: 20,
                    color: signedIn ? AppColors.primary : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      signedIn ? 'Account collegato' : 'Solo su questo telefono',
                      style: AppTypography.bodyStrong.copyWith(fontSize: 15),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                signedIn
                    ? 'Connesso come ${cloud.user?.label}. Soldi, prestiti e contatti si ritrovano anche su un altro telefono.'
                    : 'Con un account (basta la tua email) i tuoi soldi restano salvati anche se cambi telefono.',
                style: AppTypography.bodySecondary.copyWith(fontSize: 13),
              ),
              if (cloud.error != null) ...[
                const SizedBox(height: 6),
                Text(
                  cloud.error!,
                  style: AppTypography.bodySecondary.copyWith(fontSize: 13, color: AppColors.warning),
                ),
              ],
              const SizedBox(height: 10),
              if (signedIn)
                AppButton(
                  label: 'Esci dall\u2019account',
                  onTap: cloud.busy ? null : cloud.signOut,
                )
              else ...[
                AppButton.primary(
                  label: 'Accedi',
                  onTap: cloud.busy ? null : () => AccountSheet.show(context),
                ),
                const SizedBox(height: 8),
                AppButton(
                  label: 'Crea un account',
                  onTap: cloud.busy ? null : () => AccountSheet.show(context, create: true),
                ),
              ],
              const SizedBox(height: 10),
              const Divider(height: 1),
              const SizedBox(height: 6),
              const _WipeButton(),
            ],
          ),
        );
      },
    );
  }
}

/// Deletes this phone's money, loans and profile, then starts over.
class _WipeButton extends StatefulWidget {
  const _WipeButton();

  @override
  State<_WipeButton> createState() => _WipeButtonState();
}

class _WipeButtonState extends State<_WipeButton> {
  bool _busy = false;

  Future<void> _confirm() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Azzerare tutto?'),
        content: const Text(
          'Da questo telefono spariscono soldi, prestiti, contatti e profilo, e l\u2019account viene scollegato. Non si torna indietro.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annulla'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Azzera'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    await AppScope.of(context).wipeLocal();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.welcome, (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: _busy ? null : _confirm,
      style: TextButton.styleFrom(foregroundColor: AppColors.warning),
      child: Text(
        _busy ? 'Azzero\u2026' : 'Azzera tutto',
        style: AppTypography.bodyStrong.copyWith(fontSize: 14, color: AppColors.warning),
      ),
    );
  }
}

class ProfileSheet extends StatefulWidget {
  const ProfileSheet({super.key});

  static Future<void> show(BuildContext context) =>
      showAppSheet<void>(context, builder: (_) => const ProfileSheet());

  @override
  State<ProfileSheet> createState() => _ProfileSheetState();
}

class _ProfileSheetState extends State<ProfileSheet> {
  final _picker = ImagePicker();
  late final TextEditingController _name;
  Uint8List? _photo;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final profile = AppScope.of(context).profile.profile;
    _name = TextEditingController(text: profile?.name ?? '');
    _photo = profile?.photoBytes;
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
          content: Text('Non riesco ad aprire le foto'),
        ));
    }
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    await AppScope.of(context).profile.save(_name.text, _photo);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final canSave = _name.text.trim().isNotEmpty;
    return ActionSheet(
      children: [
        Text('Il tuo profilo', textAlign: TextAlign.center, style: AppTypography.navTitle),
        const SizedBox(height: 2),
        Center(
          child: ProfileAvatar(
            name: _name.text,
            photo: _photo,
            size: 88,
            showCameraBadge: true,
            onTap: _pickPhoto,
          ),
        ),
        TextField(
          controller: _name,
          onChanged: (_) => setState(() {}),
          textCapitalization: TextCapitalization.words,
          style: AppTypography.body.copyWith(fontSize: 17),
          cursorColor: AppColors.primary,
          decoration: InputDecoration(
            hintText: 'Il tuo nome',
            hintStyle: AppTypography.bodySecondary,
            prefixIcon: const Icon(Icons.person_outline_rounded, color: AppColors.textSecondary),
            filled: true,
            fillColor: AppColors.surface,
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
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
        AppButton.primary(
          label: 'Salva',
          loading: _saving,
          onTap: canSave ? _save : null,
        ),
        AppButton(label: 'Annulla', onTap: () => Navigator.of(context).pop()),
        const _AccountSection(),
      ],
    );
  }
}
