import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/routing/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimens.dart';
import '../../core/theme/app_typography.dart';
import '../../data/mock/mock_data.dart';
import '../../data/models/models.dart';
import '../../shared/widgets/avatar.dart';
import '../../shared/widgets/bars.dart';
import '../../shared/widgets/pressable.dart';
import '../../shared/widgets/surfaces.dart';

/// Paga qualcuno (assets/paga qualcuno.jpeg): "Suggeriti" header as in the
/// reference, completed with suggested contacts and the full contact list.
class PayScreen extends StatefulWidget {
  const PayScreen({super.key});

  @override
  State<PayScreen> createState() => _PayScreenState();
}

class _PayScreenState extends State<PayScreen> {
  String _query = '';

  void _open(Contact c) => Navigator.of(context).pushNamed(AppRoutes.payAmount, arguments: c);

  @override
  Widget build(BuildContext context) {
    final accounts = AppScope.of(context).accounts;
    return Scaffold(
      body: Column(
        children: [
          const AppNavBar(title: 'Paga qualcuno'),
          Expanded(
            child: PatternBackground(
              child: ListenableBuilder(
                listenable: accounts,
                builder: (context, _) {
                  final all = accounts.contacts;
                  final suggested = [
                    for (final id in MockData.suggestedContactIds)
                      ...all.where((c) => c.id == id),
                  ];
                  final q = _query.trim().toLowerCase();
                  final filtered = q.isEmpty
                      ? all
                      : all
                          .where((c) =>
                              c.name.toLowerCase().contains(q) || c.handle.toLowerCase().contains(q))
                          .toList();
                  return ListView(
                    padding: EdgeInsets.fromLTRB(
                      AppDimens.screenPadding,
                      16,
                      AppDimens.screenPadding,
                      24 + MediaQuery.paddingOf(context).bottom,
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: Row(
                          children: [
                            const _SuggestedIcon(size: 26),
                            const SizedBox(width: 10),
                            Text('Suggeriti', style: AppTypography.body.copyWith(fontSize: 18)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 96,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: suggested.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 10),
                          itemBuilder: (context, i) =>
                              _SuggestedTile(contact: suggested[i], onTap: () => _open(suggested[i])),
                        ),
                      ),
                      const SizedBox(height: 18),
                      _SearchField(onChanged: (v) => setState(() => _query = v)),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 18, 4, 10),
                        child: Text('Tutti i contatti', style: AppTypography.sectionLabel),
                      ),
                      for (final c in filtered) ...[
                        _ContactRow(contact: c, onTap: () => _open(c)),
                        const SizedBox(height: 8),
                      ],
                      if (filtered.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          child: Text(
                            'Nessun contatto trovato',
                            textAlign: TextAlign.center,
                            style: AppTypography.bodySecondary,
                          ),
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
}

class _SuggestedTile extends StatelessWidget {
  const _SuggestedTile({required this.contact, required this.onTap});

  final Contact contact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(14));
    return Pressable(
      onTap: onTap,
      borderRadius: radius,
      semanticLabel: 'Paga ${contact.name}',
      child: Container(
        width: 78,
        decoration: const BoxDecoration(color: AppColors.surfaceTranslucent, borderRadius: radius),
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            MemberAvatar(member: contact.asMember, size: 46),
            const SizedBox(height: 8),
            Text(contact.name, style: AppTypography.body.copyWith(fontSize: 14)),
          ],
        ),
      ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow({required this.contact, required this.onTap});

  final Contact contact;
  final VoidCallback onTap;

  static const _radius = BorderRadius.all(Radius.circular(14));

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      borderRadius: _radius,
      semanticLabel: 'Paga ${contact.name}',
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
        decoration: const BoxDecoration(color: AppColors.surfaceTranslucent, borderRadius: _radius),
        child: Row(
          children: [
            MemberAvatar(member: contact.asMember, size: 38),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(contact.name, style: AppTypography.bodyStrong),
                  const SizedBox(height: 2),
                  Text(contact.handle, style: AppTypography.bodySecondary.copyWith(fontSize: 14)),
                ],
              ),
            ),
            if (contact.member != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                margin: const EdgeInsets.only(right: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.5)),
                ),
                child: Text(
                  'Famiglia',
                  style: AppTypography.bodySecondary.copyWith(fontSize: 12, color: AppColors.primary),
                ),
              ),
            const Icon(Icons.chevron_right_rounded, size: 28, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.onChanged});

  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: onChanged,
      style: AppTypography.body,
      cursorColor: AppColors.primary,
      decoration: InputDecoration(
        hintText: 'Cerca nome o @utente',
        hintStyle: AppTypography.bodySecondary,
        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textSecondary),
        filled: true,
        fillColor: AppColors.surfaceTranslucent,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimens.radiusPill),
          borderSide: const BorderSide(color: AppColors.buttonBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimens.radiusPill),
          borderSide: const BorderSide(color: AppColors.buttonBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimens.radiusPill),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
        ),
      ),
    );
  }
}

/// Blue → violet → pink disc with a white six-petal asterisk (reference icon).
class _SuggestedIcon extends StatelessWidget {
  const _SuggestedIcon({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _SuggestedIconPainter());
}

class _SuggestedIconPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final c = Offset(r, r);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = const SweepGradient(
          colors: [Color(0xFF3D8BF2), Color(0xFF7B4DE8), Color(0xFFE158B0), Color(0xFF3D8BF2)],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    final petal = Paint()
      ..color = Colors.white
      ..strokeWidth = r * 0.26
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 6; i++) {
      final a = i * math.pi / 3 - math.pi / 2;
      final d = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c + d * (r * 0.18), c + d * (r * 0.56), petal);
    }
  }

  @override
  bool shouldRepaint(_SuggestedIconPainter oldDelegate) => false;
}
