import 'package:material_ui/material_ui.dart';

class ShuttleColors {
  const ShuttleColors._();

  static const Color navy = Color(0xFF0E132F);
  static const Color navySurface = Color(0xFF1A2044);
  static const Color mint = Color(0xFF24C48E);
  static const Color mintText = Color(0xFF0F7A56);
  static const Color mintSurface = Color(0xFFE7FAF3);
  static const Color amber = Color(0xFFE89B1E);
  static const Color amberSurface = Color(0xFFFEF5E6);
  static const Color canvas = Color(0xFFF5F7FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE5E9F0);
  static const Color mutedSurface = Color(0xFFECEFF4);
  static const Color ink = Color(0xFF0E132F);
  static const Color inkSecondary = Color(0xFF6B7387);
  static const Color errorSurface = Color(0xFFFDECEC);
  static const Color errorText = Color(0xFFB42318);
}

class ShuttleTheme {
  const ShuttleTheme._();

  static ThemeData light() {
    final baseScheme = ColorScheme.fromSeed(
      seedColor: ShuttleColors.navy,
      brightness: Brightness.light,
    );
    final colorScheme = baseScheme.copyWith(
      primary: ShuttleColors.navy,
      onPrimary: Colors.white,
      primaryContainer: ShuttleColors.mintSurface,
      onPrimaryContainer: ShuttleColors.navy,
      secondary: ShuttleColors.mint,
      onSecondary: Colors.white,
      secondaryContainer: ShuttleColors.mintSurface,
      onSecondaryContainer: ShuttleColors.mintText,
      surface: ShuttleColors.surface,
      onSurface: ShuttleColors.ink,
      onSurfaceVariant: ShuttleColors.inkSecondary,
      outline: ShuttleColors.border,
      error: ShuttleColors.errorText,
      errorContainer: ShuttleColors.errorSurface,
      onErrorContainer: ShuttleColors.errorText,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: ShuttleColors.canvas,
      appBarTheme: const AppBarTheme(
        backgroundColor: ShuttleColors.navy,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: ShuttleColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: ShuttleColors.border),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: ShuttleColors.surface,
        selectedColor: ShuttleColors.navy,
        disabledColor: ShuttleColors.mutedSurface,
        side: const BorderSide(color: ShuttleColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        labelStyle: const TextStyle(
          color: ShuttleColors.ink,
          fontWeight: FontWeight.w500,
        ),
        secondaryLabelStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
        showCheckmark: false,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: ShuttleColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: ShuttleColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: ShuttleColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: ShuttleColors.navy, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: ShuttleColors.errorText),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: ShuttleColors.navy,
          foregroundColor: Colors.white,
          disabledBackgroundColor: ShuttleColors.mutedSurface,
          disabledForegroundColor: ShuttleColors.inkSecondary,
          minimumSize: const Size(64, 48),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ShuttleColors.navy,
          side: const BorderSide(color: ShuttleColors.border),
          minimumSize: const Size(64, 48),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: ShuttleColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: ShuttleColors.mint,
        linearTrackColor: ShuttleColors.navySurface,
      ),
    );
  }
}
