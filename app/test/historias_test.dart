import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:upsglam/controllers/editor_controller.dart';
import 'package:upsglam/routes/app_routes.dart';
import 'package:upsglam/routes/router.dart';

import 'ayudas.dart';

void main() {
  testWidgets('el feed muestra la fila y el visor avanza al tocar a la derecha', (tester) async {
    telefonoAlto(tester);
    final (_, contenedor) = await abrirApp(tester, vaciarFeed: false);
    await entrar(tester);

    expect(find.byKey(const Key('fila-historias')), findsOneWidget);
    expect(find.text('Tu historia'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('historia-autor-u1')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('visor-h2')), findsOneWidget);

    await tester.tapAt(const Offset(320, 420));
    await tester.pump();
    expect(find.byKey(const ValueKey('visor-h1')), findsOneWidget);
    contenedor.read(routerProvider).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  });

  testWidgets('compartir como historia la agrega al grupo propio', (tester) async {
    telefonoAlto(tester);
    final (repo, contenedor) = await abrirApp(tester);
    await entrar(tester);

    contenedor.read(editorProvider.notifier)
      ..elegirFoto(fotoDePrueba(), 'historia.png')
      ..elegirFiltro('ups');
    await tester.runAsync(() => contenedor.read(editorProvider.notifier).aplicar());
    contenedor.read(routerProvider).push(AppRoutes.compartir);
    await tester.pumpAndSettle();

    await tester.tap(find.descendant(
        of: find.byKey(const Key('tipo-compartir')), matching: find.text('Tu historia')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compartir en tu historia'));
    await tester.pumpAndSettle();

    final mio = (await repo.historias()).first;
    expect(mio.autor.usuario, 'andres');
    expect(mio.historias, hasLength(1));
    expect(mio.historias.single.filtro, 'ups');
  });
}
