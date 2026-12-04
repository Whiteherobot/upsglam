import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:upsglam/models/error_api.dart';
import 'package:upsglam/routes/router.dart';

import 'ayudas.dart';

void main() {
  testWidgets('sin servidor se puede entrar y llegar a la app', (tester) async {
    telefonoAlto(tester);
    final (repo, _) = await abrirApp(tester);
    repo.fallarCon = TipoError.sinRed;

    await entrar(tester);

    expect(tester.takeException(), isNull);
    expect(find.byTooltip('Perfil'), findsOneWidget);
  });

  testWidgets('la historia no avanza con el sello GPU abierto y en fotos ajenas no ofrece detalle', (
    tester,
  ) async {
    telefonoAlto(tester);
    final (_, contenedor) = await abrirApp(tester, vaciarFeed: false);
    await entrar(tester);
    await tester.tap(find.byKey(const ValueKey('historia-autor-u1')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.byKey(const Key('sello-gpu')).last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(seconds: 6));

    expect(find.byKey(const ValueKey('visor-h2'), skipOffstage: false), findsOneWidget);
    expect(find.byType(OutlinedButton), findsNothing);
    contenedor.read(routerProvider).pop();
    await tester.pump(const Duration(milliseconds: 500));
    contenedor.read(routerProvider).pop();
    await tester.pump(const Duration(milliseconds: 500));
  });
}
