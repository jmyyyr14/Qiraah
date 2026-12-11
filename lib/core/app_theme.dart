import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Semantic color tokens for the Editorial Minimalis (ivory paper & midnight ink) theme.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  final Color scaffold;
  final Color surface;
  final Color subtleSurface;
  final Color primary;
  final Color onPrimary;
  final Color accent;
  final Color onAccent;
  final Color heroGold;
  final Color heroOnGold;
  final Color heroSubOnGold;
  final Color textPrimary;
  final Color textSecondary;
  final Color border;
  final Color error;
  final Color success;
  final Color imageOutline;

  const AppColors({
    required this.scaffold,
    required this.surface,
    required this.subtleSurface,
    required this.primary,
    required this.onPrimary,
    required this.accent,
    required this.onAccent,
    required this.heroGold,
    required this.heroOnGold,
    required this.heroSubOnGold,
    required this.textPrimary,
    required this.textSecondary,
    required this.border,
    required this.error,
    required this.success,
    required this.imageOutline,
  });

  static const light = AppColors(
    scaffold: Color(0xFFF8F6F0),
    surface: Color(0xFFFFFFFF),
    subtleSurface: Color(0xFFF1EDE2),
    primary: Color(0xFF1B2332),
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFF94660E),
    onAccent: Color(0xFFFFFFFF),
    heroGold: Color(0xFFF2CA66),
    heroOnGold: Color(0xFF151922),
    heroSubOnGold: Color(0xFF2C2412),
    textPrimary: Color(0xFF151922),
    textSecondary: Color(0xFF525C6E),
    border: Color(0xFFE0DACB),
    error: Color(0xFFB42318),
    success: Color(0xFF166534),
    imageOutline: Color(0x1A000000),
  );

  static const dark = AppColors(
    scaffold: Color(0xFF151922),
    surface: Color(0xFF1E2430),
    subtleSurface: Color(0xFF262E3D),
    primary: Color(0xFFF0C75E),
    onPrimary: Color(0xFF151922),
    accent: Color(0xFFF0C75E),
    onAccent: Color(0xFF151922),
    heroGold: Color(0xFFF0C75E),
    heroOnGold: Color(0xFF151922),
    heroSubOnGold: Color(0xFF2C2412),
    textPrimary: Color(0xFFF5F6F8),
    textSecondary: Color(0xFF9BA5B7),
    border: Color(0xFF2D3648),
    error: Color(0xFFF97066),
    success: Color(0xFF4ADE80),
    imageOutline: Color(0x1AFFFFFF),
  );

  @override
  AppColors copyWith({
    Color? scaffold,
    Color? surface,
    Color? subtleSurface,
    Color? primary,
    Color? onPrimary,
    Color? accent,
    Color? onAccent,
    Color? heroGold,
    Color? heroOnGold,
    Color? heroSubOnGold,
    Color? textPrimary,
    Color? textSecondary,
    Color? border,
    Color? error,
    Color? success,
    Color? imageOutline,
  }) {
    return AppColors(
      scaffold: scaffold ?? this.scaffold,
      surface: surface ?? this.surface,
      subtleSurface: subtleSurface ?? this.subtleSurface,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      heroGold: heroGold ?? this.heroGold,
      heroOnGold: heroOnGold ?? this.heroOnGold,
      heroSubOnGold: heroSubOnGold ?? this.heroSubOnGold,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      border: border ?? this.border,
      error: error ?? this.error,
      success: success ?? this.success,
      imageOutline: imageOutline ?? this.imageOutline,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      scaffold: Color.lerp(scaffold, other.scaffold, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      subtleSurface: Color.lerp(subtleSurface, other.subtleSurface, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      heroGold: Color.lerp(heroGold, other.heroGold, t)!,
      heroOnGold: Color.lerp(heroOnGold, other.heroOnGold, t)!,
      heroSubOnGold: Color.lerp(heroSubOnGold, other.heroSubOnGold, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      border: Color.lerp(border, other.border, t)!,
      error: Color.lerp(error, other.error, t)!,
      success: Color.lerp(success, other.success, t)!,
      imageOutline: Color.lerp(imageOutline, other.imageOutline, t)!,
    );
  }
}

extension AppThemeX on BuildContext {
  AppColors get colors =>
      Theme.of(this).extension<AppColors>() ?? AppColors.light;

  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;
}

/// Persists and broadcasts the user's light/dark theme preference.
class ThemeController extends ValueNotifier<ThemeMode> {
  ThemeController._() : super(ThemeMode.dark);

  static final ThemeController instance = ThemeController._();
  static const String _prefKey = 'app_theme_mode';

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefKey);
      if (saved == 'dark') {
        value = ThemeMode.dark;
      } else if (saved == 'light') {
        value = ThemeMode.light;
      }
    } catch (_) {
      value = ThemeMode.light;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (value == mode) return;
    value = mode;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _prefKey,
        mode == ThemeMode.dark ? 'dark' : 'light',
      );
    } catch (_) {
      // Preference write failure should not block UI theme switching.
    }
  }

  Future<void> toggle() async {
    await setThemeMode(
      value == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark,
    );
  }
}

