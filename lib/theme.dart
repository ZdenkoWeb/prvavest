import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'config.dart';

/// Fontovi kao na sajtu: naslovi i tekst u "STIX Two Text" (serif),
/// a sitni natpisi (autor, datum, dugmad) u čistom sans fontu.
class AppText {
  static TextStyle _font(String family, double size, FontWeight weight,
      Color color, double? height, TextStyle fallback) {
    final base = TextStyle(
        fontSize: size, fontWeight: weight, color: color, height: height);
    try {
      return GoogleFonts.getFont(family, textStyle: base);
    } catch (_) {
      return fallback.merge(base);
    }
  }

  static TextStyle serif(double size, FontWeight weight, Color color,
          {double? height}) =>
      _font('STIX Two Text', size, weight, color, height,
          const TextStyle(fontFamily: 'serif'));

  static TextStyle sans(double size, FontWeight weight, Color color,
          {double? height}) =>
      _font('DM Sans', size, weight, color, height,
          const TextStyle(fontFamily: 'sans-serif'));
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppConfig.brandColor,
    primary: AppConfig.brandColor,
    surface: Colors.white,
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: Colors.white,
    textTheme: GoogleFonts.dmSansTextTheme(),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: AppConfig.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      centerTitle: true,
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: AppConfig.ink,
      unselectedLabelColor: AppConfig.muted,
      indicatorColor: AppConfig.brandColor,
      dividerColor: const Color(0xFFE8E8EC),
      labelStyle: AppText.sans(13, FontWeight.w700, AppConfig.ink),
      unselectedLabelStyle: AppText.sans(13, FontWeight.w600, AppConfig.muted),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: AppConfig.brandColor.withAlpha(36),
      surfaceTintColor: Colors.transparent,
    ),
    dividerTheme: const DividerThemeData(color: Color(0xFFE8E8EC), space: 1),
  );
}
