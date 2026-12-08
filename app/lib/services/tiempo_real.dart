import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import 'repositorio_falso.dart';

/// Avisos en vivo de likes y comentarios. Solo dicen "cambió algo": la pantalla vuelve a pedir
/// los datos a WebFlux (las escrituras y las lecturas pasan por el backend, como dice el REPARTO).
abstract class TiempoReal {
  Stream<void> comentarios(String publicacionId);
  Stream<void> todosLosComentarios();
  Stream<void> likes();
  Stream<void> publicaciones();
  Stream<void> historias();
  Stream<void> historiasVistas();
  Stream<void> seguidores();
  Stream<void> perfiles();
  Stream<void> destacadas();
}

void alCambiar(
  Ref ref,
  List<Stream<void>> fuentes,
  void Function() accion, {
  Duration espera = const Duration(milliseconds: 250),
}) {
  Timer? timer;
  final suscripciones = fuentes.map((fuente) {
    return fuente.listen((_) {
      timer?.cancel();
      timer = Timer(espera, () {
        timer = null;
        accion();
      });
    });
  }).toList();
  ref.onDispose(() {
    timer?.cancel();
    for (final suscripcion in suscripciones) {
      unawaited(suscripcion.cancel());
    }
  });
}

/// JORDY: necesita Realtime activado en las tablas `comentarios` y `likes`
/// (Database → Replication) y que `comentarios` tenga la columna `publicacion_id`.
class TiempoRealSupabase implements TiempoReal {
  TiempoRealSupabase(this._cliente);
  final sb.SupabaseClient _cliente;
  static int _contadorCanales = 0;

  Stream<void> _escuchar(String canal, String tabla, {sb.PostgresChangeFilter? filtro}) {
    late sb.RealtimeChannel ch;
    final ctrl = StreamController<void>.broadcast();
    ctrl.onListen = () {
      ch = _cliente
          .channel('$canal-${++_contadorCanales}')
          .onPostgresChanges(
            event: sb.PostgresChangeEvent.all,
            schema: 'public',
            table: tabla,
            filter: filtro,
            callback: (_) => ctrl.add(null),
          )
          .subscribe();
    };
    ctrl.onCancel = () => _cliente.removeChannel(ch);
    return ctrl.stream;
  }

  @override
  Stream<void> comentarios(String publicacionId) => _escuchar(
        'comentarios-$publicacionId',
        'comentarios',
        filtro: sb.PostgresChangeFilter(
            type: sb.PostgresChangeFilterType.eq, column: 'publicacion_id', value: publicacionId),
      );

  @override
  Stream<void> likes() => _escuchar('likes', 'likes');

  @override
  Stream<void> todosLosComentarios() => _escuchar('comentarios', 'comentarios');

  @override
  Stream<void> publicaciones() => _escuchar('publicaciones', 'publicaciones');

  @override
  Stream<void> historias() => _escuchar('historias', 'historias');

  @override
  Stream<void> historiasVistas() => _escuchar('historias-vistas', 'historias_vistas');

  @override
  Stream<void> seguidores() => _escuchar('seguidores', 'seguidores');

  @override
  Stream<void> perfiles() => _escuchar('perfiles', 'perfiles');

  @override
  Stream<void> destacadas() => _escuchar('destacadas', 'destacadas');
}

class TiempoRealFalso implements TiempoReal {
  TiempoRealFalso(this._repo);
  final RepositorioFalso _repo;

  @override
  Stream<void> comentarios(String publicacionId) =>
      _repo.cambios.stream.where((e) => e == 'comentarios:$publicacionId');

  @override
  Stream<void> likes() => _repo.cambios.stream.where((e) => e == 'likes');

  @override
  Stream<void> todosLosComentarios() =>
      _repo.cambios.stream.where((e) => e.startsWith('comentarios:'));

  @override
  Stream<void> publicaciones() =>
      _repo.cambios.stream.where((e) => e == 'publicaciones');

  @override
  Stream<void> historias() => _repo.cambios.stream.where((e) => e == 'historias');

  @override
  Stream<void> historiasVistas() =>
      _repo.cambios.stream.where((e) => e == 'historias_vistas');

  @override
  Stream<void> seguidores() => _repo.cambios.stream.where((e) => e == 'seguidores');

  @override
  Stream<void> perfiles() => _repo.cambios.stream.where((e) => e == 'perfiles');

  @override
  Stream<void> destacadas() => _repo.cambios.stream.where((e) => e == 'destacadas');
}
