import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:upsglam/app.dart';
import 'package:upsglam/providers/app_providers.dart';
import 'package:upsglam/services/repositorio_falso.dart';

/// PNG pequeño y válido para las pruebas (la foto "elegida").
Uint8List fotoDePrueba({int lado = 64}) =>
    Uint8List.fromList(img.encodePng(img.Image(width: lado, height: lado)));

/// Abre la app con datos falsos sin latencia. `vaciarFeed` evita las fotos de internet.
Future<(RepositorioFalso, ProviderContainer)> abrirApp(WidgetTester tester,
    {bool vaciarFeed = true, List<Override> extra = const []}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final repo = RepositorioFalso(latencia: Duration.zero);
  if (vaciarFeed) {
    for (final p in await repo.feed()) {
      await repo.eliminarPublicacion(p.id);
    }
  }
  final contenedor = ProviderContainer(overrides: [
    preferenciasProvider.overrideWithValue(prefs),
    repositorioProvider.overrideWithValue(repo),
    ...extra,
  ]);
  addTearDown(contenedor.dispose);
  await tester.pumpWidget(
      UncontrolledProviderScope(container: contenedor, child: const UpsglamApp()));
  await tester.pumpAndSettle();
  return (repo, contenedor);
}

Future<void> entrar(WidgetTester tester) async {
  await tester.enterText(find.byType(TextFormField).at(0), 'andres@est.ups.edu.ec');
  await tester.enterText(find.byType(TextFormField).at(1), 'contrasena123');
  await tester.tap(find.text('Entrar'));
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

Future<void> irAConfiguracion(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Perfil'));
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Configuración'));
  await tester.pumpAndSettle();
}

/// Las pantallas largas no caben en 800×600: se usa un teléfono alto.
void telefonoAlto(WidgetTester tester) {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}
