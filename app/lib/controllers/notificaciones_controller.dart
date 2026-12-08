import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/generado/app_localizations.dart';
import '../models/actividad.dart';
import '../providers/app_providers.dart';
import '../routes/app_routes.dart';
import '../services/notificaciones.dart';
import '../services/tiempo_real.dart';

final notificadorProvider = Provider<Notificador>((ref) =>
    notificacionesDelSistemaDisponibles ? NotificadorSistema() : const NotificadorNulo());

/// Mientras haya sesión: cuando Realtime avisa de un like, comentario o seguidor, pide la
/// Actividad (que ya filtra lo que es para mí) y muestra en la bandeja del sistema solo lo
/// nuevo desde la última notificación. La primera vez marca "ahora" para no avisar lo viejo.
final avisosSistemaProvider = Provider.autoDispose<void>((ref) {
  final miId = ref.watch(miIdProvider);
  if (miId == null) return;
  final prefs = ref.watch(preferenciasProvider);
  final clave = 'ultimaNotificada:$miId';
  if (!ref.watch(notificacionesActivasProvider)) {
    // Apagadas: al volver a activarlas no se avisa todo lo acumulado.
    prefs.remove(clave);
    return;
  }
  final notificador = ref.watch(notificadorProvider);
  final repo = ref.watch(repositorioProvider);
  final tiempoReal = ref.watch(tiempoRealProvider);
  if (prefs.getString(clave) == null) {
    prefs.setString(clave, DateTime.now().toUtc().toIso8601String());
  }
  final l = lookupAppLocalizations(const Locale('es'));
  var revisando = false;

  Future<void> revisar() async {
    if (revisando) return;
    revisando = true;
    try {
      final desde = DateTime.parse(prefs.getString(clave)!);
      final avisos = await repo.actividad();
      final nuevos = avisos
          .where((a) =>
              a.autor != null &&
              a.autor!.id != miId &&
              a.fecha.isAfter(desde) &&
              (a.tipo == TipoActividad.like ||
                  a.tipo == TipoActividad.comentario ||
                  a.tipo == TipoActividad.seguidor))
          .toList()
        ..sort((a, b) => a.fecha.compareTo(b.fecha));
      for (final a in nuevos) {
        final autor = a.autor!;
        final (cuerpo, ruta) = switch (a.tipo) {
          TipoActividad.seguidor => (l.notifSeguidor, AppRoutes.perfilDe(autor.id)),
          TipoActividad.comentario => (
              l.actComentario(a.texto ?? ''),
              a.publicacionId == null ? AppRoutes.actividad : AppRoutes.comentariosDe(a.publicacionId!)
            ),
          _ => (
              l.actLike,
              a.publicacionId == null ? AppRoutes.actividad : AppRoutes.publicacionDe(a.publicacionId!)
            ),
        };
        await notificador.mostrar(
          id: a.id.hashCode & 0x7fffffff,
          titulo: autor.usuario,
          cuerpo: cuerpo,
          ruta: ruta,
        );
      }
      if (nuevos.isNotEmpty) {
        await prefs.setString(clave, nuevos.last.fecha.toUtc().toIso8601String());
      }
    } catch (_) {
      // Sin red o backend caído: se intenta con el próximo aviso de Realtime.
    } finally {
      revisando = false;
    }
  }

  revisar(); // al entrar o volver a la app: lo pendiente desde la última notificada
  alCambiar(ref, [tiempoReal.likes(), tiempoReal.todosLosComentarios(), tiempoReal.seguidores()], revisar);
});
