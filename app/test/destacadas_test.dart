import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:upsglam/controllers/editor_controller.dart';
import 'package:upsglam/routes/app_routes.dart';
import 'package:upsglam/routes/router.dart';

import 'ayudas.dart';

void main() {
  testWidgets('la destacada de otro perfil se abre y el nombre del autor lleva a su perfil',
      (tester) async {
    telefonoAlto(tester);
    final (_, c) = await abrirApp(tester);
    await entrar(tester);
    c.read(routerProvider).push(AppRoutes.perfilDe('u1'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('destacada-d1')), findsOneWidget);
    expect(find.byKey(const Key('perfil-nueva-destacada')), findsNothing); // no es mío
    await tester.tap(find.byKey(const ValueKey('destacada-d1')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Campus'), findsOneWidget); // título de la destacada en el visor

    // Tocar el nombre ya no retrocede: abre el perfil del autor.
    await tester.tap(find.byKey(const Key('visor-autor')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Michael Lata'), findsWidgets);
    expect(find.byKey(const Key('visor-autor')), findsNothing);
  });

  testWidgets('crear una destacada con una historia propia la muestra en mi perfil',
      (tester) async {
    telefonoAlto(tester);
    final (repo, c) = await abrirApp(tester);
    await entrar(tester);

    // Una historia propia (luego vencería; igual se puede destacar).
    c.read(editorProvider.notifier)
      ..elegirFoto(fotoDePrueba(), 'h.png')
      ..elegirFiltro('ups');
    await tester.runAsync(() => c.read(editorProvider.notifier).aplicar());
    final proc = c.read(editorProvider).resultado!;
    await tester.runAsync(() => repo.crearHistoria(proc.id));

    c.read(routerProvider).push(AppRoutes.nuevaDestacada);
    await tester.pumpAndSettle();
    final crear = find.byKey(const Key('crear-destacada'));
    expect(tester.widget<TextButton>(crear).onPressed, isNull);
    await tester.enterText(find.byKey(const Key('titulo-destacada')), 'Finde');
    await tester.tap(find.descendant(
        of: find.byKey(const Key('grilla-archivo')), matching: find.byType(GestureDetector)).first);
    await tester.pump();
    expect(find.text('1 historia elegida'), findsOneWidget);
    await tester.tap(crear);
    await tester.pumpAndSettle();

    final mias = await repo.destacadasDe('yo');
    expect(mias.single.titulo, 'Finde');
    c.read(routerProvider).go(AppRoutes.perfil);
    await tester.pumpAndSettle();
    expect(find.text('Finde'), findsOneWidget);
  });

  testWidgets('mantener presionada la foto de perfil la abre en grande', (tester) async {
    telefonoAlto(tester);
    final (_, c) = await abrirApp(tester);
    await entrar(tester);
    c.read(routerProvider).push(AppRoutes.perfilDe('u1'));
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const Key('perfil-avatar')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('foto-grande')), findsOneWidget);
    await tester.tap(find.byKey(const Key('foto-grande')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('foto-grande')), findsNothing);
  });
}
