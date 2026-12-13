import 'package:flutter/material.dart';

class G4Colors {
  static const navy = Color(0xFF1B1035);
  static const ink = Color(0xFF241A3D);
  static const teal = Color(0xFF00C2A8);
  static const orange = Color(0xFFFF6B1A);
  static const pink = Color(0xFFFF2E88);
  static const violet = Color(0xFF6C3BFF);
  static const yellow = Color(0xFFFFC300);
  static const bg = Color(0xFFFFF7EC);
}

ThemeData g4Theme() {
  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: G4Colors.bg,
    colorScheme: ColorScheme.fromSeed(
      seedColor: G4Colors.violet,
      primary: G4Colors.violet,
      secondary: G4Colors.teal,
      surface: Colors.white,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: G4Colors.navy,
      foregroundColor: Colors.white,
      elevation: 0,
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: G4Colors.orange,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      filled: true,
      fillColor: Colors.white,
    ),
  );
}
