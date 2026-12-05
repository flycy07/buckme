import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import 'pressable.dart';

/// Photo of the owner, with the name's initial as a fallback.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.name,
    this.photo,
    this.size = 36,
    this.onTap,
    this.showCameraBadge = false,
  });

  final String name;
  final Uint8List? photo;
  final double size;
  final VoidCallback? onTap;
  final bool showCameraBadge;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty ? '?' : name.trim().substring(0, 1).toUpperCase();
    final hasPhoto = photo != null && photo!.isNotEmpty;
    final circle = Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.primary.withValues(alpha: 0.14),
        border: Border.all(color: Colors.white, width: size > 60 ? 3 : 2),
      ),
      child: hasPhoto
          ? Image.memory(photo!, fit: BoxFit.cover, gaplessPlayback: true)
          : Center(
              child: Text(
                initial,
                style: AppTypography.bodyStrong.copyWith(
                  color: AppColors.primary,
                  fontSize: size * (size > 60 ? 0.38 : 0.44),
                ),
              ),
            ),
    );

    final content = showCameraBadge
        ? Stack(
            clipBehavior: Clip.none,
            children: [
              circle,
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: size * 0.34,
                  height: size * 0.34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.primary,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: Icon(
                    Icons.photo_camera_rounded,
                    size: size * 0.18,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          )
        : circle;

    if (onTap == null) return content;
    return Pressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(size),
      semanticLabel: showCameraBadge ? 'Scegli una foto' : 'Profilo',
      child: content,
    );
  }
}
