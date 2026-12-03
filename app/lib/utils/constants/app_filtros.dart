import 'package:flutter/material.dart';

/// Nombres en la app de los 6 filtros del servicio GPU (README, tabla "Filtros").
/// Sirven mientras `GET /filtros` no responde y para mostrar el nombre en el feed.
class AppFiltros {
  const AppFiltros._();

  static const nombres = {
    'media': 'Suave',
    'nitidez': 'Nítido',
    'laplaciano': 'Contornos',
    'sobel': 'Bordes',
    'relieve': 'Relieve',
    'ups': 'Efecto UPS',
  };

  static const niveles = ['bajo', 'medio', 'alto'];

  static String nombre(String clave) => nombres[clave] ?? clave;

  /// Aproximación en el teléfono SOLO para el carrusel si no llegan las vistas previas de la GPU.
  /// El resultado real siempre lo calcula el kernel; esto no se envía ni se publica.
  static ColorFilter? aproximacion(String clave) => switch (clave) {
        'ups' => const ColorFilter.matrix([
            0.10, 0.25, 0.05, 0, 10, //
            0.15, 0.35, 0.10, 0, 30,
            0.05, 0.15, 0.30, 0, 80,
            0, 0, 0, 1, 0,
          ]),
        'laplaciano' || 'sobel' => const ColorFilter.matrix([
            -0.6, -1.2, -0.2, 0, 400, //
            -0.6, -1.2, -0.2, 0, 400,
            -0.6, -1.2, -0.2, 0, 400,
            0, 0, 0, 1, 0,
          ]),
        'relieve' => const ColorFilter.matrix([
            0.25, 0.5, 0.1, 0, 60, //
            0.25, 0.5, 0.1, 0, 60,
            0.25, 0.5, 0.1, 0, 60,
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
