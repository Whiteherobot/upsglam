import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:upsglam/controllers/feed_controller.dart';
import 'ayudas.dart';

void main() {
  testWidgets('correo no institucional deshabilita el registro', (tester) async {
    await abrirApp(tester);
    await tester.tap(find.text('Regístrate'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(2), 'ana@gmail.com');
    await tester.pump();

    expect(find.text('Usa tu correo institucional de la UPS'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Registrarme')).onPressed,
      isNull,
    );
  });

  testWidgets('Mi carrera filtra el feed falso', (tester) async {
    telefonoAlto(tester);
    final (_, container) = await abrirApp(tester, vaciarFeed: false);
    await entrar(tester);

    await tester.tap(find.text('Mi carrera'));
    await tester.pumpAndSettle();
    await container.read(feedControllerProvider.future);

    final publicaciones = container.read(feedControllerProvider).value!;
    expect(publicaciones.any((p) => p.id == 'p2'), isFalse);
    expect(publicaciones.any((p) => p.id == 'p1'), isTrue);
  });

  testWidgets('la insignia de carrera y sede aparece en mi perfil', (tester) async {
    await abrirApp(tester);
    await entrar(tester);
    await tester.tap(find.byTooltip('Perfil'));
    await tester.pumpAndSettle();

    expect(find.text('Computación · Cuenca'), findsOneWidget);
  });
}
