import 'package:flutter/material.dart';

/// Nombres en la app de los 8 filtros del servicio GPU (README, tabla "Filtros").
/// Sirven mientras `GET /filtros` no responde y para mostrar el nombre en el feed.
class AppFiltros {
  const AppFiltros._();

  static const nombres = {
    'media': 'Suave',
    'nitidez': 'Nítido',
    'laplaciano': 'Contornos',
    'ups': 'Graduación UPS',
    'acuarela': 'Acuarela',
    'pelicula': 'Película',
    'glitch': 'Glitch VHS',
    'neon': 'Neón',
  };

  static const niveles = ['bajo', 'medio', 'alto'];

  static String nombre(String clave) => nombres[clave] ?? clave;

  /// Aproximación en el teléfono SOLO para el carrusel si no llegan las vistas previas de la GPU.
  /// El resultado real siempre lo calcula el kernel; esto no se envía ni se publica.
  static ColorFilter? aproximacion(String clave) => switch (clave) {
        'ups' => const ColorFilter.matrix([
            0.85, 0.15, 0.05, 0, 18, //
            0.12, 0.78, 0.10, 0, 12,
            0.08, 0.20, 0.62, 0, 32,
            0, 0, 0, 1, 0,
          ]),
        'laplaciano' => const ColorFilter.matrix([
            -0.6, -1.2, -0.2, 0, 400, //
            -0.6, -1.2, -0.2, 0, 400,
            -0.6, -1.2, -0.2, 0, 400,
            0, 0, 0, 1, 0,
          ]),
        'acuarela' => const ColorFilter.matrix([
            0.34, 0.33, 0.33, 0, 24, //
            0.34, 0.33, 0.33, 0, 24,
            0.34, 0.33, 0.33, 0, 24,
            0, 0, 0, 1, 0,
          ]),
        'pelicula' => const ColorFilter.matrix([
            0.86, 0.12, 0.02, 0, 8, //
            0.10, 0.82, 0.08, 0, 5,
            0.06, 0.16, 0.70, 0, 0,
            0, 0, 0, 1, 0,
          ]),
        'glitch' => const ColorFilter.matrix([
            1.05, 0.05, 0.15, 0, 14, //
            0.04, 0.92, 0.10, 0, 0,
            0.12, 0.18, 1.05, 0, 12,
            0, 0, 0, 1, 0,
          ]),
        'neon' => const ColorFilter.matrix([
            -0.45, -0.35, 0.10, 0, 32, //
            -0.35, -0.25, 0.15, 0, 66,
            -0.15, 0.10, 0.55, 0, 100,
            0, 0, 0, 1, 0,
          ]),
        'nitidez' => const ColorFilter.matrix([
            1.35, 0, 0, 0, -30, //
            0, 1.35, 0, 0, -30,
            0, 0, 1.35, 0, -30,
            0, 0, 0, 1, 0,
          ]),
        'media' => const ColorFilter.mode(Color(0x22FFFFFF), BlendMode.srcOver),
        _ => null,
      };
}
