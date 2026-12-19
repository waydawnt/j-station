import 'package:flutter/material.dart';

/// City-pop palette: peach paper, navy ink, hot pink and teal highlights.
class CityPop {
  static const peach = Color(0xFFFFE3D0);
  static const peachDeep = Color(0xFFFFD2B8);
  static const navy = Color(0xFF1F2A5A);
  static const navyDeep = Color(0xFF141A3D);
  static const navyLift = Color(0xFF2A3478);
  static const pink = Color(0xFFE8336B);
  static const pinkSoft = Color(0xFFFF7FA6);
  static const teal = Color(0xFF19C6C0);
  static const inkSoft = Color(0xFF4B5594);
}

ColorScheme cityPopScheme(Brightness b) {
  final dark = b == Brightness.dark;
  return ColorScheme(
    brightness: b,
    primary: dark ? CityPop.pinkSoft : CityPop.navy,
    onPrimary: dark ? CityPop.navy : CityPop.peach,
    secondary: dark ? CityPop.pinkSoft : CityPop.pink,
    onSecondary: dark ? CityPop.navy : Colors.white,
    tertiary: CityPop.teal,
    onTertiary: CityPop.navy,
    error: const Color(0xFFD7263D),
    onError: Colors.white,
    errorContainer: dark ? const Color(0xFF5A1F3A) : const Color(0xFFFFC2D1),
    onErrorContainer: dark ? CityPop.peach : const Color(0xFF6B0F2A),
    surface: dark ? CityPop.navyDeep : CityPop.peach,
    onSurface: dark ? CityPop.peach : CityPop.navy,
    onSurfaceVariant: dark ? const Color(0xFFE3BFB8) : CityPop.inkSoft,
    outline: dark ? const Color(0xFF8C92D6) : CityPop.navy,
    outlineVariant: dark ? const Color(0xFF3A4390) : const Color(0xFFE0B7A0),
    surfaceContainerHighest: dark ? CityPop.navyLift : CityPop.peachDeep,
  );
}
