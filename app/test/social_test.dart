import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:upsglam/controllers/publicaciones_controller.dart';
import 'package:upsglam/models/publicacion.dart';
import 'package:upsglam/routes/app_routes.dart';
import 'package:upsglam/routes/router.dart';
import 'package:upsglam/services/repositorio_falso.dart';

import 'ayudas.dart';

/// Crea una publicación mía (la foto falsa se guarda en un archivo: necesita tiempo real).
Future<Publicacion> _publicarMia(WidgetTester tester, RepositorioFalso repo) async {
  final pub = await tester.runAsync(() async {
    final proc = await repo.procesar(
        bytes: fotoDePrueba(), nombreArchivo: 'f.png', filtro: 'ups', nivel: 'medio');
    return repo.publicar(procesamientoId: proc.id, descripcion: 'Mi foto UPS');
  });
  return pub!;
}

Future<void> _ir(WidgetTester tester, ProviderContainer c, String ruta) async {
  c.read(routerProvider).push(ruta);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('el badge de actividad se limpia al abrir y muestra nuevos seguidores',
      (tester) async {
    telefonoAlto(tester);
    final (_, contenedor) = await abrirApp(tester);
    await entrar(tester);

    final badge = find.byKey(const Key('avisos-nuevos-badge'));
    expect(tester.widget<Badge>(badge).isLabelVisible, isTrue);
    expect(contenedor.read(avisosNuevosProvider).valueOrNull, 2);

    await tester.tap(find.byTooltip('Actividad'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('empezó a seguirte', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('Seguir'), findsOneWidget);
    expect(contenedor.read(avisosNuevosProvider).valueOrNull, 0);
  });

  testWidgets('el feed muestra el sello GPU y su recorrido', (tester) async {
    telefonoAlto(tester);
    await abrirApp(tester, vaciarFeed: false);
    await entrar(tester);

    expect(find.textContaining('GPU ·'), findsWidgets);
    final sello = find.byKey(const Key('sello-gpu')).first;
    await tester.ensureVisible(sello);
    await tester.pumpAndSettle();
    await tester.tap(sello);
    // La foto escucha el doble toque (like): el toque simple se resuelve al vencer esa espera.
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('Así se procesó tu foto'), findsOneWidget);
  });

  testWidgets('comentarios: publicar y recibir uno en vivo', (tester) async {
    telefonoAlto(tester);
    final (repo, c) = await abrirApp(tester);
    await entrar(tester);
    final pub = await _publicarMia(tester, repo);
    await _ir(tester, c, AppRoutes.comentariosDe(pub.id));

    expect(find.text('En vivo'), findsOneWidget);
    expect(find.text('Aún no hay comentarios'), findsOneWidget);
    final publicar = find.widgetWithText(TextButton, 'Publicar');
    expect(tester.widget<TextButton>(publicar).onPressed, isNull); // vacío: deshabilitado

    await tester.enterText(find.byType(TextField), 'Quedó brutal');
    await tester.pump();
    await tester.tap(publicar);
    await tester.pumpAndSettle();
    expect(find.textContaining('Quedó brutal', findRichText: true), findsOneWidget);

    // Llega un comentario desde "otro teléfono": Realtime avisa y la lista se actualiza sola.
    await repo.comentar(pub.id, '¿Cuánto tardó la GPU?');
    await tester.pump(const Duration(milliseconds: 500)); // los avisos se agrupan 250 ms
    await tester.pumpAndSettle();
    expect(find.textContaining('¿Cuánto tardó la GPU?', findRichText: true), findsOneWidget);
  });

  testWidgets('perfil de otro: bloquear oculta sus publicaciones', (tester) async {
    telefonoAlto(tester);
    final (_, c) = await abrirApp(tester);
    await entrar(tester);
    await _ir(tester, c, AppRoutes.perfilDe('u1'));
    expect(find.text('michi'), findsOneWidget);
    expect(find.text('Editar perfil'), findsNothing);

    await tester.tap(find.byTooltip('Opciones'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bloquear a michi'));
    await tester.pumpAndSettle();
    expect(find.text('Usuario bloqueado'), findsOneWidget);
    await tester.tap(find.text('Entendido'));
    await tester.pumpAndSettle();
    expect(find.text('Bloqueaste a esta cuenta'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Desbloquear'), findsOneWidget);
  });

  testWidgets('perfil muestra seguidores y seguidos, seguir alterna y abre su lista', (tester) async {
    telefonoAlto(tester);
    final (repo, c) = await abrirApp(tester);
    await entrar(tester);
    await _ir(tester, c, AppRoutes.perfilDe('u1'));

    expect(find.text('Seguidores'), findsOneWidget);
    expect(find.text('Seguidos'), findsOneWidget);
    expect(find.text('Seguir'), findsOneWidget);
    await tester.tap(find.text('Seguir'));
    await tester.pumpAndSettle();
    expect(find.text('Siguiendo'), findsOneWidget);
    expect((await repo.perfil('u1')).seguidores, 1);

    await tester.tap(find.text('Seguidores'));
    await tester.pumpAndSettle();
    expect(find.text('andres'), findsOneWidget);
    expect(find.text('Andrés Morocho'), findsOneWidget);
    await tester.tap(find.text('andres'));
    await tester.pumpAndSettle();
    expect(find.text('Editar perfil'), findsOneWidget);
  });

  testWidgets('eliminar mi publicación pide confirmación y deja el historial', (tester) async {
    telefonoAlto(tester);
    final (repo, c) = await abrirApp(tester);
    await entrar(tester);
    final pub = await _publicarMia(tester, repo);
    await _ir(tester, c, AppRoutes.publicacionDe(pub.id));

    await tester.tap(find.byTooltip('Opciones'));
    await tester.pumpAndSettle();
    expect(find.text('Ver detalles de la edición'), findsOneWidget);
    await tester.tap(find.text('Eliminar publicación'));
    await tester.pumpAndSettle();
    expect(find.textContaining('La imagen sigue en tu historial'), findsOneWidget);
    await tester.tap(find.text('Sí, eliminar'));
    await tester.pumpAndSettle();

    expect(await repo.feed(), isEmpty);
    expect((await repo.historial()).single.publicado, isFalse);
  });

  testWidgets('editar perfil guarda nombre y bio', (tester) async {
    telefonoAlto(tester);
    final (repo, c) = await abrirApp(tester);
    await entrar(tester);
    await _ir(tester, c, AppRoutes.editarPerfil);
    expect(find.text('El correo no se puede cambiar. Tu nombre de usuario debe ser único.'),
        findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'Biografía'), 'Grupo H · UPS');
    await tester.tap(find.text('Listo'));
    await tester.pumpAndSettle();
    expect((await repo.perfil(RepositorioFalso.yoId)).bio, 'Grupo H · UPS');
  });
}