class AppTypography {
  const AppTypography._();

  static TextStyle display(
    BuildContext context, {
    double fontSize = 30,
    FontWeight fontWeight = FontWeight.w700,
    Color? color,
    double height = 1.2,
  }) {
    return GoogleFonts.lora(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? context.colors.textPrimary,
      height: height,
      letterSpacing: -0.4,
    );
  }

  static TextStyle heading(
    BuildContext context, {
    double fontSize = 20,
    FontWeight fontWeight = FontWeight.w700,
    Color? color,
    double height = 1.3,
  }) {
    return GoogleFonts.lora(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? context.colors.textPrimary,
      height: height,
    );
  }

  static TextStyle body(
    BuildContext context, {
    double fontSize = 15,
    FontWeight fontWeight = FontWeight.w400,
    Color? color,
    double height = 1.55,
    bool tabular = false,
  }) {
    return GoogleFonts.plusJakartaSans(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? context.colors.textPrimary,
      height: height,
      fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
    );
  }

  static TextStyle arabic(
    BuildContext context, {
    double fontSize = 28,
    FontWeight fontWeight = FontWeight.w400,
    Color? color,
    double height = 2.15,
  }) {
    return GoogleFonts.amiri(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? context.colors.textPrimary,
      height: height,
    );
  }
}

class AppTheme {
  const AppTheme._();

  static ThemeData get light => _build(AppColors.light, Brightness.light);
  static ThemeData get dark => _build(AppColors.dark, Brightness.dark);

  static ThemeData _build(AppColors c, Brightness brightness) {
    final baseTextTheme = GoogleFonts.plusJakartaSansTextTheme(
      brightness == Brightness.dark
          ? ThemeData.dark().textTheme
          : ThemeData.light().textTheme,
    ).apply(
      bodyColor: c.textPrimary,
      displayColor: c.textPrimary,
    );

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: c.primary,
      onPrimary: c.onPrimary,
      secondary: c.accent,
      onSecondary: c.onAccent,
      error: c.error,
      onError: Colors.white,
      surface: c.surface,
      onSurface: c.textPrimary,
      outline: c.border,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: c.scaffold,
      textTheme: baseTextTheme,
      extensions: [c],
      dividerTheme: DividerThemeData(
        color: c.border,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.scaffold,
        foregroundColor: c.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.lora(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: c.textPrimary,
        ),
        shape: Border(
          bottom: BorderSide(color: c.border, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surface,
        hintStyle: GoogleFonts.plusJakartaSans(
          fontSize: 14,
          color: c.textSecondary,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c.border, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c.border, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c.primary, width: 1.5),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.primary,
        contentTextStyle: GoogleFonts.plusJakartaSans(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: c.onPrimary,
        ),
        actionTextColor: c.onPrimary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: c.border, width: 1),
        ),
        titleTextStyle: GoogleFonts.lora(
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: c.textPrimary,
        ),
        contentTextStyle: GoogleFonts.plusJakartaSans(
          fontSize: 14,
          height: 1.5,
          color: c.textSecondary,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: c.primary,
          foregroundColor: c.onPrimary,
          elevation: 0,
          minimumSize: const Size(44, 44),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.primary,
          minimumSize: const Size(44, 44),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
