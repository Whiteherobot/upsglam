import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas.dart';

void main() {
  testWidgets(
    'buscar muestra resultados falsos y permite seguir desde la lista',
    (tester) async {
      telefonoAlto(tester);
      final (repo, _) = await abrirApp(tester);
      await entrar(tester);

      await tester.tap(find.byTooltip('Buscar'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'mich');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      expect(find.text('michi'), findsOneWidget);
      expect(find.text('Michael Lata · Computación'), findsOneWidget);
      expect(find.text('Seguir'), findsOneWidget);

      await tester.tap(find.text('Seguir'));
      await tester.pumpAndSettle();

      expect(find.text('Siguiendo'), findsOneWidget);
      expect((await repo.perfil('u1')).loSigo, isTrue);
    },
  );
}
