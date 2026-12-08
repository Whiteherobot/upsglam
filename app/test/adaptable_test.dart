import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:upsglam/widgets/common/imagen_red.dart';
import 'ayudas.dart';

void main() {
  testWidgets('en tablet usa barra lateral y Buscar muestra Explorar', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await abrirApp(tester, vaciarFeed: false);
    await entrar(tester);

    expect(find.byKey(const Key('barra-lateral')), findsOneWidget);
    expect(find.byKey(const Key('barra-inferior')), findsNothing);

    await tester.tap(find.byTooltip('Buscar'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('grilla-explorar')), findsOneWidget);
    expect(find.byType(ImagenRed), findsWidgets);
    final grilla = tester.widget<GridView>(find.byKey(const Key('grilla-explorar')));
    expect(
      (grilla.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount).crossAxisCount,
      4,
    );
  });

  testWidgets('Nueva publicación en tablet horizontal no se desborda', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await abrirApp(tester, vaciarFeed: false);
    await entrar(tester);
    await tester.tap(find.byTooltip('Nueva publicación').first);
    await tester.pumpAndSettle();

    expect(find.text('Elige una foto para empezar'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
