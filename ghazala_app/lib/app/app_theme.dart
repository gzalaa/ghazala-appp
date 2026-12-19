import 'package:flutter/material.dart';

/// Ghazala's warm camel and gold visual identity.
abstract final class GhazalaAppTheme {
  static const Color background = Color(0xFF211A14);
  static const Color surface = Color(0xFF30251C);
  static const Color surfaceRaised = Color(0xFF403124);
  static const Color accent = Color(0xFFD6AD62);
  static const Color accentLight = Color(0xFFF1D9A7);
  static const Color camel = Color(0xFFB88D63);
  static const Color textPrimary = Color(0xFFFFF5E7);

  static ThemeData get dark => ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: accent,
          brightness: Brightness.dark,
          surface: surface,
          primary: accent,
          secondary: camel,
        ),
        useMaterial3: true,
        fontFamily: 'Cairo',
        appBarTheme: const AppBarTheme(
          backgroundColor: background,
          foregroundColor: textPrimary,
          centerTitle: true,
          elevation: 0,
        ),
        cardTheme: const CardThemeData(
          color: surface,
          elevation: 5,
          shadowColor: Color(0x66000000),
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(20)),
            side: BorderSide(color: Color(0x55D6AD62)),
          ),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: surface,
          indicatorColor: accent.withValues(alpha: 0.22),
          labelTextStyle: WidgetStateProperty.all(
            const TextStyle(color: textPrimary, fontWeight: FontWeight.w600),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: accent,
            foregroundColor: Color(0xFF241A10),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
      );
}
