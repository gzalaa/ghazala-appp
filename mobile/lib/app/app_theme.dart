import 'package:flutter/material.dart';

/// Shared Ghazala dark theme. Keep brand colors and typography centralized.
abstract final class GhazalaAppTheme {
  static const Color background = Color(0xFF100D17);
  static const Color surface = Color(0xFF231D2D);
  static const Color accent = Color(0xFFB78BFF);

  static ThemeData get dark => ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: accent,
          brightness: Brightness.dark,
          surface: surface,
        ),
        useMaterial3: true,
        fontFamily: 'Cairo',
        appBarTheme: const AppBarTheme(
          backgroundColor: background,
          centerTitle: true,
        ),
      );
}
