import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Bir temanın tüm renkleri.
class AppPalette {
  final Brightness brightness;
  final Color background, surface, surfaceAlt, border;
  /// Seçili öğelerin dolgu rengi (hap / buton).
  final Color primary;
  /// [primary] üzerindeki yazı rengi.
  final Color onPrimary;
  final Color glass, accent, accentSoft;
  final Color textPrimary, textSecondary, textMuted, success;
  final double shadowOpacity;

  const AppPalette({
    required this.brightness,
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.border,
    required this.primary,
    required this.onPrimary,
    required this.glass,
    required this.accent,
    required this.accentSoft,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.success,
    required this.shadowOpacity,
  });

  /// Açık tema: hafif gök mavisi & deniz esintisi (turkuaz / petrol mavisi).
  static const light = AppPalette(
    brightness: Brightness.light,
    background: Color(0xFFE4F5F7),
    surface: Color(0xFFF6FCFD),
    surfaceAlt: Color(0xFFD3EDF1),
    border: Color(0xFFB4DCE3),
    primary: Color(0xFF1F9AAE),
    onPrimary: Color(0xFFFFFFFF),
    glass: Color(0x40FFFFFF),
    accent: Color(0xFF168A9E),
    accentSoft: Color(0x2E168A9E),
    textPrimary: Color(0xFF10333A),
    textSecondary: Color(0xFF4A6B72),
    textMuted: Color(0xFF86A3A9),
    success: Color(0xFF1C8C6E),
    shadowOpacity: 0.08,
  );

  /// Koyu tema: koyu lacivert zemin, mavimsi beyaz + buz mavisi vurgular.
  static const dark = AppPalette(
    brightness: Brightness.dark,
    background: Color(0xFF09111F),
    surface: Color(0xFF101C2F),
    surfaceAlt: Color(0xFF17273F),
    border: Color(0x3389C4E6),
    primary: Color(0xFFDCEEFA),
    onPrimary: Color(0xFF09111F),
    glass: Color(0x33FFFFFF),
    accent: Color(0xFF8CCFF2),
    accentSoft: Color(0x2E8CCFF2),
    textPrimary: Color(0xFFEAF4FB),
    textSecondary: Color(0xFF9BB2C6),
    textMuted: Color(0xFF62778C),
    success: Color(0xFF5EE0B5),
    shadowOpacity: 0.4,
  );
}

/// Aktif paletin renkleri. Tema değişince [current] güncellenir ve uygulama
/// yeniden çizilir (bkz. main.dart).
class AppColors {
  AppColors._();
  static AppPalette current = AppPalette.dark;

  static Color get background => current.background;
  static Color get surface => current.surface;
  static Color get surfaceAlt => current.surfaceAlt;
  static Color get border => current.border;
  static Color get primary => current.primary;
  static Color get onPrimary => current.onPrimary;
  static Color get glass => current.glass;
  static Color get accent => current.accent;
  static Color get accentSoft => current.accentSoft;
  static Color get textPrimary => current.textPrimary;
  static Color get textSecondary => current.textSecondary;
  static Color get textMuted => current.textMuted;
  static Color get success => current.success;
}

class AppRadius {
  AppRadius._();
  static const double card = 20;
  static final BorderRadius cardBr = BorderRadius.circular(card);
}

class AppShadows {
  AppShadows._();
  static List<BoxShadow> get soft => [
    BoxShadow(
      color: Colors.black.withValues(alpha: AppColors.current.shadowOpacity),
      blurRadius: 18,
      offset: const Offset(0, 4),
    ),
  ];
}

class AppTheme {
  AppTheme._();

  static ThemeData of(AppPalette p) {
    AppColors.current = p;
    final base = ThemeData(
      useMaterial3: true,
      brightness: p.brightness,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.accent,
        brightness: p.brightness,
        primary: AppColors.primary,
        secondary: AppColors.accent,
        onPrimary: AppColors.onPrimary,
        surface: AppColors.surface,
      ),
    );
    final text = GoogleFonts.plusJakartaSansTextTheme(base.textTheme).apply(
      bodyColor: AppColors.textPrimary,
      displayColor: AppColors.textPrimary,
    );
    return base.copyWith(
      textTheme: text.copyWith(
        headlineMedium: text.headlineMedium
            ?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.6),
        titleLarge: text.titleLarge
            ?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.3),
        titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        bodyMedium: text.bodyMedium?.copyWith(height: 1.45),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        foregroundColor: AppColors.textPrimary,
        titleTextStyle: text.titleLarge?.copyWith(
            fontWeight: FontWeight.w700, color: AppColors.textPrimary),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          disabledBackgroundColor: AppColors.surfaceAlt,
          disabledForegroundColor: AppColors.textMuted,
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.cardBr),
          textStyle: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: BorderSide(color: AppColors.border),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surfaceAlt,
        selectedColor: AppColors.primary,
        side: BorderSide(color: AppColors.border),
        shape: const StadiumBorder(),
        labelStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w600),
        showCheckmark: false,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        hintStyle: text.bodyMedium?.copyWith(color: AppColors.textMuted),
        border: OutlineInputBorder(
          borderRadius: AppRadius.cardBr,
          borderSide: BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.cardBr,
          borderSide: BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.cardBr,
          borderSide: BorderSide(color: AppColors.primary, width: 1.4),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      ),
      dividerTheme: DividerThemeData(color: AppColors.border, space: 1),
    );
  }
}
