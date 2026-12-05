import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimens.dart';
import '../../core/theme/app_typography.dart';
import '../../data/models/models.dart';
import 'buckme_logo.dart';
import 'profile_avatar.dart';

/// Home header: logo on the left, the owner's photo on the right.
class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key, this.profile, this.onProfileTap});

  final Profile? profile;
  final VoidCallback? onProfileTap;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return _BarSurface(
      child: Padding(
        padding: EdgeInsets.only(top: top),
        child: SizedBox(
          height: AppDimens.headerHeight,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const BuckmeLogo(height: 27, color: AppColors.primary),
                const Spacer(),
                GestureDetector(
                  onTap: onProfileTap,
                  behavior: HitTestBehavior.opaque,
                  child: ProfileAvatar(
                    name: profile?.name ?? '',
                    photo: profile?.photoBytes,
                    size: AppDimens.avatarSize,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Detail screens bar: purple chevron + centred purple title.
class AppNavBar extends StatelessWidget {
  const AppNavBar({super.key, required this.title, this.onBack});

  final String title;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return _BarSurface(
      child: Padding(
        padding: EdgeInsets.only(top: top),
        child: SizedBox(
          height: AppDimens.navBarHeight,
          width: double.infinity,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Text(title, style: AppTypography.navTitle),
              Positioned(
                left: 4,
                top: 0,
                bottom: 0,
                child: IconButton(
                  onPressed: onBack ?? () => Navigator.of(context).maybePop(),
                  tooltip: 'Indietro',
                  icon: const Icon(Icons.arrow_back_ios_new_rounded,
                      size: 22, color: AppColors.primary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BarSurface extends StatelessWidget {
  const _BarSurface({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.header,
        border: Border(bottom: BorderSide(color: AppColors.divider)),
      ),
      child: child,
    );
  }
}
