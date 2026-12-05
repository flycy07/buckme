import 'package:flutter/widgets.dart';

/// Spacing, radii and sizes (dp) shared by every screen.
abstract final class AppDimens {
  static const screenPadding = 14.0;
  static const cardGap = 10.0;
  static const cardPadding = 12.0;

  static const radiusCard = 18.0;
  static const radiusInner = 12.0;
  static const radiusButton = 8.0;
  static const radiusSheet = 22.0;
  static const radiusPill = 999.0;

  static const headerHeight = 58.0;
  static const navBarHeight = 56.0;
  static const avatarSize = 36.0;
  static const avatarOverlap = 9.0;

  static const pillHeight = 36.0;
  static const buttonHeight = 46.0;
  static const progressThickness = 5.0;
  static const focusStroke = 1.6;

  /// Width / height of the balance card.
  static const balanceCardAspect = 1 / 0.55;

  static const sheetPadding = EdgeInsets.fromLTRB(16, 12, 16, 16);
}
