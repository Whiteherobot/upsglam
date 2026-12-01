import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:upsglam/app.dart';
import 'package:upsglam/models/error_api.dart';
import 'package:upsglam/providers/app_providers.dart';
import 'package:upsglam/services/repositorio_falso.dart';

Future<RepositorioFalso> _abrirApp(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final repo = RepositorioFalso(latencia: Duration.zero);
  // El feed falso trae fotos de internet; aquí se vacía para no depender de la red.
  for (final p in await repo.feed()) {
    await repo.eliminarPublicacion(p.id);
  }
  await tester.pumpWidget(ProviderScope(
    overrides: [
      preferenciasProvider.overrideWithValue(prefs),
      repositorioProvider.overrideWithValue(repo),
    ],
    child: const UpsglamApp(),
  ));
  await tester.pumpAndSettle();
  return repo;
}

Future<void> _entrar(WidgetTester tester) async {
  await tester.enterText(find.byType(TextFormField).at(0), 'andres@est.ups.edu.ec');
  await tester.enterText(find.byType(TextFormField).at(1), 'contrasena123');
  await tester.tap(find.text('Entrar'));
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('sin sesión abre el login y valida los campos', (tester) async {
    await _abrirApp(tester);
    expect(find.text('Entrar'), findsOneWidget);
    await tester.tap(find.text('Entrar'));
    await tester.pump();
    expect(find.text('Este campo es obligatorio'), findsNWidgets(2));
  });

  testWidgets('login con datos falsos lleva al feed vacío', (tester) async {
    await _abrirApp(tester);
    await _entrar(tester);
    expect(find.text('Aún no hay fotos'), findsOneWidget);
  });

  testWidgets('error del feed muestra reintentar y se recupera', (tester) async {
    final repo = await _abrirApp(tester);
    repo.fallarCon = TipoError.colaLlena;
    await _entrar(tester);
    expect(find.text('El servidor está ocupado'), findsOneWidget);
    repo.fallarCon = null;
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.text('Aún no hay fotos'), findsOneWidget);
  });

  testWidgets('Configuración guarda la URL y la prueba', (tester) async {
    await _abrirApp(tester);
    await _entrar(tester);
    await tester.tap(find.byTooltip('Configuración'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'http://10.0.0.7:8080/');
    await tester.tap(find.text('Guardar y probar'));
    await tester.pumpAndSettle();
    expect(find.text('Conectado · responde en 42 ms'), findsOneWidget);
    expect(find.text('http://10.0.0.7:8080'), findsOneWidget);
  });

  testWidgets('URL inválida no se guarda', (tester) async {
    await _abrirApp(tester);
    await _entrar(tester);
    await tester.tap(find.byTooltip('Configuración'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '192.168.1.50');
    await tester.tap(find.text('Guardar y probar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Escribe una URL'), findsOneWidget);
  });
}
