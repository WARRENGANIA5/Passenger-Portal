import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Central brand palette for the GSU Transportation & Fleet Management
/// passenger portal — navy + gold/cream institutional design system.
class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF162970);
  static const Color primaryLight = Color(0xFF24398F);
  static const Color primaryDark = Color(0xFF0E1C50);
  static const Color accent = Color(0xFFFFD54F);
  static const Color accentDark = Color(0xFFF5B800);

  static const Color bg = Color(0xFFFFF9E8);
  static const Color card = Color(0xFFFFFFFF);
  static const Color inputFill = Color(0xFFFFFEF9);
  static const Color text = Color(0xFF1D2333);
  static const Color textMuted = Color(0xFF6B7280);
  static const Color border = Color(0xFFEEE6CE);

  static const Color success = Color(0xFF2E9E5B);
  static const Color warning = Color(0xFFF5A524);
  static const Color danger = Color(0xFFE5484D);
  static const Color info = Color(0xFF3B82F6);

  static const List<Color> heroGradient = [primary, primaryDark];
}

/// Corner radii shared across cards, buttons, and inputs.
class AppRadii {
  AppRadii._();
  static const double card = 15;
  static const double sm = 10;
}

/// Elevation shadows keyed to the navy brand color, matching theme.css.
class AppShadows {
  AppShadows._();

  static List<BoxShadow> soft = [
    BoxShadow(color: AppColors.primary.withValues(alpha: 0.08), blurRadius: 16, offset: const Offset(0, 4)),
  ];

  static List<BoxShadow> medium = [
    BoxShadow(color: AppColors.primary.withValues(alpha: 0.12), blurRadius: 28, offset: const Offset(0, 8)),
  ];

  static List<BoxShadow> cardHover = [
    BoxShadow(color: AppColors.primary.withValues(alpha: 0.16), blurRadius: 32, offset: const Offset(0, 12)),
  ];
}

/// Shared layout dimensions.
class AppDimens {
  AppDimens._();
  static const double sidebarWidth = 260;
  static const double sidebarWidthCollapsed = 78;
  static const double navbarHeight = 72;
}

class AppTheme {
  AppTheme._();

  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        brightness: Brightness.light,
        primary: AppColors.primary,
        secondary: AppColors.accent,
      ),
      scaffoldBackgroundColor: AppColors.bg,
      fontFamily: GoogleFonts.poppins().fontFamily,
      textTheme: GoogleFonts.poppinsTextTheme(),
    );

    return base.copyWith(
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.card,
        foregroundColor: AppColors.text,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0.5,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: AppColors.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.inputFill,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.sm),
          borderSide: const BorderSide(color: AppColors.border, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.sm),
          borderSide: const BorderSide(color: AppColors.border, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.sm),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.sm),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
        labelStyle: const TextStyle(color: AppColors.textMuted),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.sm)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.primary),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.sm)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.border, thickness: 1),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: AppColors.card,
        indicatorColor: AppColors.accent.withValues(alpha: 0.25),
        selectedIconTheme: const IconThemeData(color: AppColors.primary),
        selectedLabelTextStyle: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600),
        unselectedLabelTextStyle: const TextStyle(color: AppColors.textMuted),
        unselectedIconTheme: const IconThemeData(color: AppColors.textMuted),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: AppColors.bg,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }
}
