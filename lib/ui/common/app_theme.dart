import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'app_colors.dart';

/// BitSave Design System Tokens (v1.0)
/// Baseline: 375x812 logical px, 4px spacing grid, 16px horizontal padding.
class AppSpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double base = 16.0;
  static const double lg = 20.0;
  static const double xl = 24.0;
  static const double xxl = 32.0;
  static const double minTapTarget = 44.0;
}

class AppColors {
  // Brand Palette (approved BitSave tokens)
  static const Color primary = kcPrimaryColor; // #432E9D
  static const Color primaryLight = Color(0xFF6B4EE6);
  static const Color primaryDark = Color(0xFF2C1977);
  static const Color bitcoinOrange = Color(0xFFF7931A);

  // Dark Surfaces
  static const Color bgDark = Color(0xFF0F0A1E);
  static const Color surfaceDark = Color(0xFF17122B);
  static const Color surfaceElevated = Color(0xFF1E1838);
  static const Color borderDark = Color(0x1FFFFFFF);

  // Light Surfaces
  static const Color bgLight = Color(0xFFF7F6FB);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceElevatedLight = Color(0xFFEFEBF9);
  static const Color borderLight = Color(0xFFE4DFF2);

  // Dark Text
  static const Color textPrimary = Colors.white;
  static const Color textSecondary = Color(0xB3FFFFFF); // 70%
  static const Color textMuted = Color(0x80FFFFFF); // 50%

  // Light Text
  static const Color textPrimaryLight = Color(0xFF130E29);
  static const Color textSecondaryLight = Color(0xFF5A5470);
  static const Color textMutedLight = Color(0xFF8B85A1);

  // Semantic Status
  static const Color success = Color(0xFF22A947);
  static const Color warning = Color(0xFFD99B00);
  static const Color error = Color(0xFFE53935);
  static const Color info = Color(0xFF1E88E5);
}

class BitSaveThemeColors extends ThemeExtension<BitSaveThemeColors> {
  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color navBarBackground;
  final Color navBarShadow;
  final Color chipBackground;
  final bool isDark;

  const BitSaveThemeColors({
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.navBarBackground,
    required this.navBarShadow,
    required this.chipBackground,
    required this.isDark,
  });

  static const BitSaveThemeColors dark = BitSaveThemeColors(
    background: AppColors.bgDark,
    surface: AppColors.surfaceDark,
    surfaceElevated: AppColors.surfaceElevated,
    border: AppColors.borderDark,
    textPrimary: AppColors.textPrimary,
    textSecondary: AppColors.textSecondary,
    textMuted: AppColors.textMuted,
    navBarBackground: Color(0xFF17122B),
    navBarShadow: Color(0x80000000),
    chipBackground: AppColors.surfaceElevated,
    isDark: true,
  );

  static const BitSaveThemeColors light = BitSaveThemeColors(
    background: AppColors.bgLight,
    surface: AppColors.surfaceLight,
    surfaceElevated: AppColors.surfaceElevatedLight,
    border: AppColors.borderLight,
    textPrimary: AppColors.textPrimaryLight,
    textSecondary: AppColors.textSecondaryLight,
    textMuted: AppColors.textMutedLight,
    navBarBackground: Color(0xFFFFFFFF),
    navBarShadow: Color(0x14130E29),
    chipBackground: Color(0xFFF0EDF9),
    isDark: false,
  );

  @override
  BitSaveThemeColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceElevated,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? navBarBackground,
    Color? navBarShadow,
    Color? chipBackground,
    bool? isDark,
  }) {
    return BitSaveThemeColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      navBarBackground: navBarBackground ?? this.navBarBackground,
      navBarShadow: navBarShadow ?? this.navBarShadow,
      chipBackground: chipBackground ?? this.chipBackground,
      isDark: isDark ?? this.isDark,
    );
  }

  @override
  BitSaveThemeColors lerp(ThemeExtension<BitSaveThemeColors>? other, double t) {
    if (other is! BitSaveThemeColors) return this;
    return BitSaveThemeColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      navBarBackground:
          Color.lerp(navBarBackground, other.navBarBackground, t)!,
      navBarShadow: Color.lerp(navBarShadow, other.navBarShadow, t)!,
      chipBackground: Color.lerp(chipBackground, other.chipBackground, t)!,
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}

extension BitSaveThemeContext on BuildContext {
  BitSaveThemeColors get bsTheme =>
      Theme.of(this).extension<BitSaveThemeColors>() ??
      (Theme.of(this).brightness == Brightness.dark
          ? BitSaveThemeColors.dark
          : BitSaveThemeColors.light);
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;
}

