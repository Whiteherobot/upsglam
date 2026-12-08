import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../controllers/publicaciones_controller.dart';
import '../../l10n/generado/app_localizations.dart';
import '../../models/actividad.dart';
import '../../providers/app_providers.dart';
import '../../routes/app_routes.dart';
import '../../utils/constants/app_colores.dart';
import '../../utils/constants/app_filtros.dart';
import '../../utils/tiempo.dart';
import '../../widgets/common/avatar_usuario.dart';
import '../../widgets/common/estado_vista.dart';
import '../../widgets/common/imagen_red.dart';
import '../../widgets/perfil/boton_seguir.dart';
import '../../utils/pantalla.dart';

/// Pantalla 14: me gusta, comentarios y avisos de la GPU, agrupados por fecha como Instagram.
class ActividadScreen extends ConsumerStatefulWidget {
  const ActividadScreen({super.key});

  @override
  ConsumerState<ActividadScreen> createState() => _ActividadScreenState();
}

class _ActividadScreenState extends ConsumerState<ActividadScreen> {
  DateTime? _ultimaVistaAnterior;

  @override
  void initState() {
    super.initState();
    final preferencias = ref.read(preferenciasProvider);
    final guardada = preferencias.getString('ultimaActividadVista');
    _ultimaVistaAnterior = guardada == null ? null : DateTime.parse(guardada);
    unawaited(_guardarVista());
  }

  Future<void> _guardarVista() async {
    await ref.read(preferenciasProvider).setString(
      'ultimaActividadVista',
      DateTime.now().toIso8601String(),
    );
    if (mounted) ref.invalidate(avisosNuevosProvider);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.actividad, style: const TextStyle(fontWeight: FontWeight.w700))),
      body: Centrado(child: ref.watch(actividadProvider).when(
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
                      for (final a in items)
                        _Fila(
                          a,
                          esNueva: _ultimaVistaAnterior == null ||
                              a.fecha.isAfter(_ultimaVistaAnterior!),
                        ),
                    ],
                  ],
                ),
              );
            },
          )),
    );
  }
}

class _Fila extends StatelessWidget {
  const _Fila(this.a, {required this.esNueva});
  final Actividad a;
  final bool esNueva;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final texto = switch (a.tipo) {
      TipoActividad.like => l.actLike,
      TipoActividad.comentario => l.actComentario(a.texto ?? ''),
      TipoActividad.seguidor => l.actSeguidor(haceCorto(l, a.fecha)),
      TipoActividad.procesamientoListo => l.actListo(AppFiltros.nombre(a.texto ?? '')),
      TipoActividad.procesamientoFallido => a.texto ?? l.actFallido,
    };
    final autor = a.autor;
    final destino = a.tipo == TipoActividad.seguidor && autor != null
        ? AppRoutes.perfilDe(autor.id)
        : a.tipo == TipoActividad.comentario && a.publicacionId != null
            ? AppRoutes.comentariosDe(a.publicacionId!)
            : a.publicacionId != null
                ? AppRoutes.publicacionDe(a.publicacionId!)
                : a.procesamientoId != null
                    ? AppRoutes.procesamientoDe(a.procesamientoId!)
                    : null;
    return ListTile(
      onTap: destino == null ? null : () => context.push(destino),
      tileColor: esNueva ? AppColores.azul.withValues(alpha: 0.06) : null,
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
        if (a.tipo != TipoActividad.seguidor)
          TextSpan(
              text: '  ${haceCorto(l, a.fecha)}',
              style: TextStyle(color: context.textoSecundario)),
      ])),
      trailing: a.tipo == TipoActividad.seguidor && autor != null
          ? BotonSeguir(perfil: autor)
          : a.urlMiniatura == null
              ? null
              : ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: SizedBox.square(
                    dimension: 44,
                    child: ImagenRed(a.urlMiniatura!),
                  ),
                ),
    );
  }
}
