import 'package:flutter/material.dart';

class AuroraColors {
  static const Color background = Color(0xFF07080F);
  static const Color backgroundAlt = Color(0xFF101223);
  static const Color surface = Color(0xFF121424);
  static const Color surfaceHigh = Color(0xFF1A1D32);
  static const Color purple = Color(0xFF7B71FF);
  static const Color cyan = Color(0xFF00D4FF);
  static const Color textPrimary = Color(0xFFF4F5FA);
  static const Color textSecondary = Color(0xFFC3C8D8);
  static const Color textMuted = Color(0xFF8A90A6);
  static const Color divider = Color(0x14FFFFFF);

  static const List<Color> artPalette = [
    Color(0xFF7B71FF),
    Color(0xFF00B8E6),
    Color(0xFFFF5C8A),
    Color(0xFFFFA63D),
    Color(0xFF2FB873),
    Color(0xFF00B39A),
    Color(0xFFA66CFF),
    Color(0xFFE85D5D),
  ];

  static const List<BoxShadow> glassShadow = [
    BoxShadow(
      color: Color(0x33000000),
      blurRadius: 24,
      offset: Offset(0, 8),
    ),
  ];
}

ThemeData buildAuroraTheme() {
  return ThemeData.dark(useMaterial3: true).copyWith(
    scaffoldBackgroundColor: AuroraColors.background,
    colorScheme: const ColorScheme.dark(
      primary: AuroraColors.purple,
      onPrimary: Colors.white,
      secondary: AuroraColors.cyan,
      surface: AuroraColors.surface,
      surfaceContainerHighest: AuroraColors.surfaceHigh,
      outline: Color(0x26FFFFFF),
    ),
    splashFactory: InkSparkle.splashFactory,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFF151829),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0x0DFFFFFF)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AuroraColors.purple, width: 1.5),
      ),
      hintStyle: const TextStyle(color: Color(0x66FFFFFF), fontSize: 13),
      labelStyle: const TextStyle(color: AuroraColors.textMuted, fontSize: 12),
      floatingLabelStyle: const TextStyle(color: AuroraColors.purple, fontSize: 12),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    ),
    cardTheme: CardThemeData(
      color: const Color(0x0DFFFFFF),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0x14FFFFFF)),
      ),
    ),
    tooltipTheme: TooltipThemeData(
      waitDuration: const Duration(milliseconds: 450),
      decoration: BoxDecoration(
        color: const Color(0xFF232742),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0x1FFFFFFF)),
      ),
      textStyle: const TextStyle(fontSize: 12, color: Colors.white),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    ),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStateProperty.all(const Color(0x33FFFFFF)),
      radius: const Radius.circular(4),
      thickness: WidgetStateProperty.all(5),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Colors.transparent,
      elevation: 0,
    ),
    dividerTheme: const DividerThemeData(
      color: AuroraColors.divider,
      thickness: 1,
      space: 1,
    ),
  );
}

extension AuroraTypography on BuildContext {
  TextStyle get display => const TextStyle(
        fontSize: 27,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        height: 1.22,
        color: AuroraColors.textPrimary,
      );

  TextStyle get title => const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.1,
        height: 1.3,
        color: AuroraColors.textPrimary,
      );

  TextStyle get subtitle => const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
        height: 1.4,
        color: AuroraColors.textPrimary,
      );

  TextStyle get body => const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: AuroraColors.textSecondary,
      );

  TextStyle get caption => const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w400,
        height: 1.4,
        color: AuroraColors.textMuted,
      );

  TextStyle get label => const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
        color: AuroraColors.textPrimary,
      );
}