class BitSaveThemes {
  static ThemeData light() {
    const colors = BitSaveThemeColors.light;
    final baseTextTheme = GoogleFonts.redHatDisplayTextTheme(
      ThemeData.light().textTheme,
    ).apply(
      bodyColor: colors.textPrimary,
      displayColor: colors.textPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: colors.background,
      primaryColor: AppColors.primary,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary,
        secondary: AppColors.primaryLight,
        tertiary: AppColors.bitcoinOrange,
        surface: AppColors.surfaceLight,
        error: AppColors.error,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: AppColors.textPrimaryLight,
      ),
      textTheme: baseTextTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: colors.background,
        foregroundColor: colors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        iconTheme: IconThemeData(color: colors.textPrimary),
        titleTextStyle: GoogleFonts.redHatDisplay(
          color: colors.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titleTextStyle: GoogleFonts.redHatDisplay(
          color: colors.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
        contentTextStyle: GoogleFonts.redHatDisplay(
          color: colors.textSecondary,
          fontSize: 14,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.textPrimaryLight,
        contentTextStyle: GoogleFonts.redHatDisplay(
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dividerTheme: DividerThemeData(color: colors.border, thickness: 1),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return colors.textMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.primary;
          return colors.border;
        }),
      ),
      extensions: const [colors],
    );
  }

  static ThemeData dark() {
    const colors = BitSaveThemeColors.dark;
    final baseTextTheme = GoogleFonts.redHatDisplayTextTheme(
      ThemeData.dark().textTheme,
    ).apply(
      bodyColor: colors.textPrimary,
      displayColor: colors.textPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: colors.background,
      primaryColor: AppColors.primaryLight,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primaryLight,
        secondary: AppColors.primary,
        tertiary: AppColors.bitcoinOrange,
        surface: AppColors.surfaceDark,
        error: AppColors.error,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: AppColors.textPrimary,
      ),
      textTheme: baseTextTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: colors.background,
        foregroundColor: colors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        iconTheme: IconThemeData(color: colors.textPrimary),
        titleTextStyle: GoogleFonts.redHatDisplay(
          color: colors.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titleTextStyle: GoogleFonts.redHatDisplay(
          color: colors.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
        contentTextStyle: GoogleFonts.redHatDisplay(
          color: colors.textSecondary,
          fontSize: 14,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.surfaceElevated,
        contentTextStyle: GoogleFonts.redHatDisplay(
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dividerTheme: DividerThemeData(color: colors.border, thickness: 1),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primaryLight,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return colors.textMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.primaryLight;
          }
          return colors.surfaceElevated;
        }),
      ),
      extensions: const [colors],
    );
  }
}

class AppTextStyles {
  static TextStyle heading1({Color? color}) => GoogleFonts.redHatDisplay(
        fontSize: 26,
        fontWeight: FontWeight.w700,
        color: color,
        height: 1.25,
      );

  static TextStyle heading2({Color? color}) => GoogleFonts.redHatDisplay(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: color,
        height: 1.3,
      );

  static TextStyle heading3({Color? color}) => GoogleFonts.redHatDisplay(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: color,
        height: 1.35,
      );

  static TextStyle body({Color? color}) => GoogleFonts.redHatDisplay(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: color,
        height: 1.45,
      );

  static TextStyle bodyMedium({Color? color}) => GoogleFonts.redHatDisplay(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: color,
        height: 1.45,
      );

  static TextStyle caption({Color? color}) => GoogleFonts.redHatDisplay(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: color,
        height: 1.4,
      );

  static TextStyle label({Color? color}) => GoogleFonts.redHatDisplay(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: color,
        letterSpacing: 0.4,
      );
}

/// Safe formatting helpers using integer sats arithmetic where applicable.
class BitSaveFormatters {
  static final NumberFormat _satsFmt = NumberFormat('#,##0');
  static final NumberFormat _ngnFmt = NumberFormat('#,##0.00');
  static final NumberFormat _usdFmt = NumberFormat('#,##0.00');

  static String formatSats(int sats) => '${_satsFmt.format(sats)} sats';

  static String formatBtcFromSats(int sats) {
    final whole = sats ~/ 100000000;
    final rem = (sats.abs() % 100000000).toString().padLeft(8, '0');
    return '$whole.$rem BTC';
  }

  static String formatNgn(double amount, {bool estimated = false}) {
    final formatted = '₦${_ngnFmt.format(amount)}';
    return estimated ? '~$formatted' : formatted;
  }

  static String formatUsd(double amount, {bool estimated = false}) {
    final formatted = '\$${_usdFmt.format(amount)}';
    return estimated ? '~$formatted' : formatted;
  }

  static String maskAccountNumber(String accountNumber) {
    if (accountNumber.length <= 4) return accountNumber;
    final last4 = accountNumber.substring(accountNumber.length - 4);
    return '••••$last4';
  }
}
