import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../controllers/publicaciones_controller.dart';
import '../../l10n/generado/app_localizations.dart';
import '../../models/actividad.dart';
import '../../routes/app_routes.dart';
import '../../utils/constants/app_colores.dart';
import '../../utils/constants/app_filtros.dart';
import '../../utils/tiempo.dart';
import '../../widgets/common/avatar_usuario.dart';
import '../../widgets/common/estado_vista.dart';
import '../../widgets/common/imagen_red.dart';

/// Pantalla 14: me gusta, comentarios y avisos de la GPU, agrupados por fecha como Instagram.
class ActividadScreen extends ConsumerWidget {
  const ActividadScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.actividad, style: const TextStyle(fontWeight: FontWeight.w700))),
      body: ref.watch(actividadProvider).when(
            loading: () => const EstadoVista.cargando(),
            error: (e, _) =>
                EstadoVista.error(error: e, alReintentar: () => ref.invalidate(actividadProvider)),
            data: (lista) {
              if (lista.isEmpty) {
                return EstadoVista.vacio(
                    titulo: l.sinActividadTitulo, texto: l.sinActividadTexto);
              }
              final ahora = DateTime.now();
              final grupos = <String, List<Actividad>>{};
              for (final a in lista) {
                final d = ahora.difference(a.fecha);
                final g = d.inHours < 24 ? l.hoy : (d.inDays < 7 ? l.estaSemana : l.anteriores);
                grupos.putIfAbsent(g, () => []).add(a);
              }
              return RefreshIndicator(
                onRefresh: () async => ref.invalidate(actividadProvider),
                child: ListView(
                  children: [
                    for (final MapEntry(key: titulo, value: items) in grupos.entries) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
                        child: Text(titulo,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      ),
                      for (final a in items) _Fila(a),
                    ],
                  ],
                ),
              );
            },
          ),
    );
  }
}

class _Fila extends StatelessWidget {
  const _Fila(this.a);
  final Actividad a;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final texto = switch (a.tipo) {
      TipoActividad.like => l.actLike,
      TipoActividad.comentario => l.actComentario(a.texto ?? ''),
      TipoActividad.procesamientoListo => l.actListo(AppFiltros.nombre(a.texto ?? '')),
      TipoActividad.procesamientoFallido => a.texto ?? l.actFallido,
    };
    final destino = a.tipo == TipoActividad.comentario && a.publicacionId != null
        ? AppRoutes.comentariosDe(a.publicacionId!)
        : a.publicacionId != null
            ? AppRoutes.publicacionDe(a.publicacionId!)
            : a.procesamientoId != null
                ? AppRoutes.procesamientoDe(a.procesamientoId!)
                : null;
    final autor = a.autor;
    return ListTile(
      onTap: destino == null ? null : () => context.push(destino),
      leading: autor != null
          ? AvatarUsuario(autor, radio: 22)
          : CircleAvatar(
              radius: 22,
              backgroundColor: a.tipo == TipoActividad.procesamientoFallido
                  ? AppColores.error
                  : AppColores.oro,
              child: const Icon(Icons.memory, color: Colors.white),
            ),
      title: Text.rich(TextSpan(children: [
        TextSpan(
            text: '${autor?.usuario ?? 'UPSGlam'} ',
            style: const TextStyle(fontWeight: FontWeight.w700)),
        TextSpan(text: texto),
        TextSpan(
            text: '  ${haceCorto(l, a.fecha)}',
            style: const TextStyle(color: AppColores.textoSecundario)),
      ])),
      trailing: a.urlMiniatura == null
          ? null
          : ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: SizedBox.square(dimension: 44, child: ImagenRed(a.urlMiniatura!)),
            ),
    );
  }
}
