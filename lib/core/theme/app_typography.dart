import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Text styles measured from the reference photos (360 dp wide baseline).
///
/// Inter is the closest match identified for the UI text (the `buckme`
/// wordmark is an image from the supplied logo). Swap the family here once the
/// official font is known.
abstract final class AppTypography {
  static TextStyle _inter(double size, FontWeight weight, Color color,
          {double? height, double? letterSpacing}) =>
      GoogleFonts.inter(
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
        letterSpacing: letterSpacing,
      );

  static TextStyle get balance =>
      _inter(34, FontWeight.w800, AppColors.textOnPrimary, letterSpacing: -0.5, height: 1);
  static TextStyle get amountLarge =>
      _inter(38, FontWeight.w800, AppColors.primary, letterSpacing: -0.5, height: 1);
  static TextStyle get amount =>
      _inter(22, FontWeight.w800, AppColors.primary, letterSpacing: -0.2, height: 1.1);
  static TextStyle get cardTitle =>
      _inter(22, FontWeight.w800, AppColors.textPrimary, letterSpacing: -0.2);
  static TextStyle get navTitle => _inter(18, FontWeight.w600, AppColors.primary);
  static TextStyle get body => _inter(16, FontWeight.w400, AppColors.textPrimary, height: 1.25);
  static TextStyle get bodyStrong => _inter(16, FontWeight.w700, AppColors.textPrimary, height: 1.25);
  static TextStyle get bodySecondary =>
      _inter(15.5, FontWeight.w400, AppColors.textSecondary, height: 1.25);
  static TextStyle get pill => _inter(16, FontWeight.w400, AppColors.textPrimary, height: 1.1);
  static TextStyle get pillOnPrimary =>
      _inter(16, FontWeight.w400, AppColors.textOnPrimary, height: 1.1);
  static TextStyle get button => _inter(15, FontWeight.w700, AppColors.textPrimary, height: 1.1);
  static TextStyle get buttonOnPrimary =>
      _inter(15, FontWeight.w700, AppColors.textOnPrimary, height: 1.1);
  static TextStyle get sectionLabel => _inter(16, FontWeight.w500, AppColors.textPrimary);
  static TextStyle get faqTitle => _inter(18, FontWeight.w700, AppColors.textPrimary, height: 1.35);
  static TextStyle get faqBody =>
      _inter(16.5, FontWeight.w400, AppColors.textSecondary, height: 1.42);
  static TextStyle get transactionAmount =>
      _inter(22, FontWeight.w800, AppColors.primary, letterSpacing: -0.2, height: 1);
}
