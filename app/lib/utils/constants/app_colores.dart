import 'package:flutter/material.dart';

/// Paleta de la maqueta (tablero "Marca"). El texto dorado usa oroTexto por contraste.
class AppColores {
  const AppColores._();

  static const azul = Color(0xFF0B2D5B);
  static const azulOscuro = Color(0xFF06183A);
  static const oro = Color(0xFFF2B705);
  static const oroTexto = Color(0xFF8A6100);
  static const tinta = Color(0xFF111827);
  static const noche = Color(0xFF0A1424);
  static const textoSecundario = Color(0xFF4B5563);
  static const borde = Color(0xFFE5E7EB);
  static const fondoSuave = Color(0xFFF3F4F6);
  static const error = Color(0xFFB91C1C);
  static const exito = Color(0xFF166534);
  static const aviso = Color(0xFF854D0E);
}

extension ColoresTema on BuildContext {
  Color get textoSecundario => Theme.of(this).brightness == Brightness.dark
      ? const Color(0xFF9CA3AF)
      : AppColores.textoSecundario;
  Color get borde => Theme.of(this).brightness == Brightness.dark
      ? const Color(0xFF45515D)
      : AppColores.borde;
  Color get fondoSuave => Theme.of(this).brightness == Brightness.dark
      ? const Color(0xFF243241)
      : AppColores.fondoSuave;
  Color get oroTexto => Theme.of(this).brightness == Brightness.dark
      ? const Color(0xFFFDB913)
      : AppColores.oroTexto;
  Color get superficie => Theme.of(this).brightness == Brightness.dark
      ? Theme.of(this).colorScheme.surface
      : Colors.white;
  Color get fondo => Theme.of(this).brightness == Brightness.dark
      ? Theme.of(this).scaffoldBackgroundColor
      : Colors.white;
}
