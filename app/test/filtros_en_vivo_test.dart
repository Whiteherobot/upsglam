import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:upsglam/screens/camara/vista_filtrada.dart';
import 'package:upsglam/utils/constants/app_filtros.dart';

void main() {
  test('hay un shader del visor por cada filtro del servidor', () {
    expect(
      FiltrosEnVivo.shaders.keys.toSet(),
      AppFiltros.nombres.keys.toSet(),
    );
    for (final (archivo, _) in FiltrosEnVivo.shaders.values) {
      expect(File(archivo).existsSync(), isTrue, reason: archivo);
    }
  });

  testWidgets('sin soporte de shaders el visor usa el tinte, sin fallar', (
    tester,
  ) async {
    // Las pruebas corren sin Impeller: es el caso de un teléfono sin shaders.
    await tester.pumpWidget(
      const ProviderScope(
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: VistaFiltrada(filtro: 'ups', child: SizedBox(width: 10)),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(ColorFiltered), findsOneWidget);
    expect(find.byType(ImageFiltered), findsNothing);
  });
}
