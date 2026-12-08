import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:upsglam/controllers/feed_controller.dart';
import 'package:upsglam/controllers/historias_controller.dart';
import 'package:upsglam/models/publicacion.dart';
import 'package:upsglam/providers/app_providers.dart';
import 'package:upsglam/services/repositorio_falso.dart';
import 'package:upsglam/services/tiempo_real.dart';

void main() {
  test('alCambiar agrupa eventos consecutivos en una acción', () async {
    final eventos = StreamController<void>.broadcast();
    var acciones = 0;
    final provider = Provider<void>((ref) {
      alCambiar(ref, [eventos.stream], () => acciones++);
    });
    final container = ProviderContainer();
    final subscription = container.listen(provider, (_, _) {});
    try {
      eventos
        ..add(null)
        ..add(null)
        ..add(null)
        ..add(null)
        ..add(null);

      await Future<void>.delayed(const Duration(milliseconds: 500));

      expect(acciones, 1);
    } finally {
      subscription.close();
      container.dispose();
      await eventos.close();
    }
  });

  test('crear historia actualiza historiasProvider desde RepositorioFalso', () async {
    final repo = RepositorioFalso(latencia: Duration.zero);
    final container = ProviderContainer(overrides: [
      repositorioProvider.overrideWithValue(repo),
    ]);
    final subscription = container.listen(historiasProvider, (_, _) {});

    try {
      final antes = await container.read(historiasProvider.future);
      final procesamiento = await repo.procesar(
        bytes: const [1, 2, 3],
        nombreArchivo: 'historia.png',
        filtro: 'ups',
        nivel: 'normal',
      );
      await repo.crearHistoria(procesamiento.id);
      await Future<void>.delayed(const Duration(milliseconds: 500));

      final despues = await container.read(historiasProvider.future);
      expect(despues.first.historias.length, antes.first.historias.length + 1);
    } finally {
      subscription.close();
      container.dispose();
      await repo.cambios.close();
    }
  });

  test('recargar conserva las publicaciones cargadas en la página siguiente', () async {
    final repo = _RepositorioPaginado(latencia: Duration.zero);
    for (var i = 0; i < 22; i++) {
      final procesamiento = await repo.procesar(
        bytes: const [1, 2, 3],
        nombreArchivo: 'publicacion-$i.png',
        filtro: 'ups',
        nivel: 'normal',
      );
      await repo.publicar(procesamientoId: procesamiento.id, descripcion: '$i');
    }
    final container = ProviderContainer(overrides: [
      repositorioProvider.overrideWithValue(repo),
    ]);
    final subscription = container.listen(feedControllerProvider, (_, _) {});

    try {
      await container.read(feedControllerProvider.future);
      final controller = container.read(feedControllerProvider.notifier);
      await controller.cargarMas();
      final antes = container.read(feedControllerProvider).requireValue;
      expect(antes.length, greaterThan(20));

      await controller.recargar();

      final despues = container.read(feedControllerProvider).requireValue;
      expect(despues.length, antes.length);
      expect(despues.map((p) => p.id).toSet(), containsAll(antes.map((p) => p.id)));
    } finally {
      subscription.close();
      container.dispose();
      await repo.cambios.close();
    }
  });
}

class _RepositorioPaginado extends RepositorioFalso {
  _RepositorioPaginado({required super.latencia});

  @override
  Future<List<Publicacion>> feed({
    DateTime? antes,
    String alcance = 'todos',
  }) async {
    final pagina = await super.feed(antes: antes, alcance: alcance);
    return pagina.take(20).toList();
  }
}
