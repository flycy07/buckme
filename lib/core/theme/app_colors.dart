import 'package:flutter/material.dart';

/// BuckMe palette.
///
/// Values are estimated from photos of the prototype (warm white balance
/// corrected against the header white). Replace them with the official HEX
/// codes when available: every widget reads colors from here only.
abstract final class AppColors {
  // Brand
  static const primary = Color(0xFF5B2BD9);
  static const primaryDark = Color(0xFF4A20B8);
  static const splashTop = Color(0xFF8205F2);
  static const splashBottom = Color(0xFFB01EFC);

  // Balance card
  static const cardGradientStart = Color(0xFFB73FE6); // magenta, top-left
  static const cardGradientEnd = Color(0xFF6A2EE6); // violet, right
  static const cardWatermark = Color(0xFFE76BF0);

  // Surfaces
  static const background = Color(0xFFF1ECF6);
  static const patternOnLight = Color(0xFFE3D9EE);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceTranslucent = Color(0xE6FFFFFF);
  static const header = Color(0xFFFFFFFF);
  static const divider = Color(0xFFE2DDE8);
  static const cardDivider = Color(0xFFCFCAD6);
  static const levelPillBorder = Color(0xFF4B3F85);
  static const illustrationGray = Color(0xFFD9D9D9);
  static const familyBackgroundTop = Color(0xFFE1E1E1);
  static const familyBackgroundBottom = Color(0xFFEDEDED);
  static const sheet = Color(0xFFFFFFFF);
  static const sheetHandle = Color(0xFFC9C4CF);

  // Text
  static const textPrimary = Color(0xFF2A2733);
  static const textSecondary = Color(0xFF4A4652);
  static const textOnPrimary = Color(0xFFFFFFFF);

  // Lines
  static const outline = Color(0xFF77737F);
  static const buttonBorder = Color(0xFFD8D4DD);
  static const focusOutline = Color(0xFF2B2540);

  // Mascot
  static const mascotFront = Color(0xFFCDACE1);
  static const mascotFrontLight = Color(0xFFDAC0EA);
  static const mascotSide = Color(0xFF7F5CC6);
  static const mascotSideDark = Color(0xFF5B3BB0);
  static const mascotEyeWhite = Color(0xFFF6F1FA);
  static const mascotLid = Color(0xFFB792D2);
  static const mascotInk = Color(0xFF2B2540);
  static const mascotMouth = Color(0xFF7A1B2B);
  static const mascotTongue = Color(0xFFE0576B);

  // Goal reached: sunglasses, gold chain and money around the mascot.
  static const glasses = Color(0xFF1B1B20);
  static const gold = Color(0xFFF2B01E);
  static const goldLight = Color(0xFFFFD968);
  static const goldDark = Color(0xFFC98A00);
  static const bill = Color(0xFF4E9C55);
  static const billLight = Color(0xFF7CC183);
  static const groundShadow = Color(0x40574870);

  // Reminders
  static const warning = Color(0xFFB54708);

  // Coin
  static const coin = Color(0xFFF5B81C);
  static const coinLight = Color(0xFFFFD660);
  static const coinRim = Color(0xFFD98A00);

  // Avatars (placeholders until memoji assets are provided)
  static const avatarJason = Color(0xFF8C8C8C);
  static const avatarLucia = Color(0xFFF4A3BC);

  // Video scene
  static const skyTop = Color(0xFFE6B5EC);
  static const skyBottom = Color(0xFFEAD6E8);
  static const sun = Color(0xFF9F6BE6);
  static const cloud = Color(0xFFFFF4EC);
  static const videoTrack = Color(0xFFE6E1E8);
  static const videoPlayhead = Color(0xFFE0307A);
}
