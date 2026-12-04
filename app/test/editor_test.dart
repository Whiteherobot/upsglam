import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:upsglam/controllers/editor_controller.dart';
import 'package:upsglam/models/error_api.dart';
import 'package:upsglam/models/procesamiento.dart';
import 'package:upsglam/providers/app_providers.dart';
import 'package:upsglam/services/repositorio_falso.dart';

import 'ayudas.dart';

/// Repositorio que cuenta cuántas veces se llamó a procesar.
class _RepoLento extends RepositorioFalso {
  _RepoLento() : super(latencia: Duration.zero);
  int llamadas = 0;

  @override
  Future<Procesamiento> procesar({
    required List<int> bytes,
    required String nombreArchivo,
    required String filtro,
    required String nivel,
  }) async {
    llamadas++;
    // Cede el turno: el segundo "aplicar" llega mientras este sigue en curso.
    await Future<void>.delayed(Duration.zero);
    return super.procesar(
      bytes: bytes,
      nombreArchivo: nombreArchivo,
      filtro: filtro,
      nivel: nivel,
    );
  }
}

Future<ProviderContainer> _contenedor(RepositorioFalso repo) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final c = ProviderContainer(
    overrides: [
      preferenciasProvider.overrideWithValue(prefs),
      repositorioProvider.overrideWithValue(repo),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

/// El carrusel se desliza como el de Instagram: arrastra hasta ver el filtro y lo toca.
Future<void> _elegirEnCarrusel(WidgetTester tester, String nombre) async {
  await tester.dragUntilVisible(
    find.text(nombre),
    find.byType(ListView).last,
    const Offset(-150, 0),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text(nombre));
  await tester.pump();
}

/// El repositorio falso guarda la foto en un archivo: el toque y la escritura corren con
/// tiempo real (runAsync); luego se dibujan unos cuadros sin esperar a que todo quede quieto.
Future<void> _tocarYEsperar(WidgetTester tester, Finder boton) async {
  await tester.runAsync(() async {
    await tester.tap(boton);
    await Future<void>.delayed(const Duration(milliseconds: 300));
  });
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  test('elegir filtro no envía; Aplicar sí, y una sola vez', () async {
    final repo = _RepoLento();
    final c = await _contenedor(repo);
    final ed = c.read(editorProvider.notifier);
    ed.elegirFoto(fotoDePrueba(), 'f.png');
    ed.elegirFiltro('ups');
    expect(c.read(editorProvider).fase, FaseEditor.sinAplicar);
    expect(repo.llamadas, 0);

    final a = ed.aplicar();
    final b = ed.aplicar(); // doble toque: se ignora
    expect(c.read(editorProvider).aplicando, isTrue);
    await Future.wait([a, b]);
    expect(repo.llamadas, 1);
    expect(c.read(editorProvider).fase, FaseEditor.listo);
    expect(c.read(editorProvider).puedeSeguir, isTrue);

    // Cambiar el nivel invalida el resultado: hay que volver a aplicar.
    ed.elegirNivel('alto');
    expect(c.read(editorProvider).fase, FaseEditor.sinAplicar);
    expect(c.read(editorProvider).resultado, isNull);
  });

  test(
    '413 imagen_muy_grande: reducir y enviar deja la foto en el límite',
    () async {
      final repo = RepositorioFalso(
        latencia: Duration.zero,
        fallarCon: TipoError.imagenMuyGrande,
      );
      final c = await _contenedor(repo);
      final ed = c.read(editorProvider.notifier);
      ed.elegirFoto(fotoDePrueba(lado: 300), 'grande.png');
      ed.elegirFiltro('media');
      await ed.aplicar();
      final e = c.read(editorProvider);
      expect(e.fase, FaseEditor.error);
      expect(e.error!.maxLado, 4096);

      repo.fallarCon = null;
      await ed.reducirYAplicar();
      expect(c.read(editorProvider).fase, FaseEditor.listo);
    },
  );

  test(
    'publicar usa el procesamiento y borrar la publicación deja el historial',
    () async {
      final repo = RepositorioFalso(latencia: Duration.zero);
      final proc = await repo.procesar(
        bytes: fotoDePrueba(),
        nombreArchivo: 'f.png',
        filtro: 'ups',
        nivel: 'medio',
      );
      final pub = await repo.publicar(
        procesamientoId: proc.id,
        descripcion: 'hola',
      );
      expect((await repo.historial()).single.publicacionId, pub.id);
      await repo.eliminarPublicacion(pub.id);
      final h = await repo.historial();
      expect(h.single.id, proc.id);
      expect(h.single.publicado, isFalse);
    },
  );

  testWidgets(
    'pantalla de filtros: Aplicar → Listo → Siguiente → Compartir → feed',
    (tester) async {
      telefonoAlto(tester);
      final (_, c) = await abrirApp(tester);
      await entrar(tester);
      c.read(editorProvider.notifier).elegirFoto(fotoDePrueba(), 'f.png');
      await tester.tap(find.byTooltip('Nueva publicación').first);
      await tester.pumpAndSettle();
      // Al abrir "Nueva" el editor se reinicia; se elige la foto como lo haría image_picker.
      c.read(editorProvider.notifier).elegirFoto(fotoDePrueba(), 'f.png');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Siguiente'));
      await tester.pumpAndSettle();

      final aplicar = find.byKey(const Key('boton-aplicar'));
      expect(
        tester.widget<FilledButton>(aplicar).onPressed,
        isNotNull,
      ); // Filtro predeterminado
      await _elegirEnCarrusel(tester, 'Neón');
      expect(
        find.text('Toca Aplicar para procesarla en la GPU'),
        findsOneWidget,
      );
      await _tocarYEsperar(tester, aplicar);
      expect(find.text('Listo'), findsOneWidget);

      await tester.tap(find.text('Siguiente'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Campus con sello UPS');
      // Guardar copia usa la galería real: se apaga en la prueba.
      await tester.tap(find.byType(Switch));
      await tester.pump();
      await tester.tap(find.text('Compartir'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Campus con sello UPS', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('Neón'), findsOneWidget);
    },
  );

  testWidgets(
    'error de cola llena en filtros muestra la tarjeta con Reintentar',
    (tester) async {
      telefonoAlto(tester);
      final (repo, c) = await abrirApp(tester);
      await entrar(tester);
      await tester.tap(find.byTooltip('Nueva publicación').first);
      await tester.pumpAndSettle();
      c.read(editorProvider.notifier).elegirFoto(fotoDePrueba(), 'f.png');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Siguiente'));
      await tester.pumpAndSettle();
      await _elegirEnCarrusel(tester, 'Neón');
      repo.fallarCon = TipoError.colaLlena;
      await _tocarYEsperar(tester, find.byKey(const Key('boton-aplicar')));
      expect(find.text('El servidor está ocupado'), findsWidgets);
      expect(find.text('HTTP 503'), findsOneWidget);
      repo.fallarCon = null;
      await _tocarYEsperar(tester, find.text('Reintentar'));
      expect(find.text('Listo'), findsOneWidget);
    },
  );
}
