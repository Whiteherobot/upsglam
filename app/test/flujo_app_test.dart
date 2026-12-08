import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:upsglam/controllers/feed_controller.dart';
import 'package:upsglam/models/error_api.dart';
import 'package:upsglam/providers/app_providers.dart';

import 'ayudas.dart';

void main() {
  testWidgets('sin sesión abre el login y valida los campos', (tester) async {
    await abrirApp(tester);
    expect(find.text('Entrar'), findsOneWidget);
    await tester.tap(find.text('Entrar'));
    await tester.pump();
    expect(find.text('Este campo es obligatorio'), findsNWidgets(2));
  });

  testWidgets('login con datos falsos lleva al feed vacío', (tester) async {
    await abrirApp(tester);
    await entrar(tester);
    expect(find.text('Aún no hay fotos'), findsOneWidget);
    expect(find.text('Subir mi primera foto'), findsOneWidget);
  });

  testWidgets('error del feed muestra reintentar y se recupera', (
    tester,
  ) async {
    final (repo, container) = await abrirApp(tester);
    await entrar(tester);
    repo.fallarCon = TipoError.colaLlena;
    container.invalidate(feedControllerProvider);
    await tester.pumpAndSettle();
    expect(find.text('El servidor está ocupado'), findsOneWidget);
    repo.fallarCon = null;
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.text('Aún no hay fotos'), findsOneWidget);
  });

  testWidgets('Configuración guarda la URL y la prueba', (tester) async {
    telefonoAlto(tester);
    await abrirApp(tester);
    await entrar(tester);
    await irAConfiguracion(tester);
    await tester.scrollUntilVisible(
      find.byKey(const Key('campo-url')),
      350,
      scrollable: find.descendant(of: find.byKey(const Key('lista-ajustes')), matching: find.byType(Scrollable)).first,
    );
    await tester.enterText(find.byKey(const Key('campo-url')), 'http://10.0.0.7:8080/');
    await tester.tap(find.text('Guardar y probar'));
    await tester.pumpAndSettle();
    expect(find.text('Conectado · responde en 42 ms'), findsOneWidget);
    expect(find.text('http://10.0.0.7:8080'), findsOneWidget);
  });

  testWidgets('URL inválida no se guarda', (tester) async {
    telefonoAlto(tester);
    await abrirApp(tester);
    await entrar(tester);
    await irAConfiguracion(tester);
    await tester.scrollUntilVisible(
      find.byKey(const Key('campo-url')),
      350,
      scrollable: find.descendant(of: find.byKey(const Key('lista-ajustes')), matching: find.byType(Scrollable)).first,
    );
    await tester.enterText(find.byKey(const Key('campo-url')), '192.168.1.50');
    await tester.tap(find.text('Guardar y probar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Escribe una URL'), findsOneWidget);
  });

  testWidgets('5 toques en Versión activan el modo desarrollador', (
    tester,
  ) async {
    telefonoAlto(tester);
    final (_, container) = await abrirApp(tester);
    await entrar(tester);
    await irAConfiguracion(tester);
    await tester.scrollUntilVisible(
      find.text('Versión'),
      350,
      scrollable: find.descendant(of: find.byKey(const Key('lista-ajustes')), matching: find.byType(Scrollable)).first,
    );
    await tester.ensureVisible(find.text('Versión'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.text('Versión'));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(container.read(modoDesarrolladorProvider), isTrue);
  });

  testWidgets('cerrar sesión vuelve al login', (tester) async {
    telefonoAlto(tester);
    await abrirApp(tester);
    await entrar(tester);
    await irAConfiguracion(tester);
    await tester.scrollUntilVisible(
      find.text('Cerrar sesión'),
      350,
      scrollable: find.descendant(of: find.byKey(const Key('lista-ajustes')), matching: find.byType(Scrollable)).first,
    );
    await tester.ensureVisible(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();
    expect(find.text('Entrar'), findsOneWidget);
  });

  testWidgets('mi perfil muestra pestañas y el botón Editar perfil', (
    tester,
  ) async {
    await abrirApp(tester);
    await entrar(tester);
    await tester.tap(find.byTooltip('Perfil'));
    await tester.pumpAndSettle();
    expect(find.text('andres'), findsOneWidget);
    expect(find.text('Editar perfil'), findsOneWidget);
    expect(find.text('Aún no hay publicaciones'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.history));
    await tester.pumpAndSettle();
    expect(find.text('Aún no hay ediciones'), findsOneWidget);
  });
}
