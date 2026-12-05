import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimens.dart';
import '../../data/models/models.dart';

/// Circular member avatar. Uses the memoji PNG when present in
/// `assets/images/avatars/`, otherwise a neutral painted placeholder.
class MemberAvatar extends StatelessWidget {
  const MemberAvatar({super.key, required this.member, this.size = AppDimens.avatarSize});

  final FamilyMember member;
  final double size;

  static const _palette = [
    Color(0xFFB9A4F0),
    Color(0xFF8FC9E8),
    Color(0xFFF2B98B),
    Color(0xFF9ED7B4),
    Color(0xFFE7A6D8),
  ];

  bool get _isFamily => member.avatarAsset != null;

  Color get _background {
    if (member.id == 'lucia') return AppColors.avatarLucia;
    if (member.id == 'jason') return AppColors.avatarJason;
    return _palette[member.id.codeUnits.fold(7, (a, b) => (a * 31 + b) & 0x7fffffff) % _palette.length];
  }

  @override
  Widget build(BuildContext context) {
    final placeholder = _isFamily
        ? CustomPaint(painter: _SilhouettePainter(_background), size: Size.square(size))
        : Center(
            child: Text(
              member.name.isEmpty ? '?' : member.name[0].toUpperCase(),
              style: TextStyle(
                color: Colors.white,
                fontSize: size * 0.42,
                fontWeight: FontWeight.w700,
                height: 1,
              ),
            ),
          );
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: _background,
        border: Border.all(color: Colors.white, width: size > 30 ? 2 : 1.2),
      ),
      clipBehavior: Clip.antiAlias,
      child: member.avatarAsset == null
          ? placeholder
          : Image.asset(
              member.avatarAsset!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => placeholder,
            ),
    );
  }
}

class AvatarStack extends StatelessWidget {
  const AvatarStack({super.key, required this.members, this.size = AppDimens.avatarSize});

  final List<FamilyMember> members;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (members.isEmpty) return SizedBox(width: size, height: size);
    final step = size - AppDimens.avatarOverlap;
    return SizedBox(
      width: size + step * (members.length - 1),
      height: size,
      child: Stack(
        children: [
          for (var i = 0; i < members.length; i++)
            Positioned(left: step * i, child: MemberAvatar(member: members[i], size: size)),
        ],
      ),
    );
  }
}

class _SilhouettePainter extends CustomPainter {
  _SilhouettePainter(this.background);

  final Color background;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final paint = Paint()..color = Color.lerp(background, Colors.white, 0.55)!;
    canvas.drawCircle(Offset(w * 0.5, w * 0.4), w * 0.19, paint);
    canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.5, w * 0.98), width: w * 0.72, height: w * 0.62), paint);
  }

  @override
  bool shouldRepaint(_SilhouettePainter old) => old.background != background;
}
