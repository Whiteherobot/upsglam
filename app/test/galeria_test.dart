import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:upsglam/controllers/editor_controller.dart';
import 'package:upsglam/providers/app_providers.dart';
import 'package:upsglam/services/galeria.dart';

import 'ayudas.dart';

class _GaleriaFalsa implements Galeria {
  _GaleriaFalsa(this.permiso);
  final PermisoGaleria permiso;
  int pedidas = 0;

  @override
  Future<PermisoGaleria> pedirPermiso() async => permiso;

  @override
  Future<List<FotoGaleria>> fotos({required int pagina, int porPagina = 60}) async {
    pedidas++;
    if (pagina > 0) return const [];
    return [
      for (var i = 0; i < 6; i++)
        FotoGaleria(
          id: 'f$i',
          nombre: 'f$i.png',
          miniatura: () async => fotoDePrueba(lado: 16),
          completa: () async => fotoDePrueba(lado: 64 + i),
        ),
    ];
  }

  @override
  Future<void> abrirAjustes() async {}
}

void main() {
  testWidgets('Nueva publicación muestra la galería y elige la más reciente', (tester) async {
    telefonoAlto(tester);
    final (_, c) = await abrirApp(tester,
        extra: [galeriaProvider.overrideWithValue(_GaleriaFalsa(PermisoGaleria.concedido))]);
    await entrar(tester);
    await tester.tap(find.byTooltip('Nueva publicación').first);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('grilla-galeria')), findsOneWidget);
    expect(find.text('Recientes'), findsOneWidget);
    expect(c.read(editorProvider).foto, isNotNull); // la primera quedó elegida
    expect(find.text('Cámara'), findsNothing); // la cámara queda para historias

    await tester.tap(find.byType(GestureDetector).at(3));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('Siguiente'));
      await Future<void>.delayed(const Duration(milliseconds: 400));
    });
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const Key('boton-siguiente')), findsOneWidget); // ya en filtros
  });

  testWidgets('sin permiso explica y ofrece el selector del sistema', (tester) async {
    telefonoAlto(tester);
    await abrirApp(tester,
        extra: [galeriaProvider.overrideWithValue(_GaleriaFalsa(PermisoGaleria.denegado))]);
    await entrar(tester);
    await tester.tap(find.byTooltip('Nueva publicación').first);
    await tester.pumpAndSettle();

    expect(find.text('Permitir acceso a tus fotos'), findsOneWidget);
    expect(find.text('Galería'), findsOneWidget);
    expect(find.byKey(const Key('grilla-galeria')), findsNothing);
  });
}
