import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:upsglam/controllers/camara_controller.dart';
import 'package:upsglam/controllers/editor_controller.dart';
import 'package:upsglam/providers/app_providers.dart';

import 'ayudas.dart';

void main() {
  testWidgets('Tu GPU muestra las cifras del repositorio falso', (
    tester,
  ) async {
    telefonoAlto(tester);
    await abrirApp(tester);
    await entrar(tester);
    await irAConfiguracion(tester);

    expect(
      find.text(
        'Has procesado 42 fotos · 12,3 ms de GPU en total · Tu filtro favorito: Neón · 87 likes recibidos',
      ),
      findsOneWidget,
    );
  });

  testWidgets('elegir tema oscuro actualiza themeMode y queda guardado', (
    tester,
  ) async {
    telefonoAlto(tester);
    final (_, container) = await abrirApp(tester);
    await entrar(tester);
    await irAConfiguracion(tester);

    await tester.scrollUntilVisible(find.byKey(const Key('selector-tema')), 300,
        scrollable: find.descendant(of: find.byKey(const Key('lista-ajustes')), matching: find.byType(Scrollable)).first);
    await tester.tap(find.byKey(const Key('selector-tema')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Oscuro').last);
    await tester.pumpAndSettle();

    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    expect(container.read(temaProvider), ThemeMode.dark);
  });

  testWidgets('el filtro predeterminado se guarda y lo usan cámara y editor', (
    tester,
  ) async {
    telefonoAlto(tester);
    final (_, container) = await abrirApp(tester);
    await entrar(tester);
    await irAConfiguracion(tester);

    await tester.scrollUntilVisible(find.byKey(const Key('selector-filtro-predeterminado')), 300,
        scrollable: find.descendant(of: find.byKey(const Key('lista-ajustes')), matching: find.byType(Scrollable)).first);
    await tester.tap(find.byKey(const Key('selector-filtro-predeterminado')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Neón').last);
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('filtro_predeterminado'), 'neon');
    expect(container.read(camaraProvider).filtro, 'neon');
    container
        .read(editorProvider.notifier)
        .elegirFoto(fotoDePrueba(), 'prueba.png');
    expect(container.read(editorProvider).filtro, 'neon');
  });

  testWidgets('buscar en Configuración filtra; Notificaciones se puede apagar', (tester) async {
    telefonoAlto(tester);
    final (_, container) = await abrirApp(tester);
    await entrar(tester);
    await irAConfiguracion(tester);

    await tester.enterText(find.byKey(const Key('buscar-ajustes')), 'notif');
    await tester.pumpAndSettle();
    expect(find.text('Editar perfil'), findsNothing);
    expect(find.text('Notificaciones'), findsOneWidget);
    await tester.tap(find.text('Notificaciones'));
    await tester.pumpAndSettle();
    expect(container.read(notificacionesActivasProvider), isFalse);

    await tester.enterText(find.byKey(const Key('buscar-ajustes')), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('No hay ajustes con ese nombre.'), findsOneWidget);
  });
}
