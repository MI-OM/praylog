import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// ─── Color Palette ────────────────────────────────────────────────────────────
class AppColors {
  // Background layers
  static const bg        = Color(0xFF0D0F1A);
  static const surface   = Color(0xFF13162A);
  static const card      = Color(0xFF181C30);
  static const border    = Color(0xFF252A42);

  // Brand
  static const gold      = Color(0xFFC9A84C);
  static const goldLight = Color(0xFFE8C97A);
  static const goldGlow  = Color(0x26C9A84C); // 15% opacity

  // Text
  static const cream     = Color(0xFFF5EDD8);
  static const creamDim  = Color(0xFFB5A98A);
  static const textDim   = Color(0xFF8A8FAA);
  static const textMuted = Color(0xFF555A7A);

  // Status
  static const open      = Color(0xFF3B5BDB);
  static const openBg    = Color(0x1F3B5BDB);
  static const ongoing   = Color(0xFFE67700);
  static const ongoingBg = Color(0x1FE67700);
  static const answered  = Color(0xFF2F9E44);
  static const answeredBg= Color(0x1F2F9E44);

  // Semantic
  static const error     = Color(0xFFC92A2A);
  static const blueLight = Color(0xFF748FFC);
  static const greenLight= Color(0xFF69DB7C);
  static const orangeLight= Color(0xFFFFB347);

  // Tags
  static const tagPersonal = Color(0xFF748FFC);
  static const tagRequest  = Color(0xFFE8C97A);
  static const tagGeneral  = Color(0xFFB5A98A);
}

// ─── Text Styles ──────────────────────────────────────────────────────────────
class AppText {
  static TextStyle cormorant({
    double size = 16,
    FontWeight weight = FontWeight.w400,
    Color color = AppColors.cream,
    bool italic = false,
    double? height,
    double? letterSpacing,
  }) => TextStyle(
    fontFamily: 'CormorantGaramond',
    fontSize: size,
    fontWeight: weight,
    color: color,
    fontStyle: italic ? FontStyle.italic : FontStyle.normal,
    height: height,
    letterSpacing: letterSpacing,
  );

  static TextStyle dm({
    double size = 14,
    FontWeight weight = FontWeight.w400,
    Color color = AppColors.cream,
    double? height,
    double? letterSpacing,
  }) => GoogleFonts.dmSans(
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  );

  // Named styles
  static final displayLarge = cormorant(size: 38, weight: FontWeight.w300, letterSpacing: 0.5);
  static final displayMedium = cormorant(size: 28, weight: FontWeight.w600);
  static final displaySmall = cormorant(size: 22, weight: FontWeight.w600);
  static final headingCard = cormorant(size: 18, weight: FontWeight.w600, height: 1.2);
  static final bodyLarge = dm(size: 15, height: 1.6);
  static final bodyMedium = dm(size: 14, height: 1.5);
  static final bodySmall = dm(size: 13, color: AppColors.creamDim, height: 1.5);
  static final caption = dm(size: 11, color: AppColors.textDim, letterSpacing: 0.04);
  static final overline = dm(size: 11, weight: FontWeight.w500, color: AppColors.textDim, letterSpacing: 0.08);
  static final labelLarge = dm(size: 15, weight: FontWeight.w600);
  static final labelMedium = dm(size: 13, weight: FontWeight.w600);
}

// ─── Theme ────────────────────────────────────────────────────────────────────
class AppTheme {
  static ThemeData get dark => ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.bg,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.gold,
      onPrimary: AppColors.bg,
      secondary: AppColors.blueLight,
      surface: AppColors.surface,
      error: AppColors.error,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.bg,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: AppText.cormorant(size: 26, weight: FontWeight.w600),
      iconTheme: const IconThemeData(color: AppColors.cream),
    ),
    textTheme: TextTheme(
      displayLarge: AppText.displayLarge,
      displayMedium: AppText.displayMedium,
      headlineMedium: AppText.displaySmall,
      bodyLarge: AppText.bodyLarge,
      bodyMedium: AppText.bodyMedium,
      bodySmall: AppText.bodySmall,
      labelLarge: AppText.labelLarge,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.card,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.gold, width: 1.5),
      ),
      hintStyle: AppText.dm(size: 14, color: AppColors.textMuted),
      labelStyle: AppText.dm(size: 12, color: AppColors.textDim),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.gold,
        foregroundColor: AppColors.bg,
        minimumSize: const Size(double.infinity, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: AppText.dm(size: 15, weight: FontWeight.w600, color: AppColors.bg),
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.textDim,
        side: const BorderSide(color: AppColors.border),
        minimumSize: const Size(double.infinity, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: AppText.dm(size: 15, color: AppColors.textDim),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.border,
      thickness: 1,
      space: 1,
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: AppColors.surface,
      selectedItemColor: AppColors.goldLight,
      unselectedItemColor: AppColors.textMuted,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.card,
      side: const BorderSide(color: AppColors.border),
      labelStyle: AppText.dm(size: 13, color: AppColors.textDim),
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.surface,
      contentTextStyle: AppText.dm(size: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.gold, width: 0.5),
      ),
      behavior: SnackBarBehavior.floating,
    ),
  );
}

// ─── Extensions ───────────────────────────────────────────────────────────────
extension StatusExtension on String {
  Color get statusColor => switch (this) {
    'open'     => AppColors.open,
    'ongoing'  => AppColors.ongoing,
    'answered' => AppColors.answered,
    _          => AppColors.textDim,
  };

  Color get statusBg => switch (this) {
    'open'     => AppColors.openBg,
    'ongoing'  => AppColors.ongoingBg,
    'answered' => AppColors.answeredBg,
    _          => AppColors.card,
  };
}

extension TagExtension on String {
  Color get tagColor => switch (this) {
    'personal' => AppColors.tagPersonal,
    'request'  => AppColors.tagRequest,
    'general'  => AppColors.tagGeneral,
    _          => AppColors.textDim,
  };
}

extension CategoryExtension on String {
  String get categoryEmoji => switch (this) {
    'intercession'  => '🙏',
    'supplication'  => '🫶',
    'petition'      => '📣',
    'thanksgiving'  => '✨',
    _               => '⚡',
  };
}
