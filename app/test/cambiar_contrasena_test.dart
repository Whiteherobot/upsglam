import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas.dart';

void main() {
  testWidgets('cambiar contraseña dentro de la app valida y confirma', (tester) async {
    telefonoAlto(tester);
    await abrirApp(tester);
    await entrar(tester);
    await irAConfiguracion(tester);

    await tester.tap(find.text('Cambiar contraseña'));
    await tester.pumpAndSettle();
    expect(find.text('Nueva contraseña'), findsOneWidget);

    final campos = find.byType(TextFormField);
    await tester.enterText(campos.at(0), 'corta');
    await tester.enterText(campos.at(1), 'otra');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Mínimo 8 caracteres'), findsOneWidget);
    expect(find.text('Las contraseñas no coinciden'), findsOneWidget);

    await tester.enterText(campos.at(0), 'nuevaClave2026');
    await tester.enterText(campos.at(1), 'nuevaClave2026');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Nueva contraseña'), findsNothing);
    expect(find.text('Listo, tu contraseña cambió.'), findsOneWidget);
  });
}
