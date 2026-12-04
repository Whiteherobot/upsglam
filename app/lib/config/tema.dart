import 'package:flutter/material.dart';

import '../utils/constants/app_colores.dart';

ThemeData temaUpsglam() {
  final esquema = ColorScheme.fromSeed(
    seedColor: AppColores.azul,
    primary: AppColores.azul,
    secondary: AppColores.oro,
    error: AppColores.error,
    surface: Colors.white,
  );
  final bordeCampo = OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: const BorderSide(color: Color(0xFFD1D5DB)),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: esquema,
    scaffoldBackgroundColor: Colors.white,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: AppColores.tinta,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      centerTitle: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFFF9FAFB),
      border: bordeCampo,
      enabledBorder: bordeCampo,
      focusedBorder: bordeCampo.copyWith(
        borderSide: const BorderSide(color: AppColores.azul, width: 2),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColores.azul,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColores.azul,
        minimumSize: const Size(48, 48),
      ),
    ),
  );
}

ThemeData temaOscuro() {
  const fondo = Color(0xFF101820);
  const superficie = Color(0xFF1B2733);
  const doradoUps = Color(0xFFFDB913);
  final esquema = ColorScheme.fromSeed(
    seedColor: AppColores.azul,
    brightness: Brightness.dark,
    // El azul UPS no se lee sobre fondo oscuro: se usa una versión clara.
    primary: const Color(0xFF9DBBFF),
    onPrimary: AppColores.azul,
    secondary: doradoUps,
    error: AppColores.error,
    surface: superficie,
  );
  final bordeCampo = OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: const BorderSide(color: Color(0xFF45515D)),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: esquema,
    scaffoldBackgroundColor: fondo,
    appBarTheme: const AppBarTheme(
      backgroundColor: fondo,
      foregroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      centerTitle: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: superficie,
      border: bordeCampo,
      enabledBorder: bordeCampo,
      focusedBorder: bordeCampo.copyWith(
        borderSide: const BorderSide(color: doradoUps, width: 2),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: doradoUps,
        foregroundColor: AppColores.azul,
        minimumSize: const Size.fromHeight(50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: doradoUps,
        minimumSize: const Size(48, 48),
      ),
    ),
  );
}
