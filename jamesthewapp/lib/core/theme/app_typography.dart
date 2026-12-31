import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

abstract final class AppTypography {
  static TextStyle serifXl({Color color = AppColors.textPrimary}) =>
      GoogleFonts.playfairDisplay(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        height: 1.18,
        letterSpacing: -0.4,
        color: color,
      );

  static TextStyle serifLg({Color color = AppColors.textPrimary}) =>
      GoogleFonts.playfairDisplay(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        height: 1.24,
        color: color,
      );

  static TextStyle serifMd({Color color = AppColors.textPrimary}) =>
      GoogleFonts.playfairDisplay(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: color,
      );

  static TextStyle chefQuote({
    Color color = AppColors.textPrimary,
    double fontSize = 14.5,
  }) => GoogleFonts.playfairDisplay(
    fontSize: fontSize,
    fontStyle: FontStyle.italic,
    height: 1.55,
    color: color,
  );

  static TextStyle uiBody({
    Color color = AppColors.textPrimary,
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w400,
  }) => GoogleFonts.beVietnamPro(
    fontSize: fontSize,
    fontWeight: fontWeight,
    height: 1.5,
    color: color,
  );

  static TextStyle uiLabel({Color color = AppColors.textPrimary}) =>
      GoogleFonts.beVietnamPro(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: color,
      );

  static TextStyle mono({
    Color color = AppColors.textSecondary,
    double fontSize = 11.5,
    FontWeight fontWeight = FontWeight.w600,
  }) => GoogleFonts.jetBrainsMono(
    fontSize: fontSize,
    fontWeight: fontWeight,
    letterSpacing: 0.3,
    color: color,
  );

  static TextStyle kicker({Color color = AppColors.brandTerracotta}) =>
      GoogleFonts.jetBrainsMono(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.8,
        color: color,
      );
}
