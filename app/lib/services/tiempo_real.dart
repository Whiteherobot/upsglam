import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import 'repositorio_falso.dart';

/// Avisos en vivo de likes y comentarios. Solo dicen "cambió algo": la pantalla vuelve a pedir
/// los datos a WebFlux (las escrituras y las lecturas pasan por el backend, como dice el REPARTO).
abstract class TiempoReal {
  Stream<void> comentarios(String publicacionId);
  Stream<void> likes();
}

/// JORDY: necesita Realtime activado en las tablas `comentarios` y `likes`
/// (Database → Replication) y que `comentarios` tenga la columna `publicacion_id`.
class TiempoRealSupabase implements TiempoReal {
  TiempoRealSupabase(this._cliente);
  final sb.SupabaseClient _cliente;

  Stream<void> _escuchar(String canal, String tabla, {sb.PostgresChangeFilter? filtro}) {
    late sb.RealtimeChannel ch;
    final ctrl = StreamController<void>.broadcast();
    ctrl.onListen = () {
      ch = _cliente
          .channel(canal)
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
}

class TiempoRealFalso implements TiempoReal {
  TiempoRealFalso(this._repo);
  final RepositorioFalso _repo;

  @override
  Stream<void> comentarios(String publicacionId) =>
      _repo.cambios.stream.where((e) => e == 'comentarios:$publicacionId');

  @override
  Stream<void> likes() => _repo.cambios.stream.where((e) => e == 'likes');
}
