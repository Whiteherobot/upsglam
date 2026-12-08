import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../controllers/publicaciones_controller.dart';
import '../../l10n/generado/app_localizations.dart';
import '../../models/perfil.dart';
import '../../models/procesamiento.dart';
import '../../providers/app_providers.dart';
import '../../routes/app_routes.dart';
import '../../utils/constants/app_colores.dart';
import '../../utils/pantalla.dart';
import '../../widgets/common/avatar_usuario.dart';
import '../../widgets/common/estado_vista.dart';
import '../../widgets/common/hoja_opciones.dart';
import '../../widgets/common/imagen_red.dart';
import '../../widgets/common/insignia_ups.dart';
import '../../widgets/perfil/boton_seguir.dart';

/// Pantallas 7 y 9: mi perfil (con historial de ediciones) o el de otra persona.
class PerfilScreen extends ConsumerWidget {
  const PerfilScreen({super.key, this.usuarioId});

  /// null = mi perfil.
  final String? usuarioId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final miId = ref.watch(miIdProvider);
    final id = usuarioId ?? miId;
    if (id == null) {
      return const Scaffold(
        body: Centrado(maxAncho: 935, child: EstadoVista.cargando()),
      );
    }
    final esMio = id == miId;
    final perfil = ref.watch(perfilProvider(id));

    return perfil.when(
      loading: () => const Scaffold(
        body: Centrado(maxAncho: 935, child: EstadoVista.cargando()),
      ),
      // Sin conexión, Configuración debe seguir accesible: ahí se cambia la URL del servidor.
      error: (e, _) => Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: !esMio,
          actions: [
            if (esMio)
              IconButton(
                tooltip: l.configuracion,
                icon: const Icon(Icons.menu),
                onPressed: () => context.push(AppRoutes.configuracion),
              ),
          ],
        ),
        body: Centrado(
          maxAncho: 935,
          child: EstadoVista.error(
            error: e,
            alReintentar: () => ref.invalidate(perfilProvider(id)),
          ),
        ),
      ),
      data: (p) => DefaultTabController(
        length: esMio ? 2 : 1,
        child: Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: !esMio,
            title: Text(p.usuario, style: const TextStyle(fontWeight: FontWeight.w700)),
            actions: [
              if (esMio)
                IconButton(
                  tooltip: l.configuracion,
                  icon: const Icon(Icons.menu),
                  onPressed: () => context.push(AppRoutes.configuracion),
                )
              else
                IconButton(
                  tooltip: l.opciones,
                  icon: const Icon(Icons.more_horiz),
                  onPressed: () => _opciones(context, ref, p),
                ),
            ],
          ),
          body: Centrado(
            maxAncho: 935,
            child: SizedBox(
              width: double.infinity,
              child: RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(perfilProvider(id));
                  ref.invalidate(publicacionesDeProvider(id));
                  ref.invalidate(historialProvider);
                },
                child: NestedScrollView(
                  headerSliverBuilder: (_, _) => [
                    SliverToBoxAdapter(child: _Cabecera(perfil: p, esMio: esMio)),
                    SliverPersistentHeader(
                      pinned: true,
                      delegate: _BarraPestanas(
                        TabBar(
                          indicatorColor: Theme.of(context).colorScheme.onSurface,
                          labelColor: Theme.of(context).colorScheme.onSurface,
                          unselectedLabelColor: context.textoSecundario,
                          indicatorSize: TabBarIndicatorSize.tab,
                          tabs: [
                            Tab(icon: Icon(Icons.grid_on, semanticLabel: l.publicacionesCuenta(2))),
                            if (esMio)
                              Tab(icon: Icon(Icons.history, semanticLabel: l.edicionesCuenta(2))),
                          ],
                        ),
                      ),
                    ),
                  ],
                  body: p.bloqueado
                      ? EstadoVista.vacio(
                          titulo: l.perfilBloqueadoAviso, texto: l.bloqueadoTexto)
                      : TabBarView(
                          children: [
                            _GrillaPublicaciones(usuarioId: id, esMio: esMio),
                            if (esMio) const _GrillaHistorial(),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _opciones(BuildContext context, WidgetRef ref, Perfil p) {
    final l = AppLocalizations.of(context);
    final acciones = ref.read(accionesProvider);
    mostrarOpciones(context, [
      OpcionHoja(l.reportarPerfil, () async {
        await acciones.reportarUsuario(p.id);
        if (context.mounted) {
          await confirmar(context,
              titulo: l.reporteEnviadoTitulo,
              texto: l.reportePerfilTexto,
              aceptar: l.entendido,
              peligro: false);
        }
      }, peligro: true),
      if (p.bloqueado)
        OpcionHoja(l.desbloquear, () => acciones.desbloquear(p.id))
      else
        OpcionHoja(l.bloquearUsuario(p.usuario), () async {
          await acciones.bloquear(p.id);
          if (context.mounted) {
            await confirmar(context,
                titulo: l.bloqueadoTitulo,
                texto: l.bloqueadoTexto,
                aceptar: l.entendido,
                peligro: false);
          }
        }, peligro: true),
    ]);
  }
}

class _Cabecera extends ConsumerWidget {
  const _Cabecera({required this.perfil, required this.esMio});
  final Perfil perfil;
  final bool esMio;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final perfil = this.perfil;
    final esMio = this.esMio;
    Widget dato(int n, String etiqueta, VoidCallback? onTap) => Expanded(
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Column(
                children: [
                  Text('$n', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                  Text(etiqueta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13)),
                ],
              ),
            ),
          ),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          Row(
            children: [
              AvatarUsuario(perfil, radio: 40, anillo: true),
              const SizedBox(width: 12),
              Expanded(
                child: Row(
                  children: [
                    dato(perfil.publicaciones, l.publicacionesCuenta(perfil.publicaciones), null),
                    dato(perfil.seguidores, l.seguidores,
                        () => context.push(AppRoutes.seguidoresDe(perfil.id))),
                    dato(perfil.seguidos, l.seguidos,
                        () => context.push(AppRoutes.seguidosDe(perfil.id))),
                  ],
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Text(perfil.nombre, style: const TextStyle(fontWeight: FontWeight.w700)),
              InsigniaUps(perfil: perfil),
              if (perfil.bio.isNotEmpty) Text(perfil.bio),
            ],
          ),
          if (esMio)
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: context.fondoSuave,
                  foregroundColor: Theme.of(context).colorScheme.onSurface,
                  minimumSize: const Size.fromHeight(36),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: () => context.push(AppRoutes.editarPerfil),
                child: Text(l.editarPerfil),
              ),
            )
          else if (perfil.bloqueado)
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(36)),
                onPressed: () => ref.read(accionesProvider).desbloquear(perfil.id),
                child: Text(l.desbloquear),
              ),
            )
          else
            SizedBox(
              width: double.infinity,
              child: BotonSeguir(perfil: perfil, anchoCompleto: true),
            ),
        ],
      ),
    );
  }
}

class _BarraPestanas extends SliverPersistentHeaderDelegate {
  _BarraPestanas(this.barra);
  final TabBar barra;

  @override
  double get minExtent => barra.preferredSize.height;
  @override
  double get maxExtent => barra.preferredSize.height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) =>
      ColoredBox(color: context.fondo, child: barra);

  @override
  bool shouldRebuild(_BarraPestanas old) => old.barra != barra;
}

class _Grilla extends StatelessWidget {
  const _Grilla({required this.cantidad, required this.celda});
  final int cantidad;
  final Widget Function(int) celda;

  @override
  Widget build(BuildContext context) => GridView.builder(
        padding: EdgeInsets.zero,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3, mainAxisSpacing: 2, crossAxisSpacing: 2),
        itemCount: cantidad,
        itemBuilder: (_, i) => celda(i),
      );
}

class _GrillaPublicaciones extends ConsumerWidget {
  const _GrillaPublicaciones({required this.usuarioId, required this.esMio});
  final String usuarioId;
  final bool esMio;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return ref.watch(publicacionesDeProvider(usuarioId)).when(
          loading: () => const EstadoVista.cargando(),
          error: (e, _) => EstadoVista.error(
              error: e, alReintentar: () => ref.invalidate(publicacionesDeProvider(usuarioId))),
          data: (pubs) => pubs.isEmpty
              ? EstadoVista.vacio(
                  titulo: l.sinPublicacionesTitulo, texto: esMio ? l.sinPublicacionesMias : null)
              : _Grilla(
                  cantidad: pubs.length,
                  celda: (i) => GestureDetector(
                    onTap: () => context.push(AppRoutes.publicacionDe(pubs[i].id)),
                    child: Semantics(
                        button: true,
                        label: l.verPublicacion,
                        child: ImagenRed(pubs[i].urlImagen)),
                  ),
                ),
        );
  }
}

/// Historial: todo lo que pasó por la GPU, publicado o no (borrar una publicación no lo toca).
class _GrillaHistorial extends ConsumerWidget {
  const _GrillaHistorial();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return ref.watch(historialProvider).when(
          loading: () => const EstadoVista.cargando(),
          error: (e, _) =>
              EstadoVista.error(error: e, alReintentar: () => ref.invalidate(historialProvider)),
          data: (procs) => procs.isEmpty
              ? EstadoVista.vacio(titulo: l.sinEdicionesTitulo, texto: l.sinEdicionesTexto)
              : _Grilla(
                  cantidad: procs.length,
                  celda: (i) {
                    final p = procs[i];
                    final (texto, color) = switch (p.estado) {
                      EstadoProcesamiento.fallida => (l.estadoFallida, AppColores.error),
                      EstadoProcesamiento.enCola ||
                      EstadoProcesamiento.procesando =>
                        (l.estadoEnCurso, AppColores.aviso),
                      _ when p.publicado =>
                        (
                          l.estadoPublicada,
                          Theme.of(context).brightness == Brightness.dark
                              ? Theme.of(context).colorScheme.onSurface
                              : AppColores.azul
                        ),
                      _ => (l.estadoSinPublicar, context.textoSecundario),
                    };
                    return GestureDetector(
                      onTap: () => context.push(AppRoutes.procesamientoDe(p.id)),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          ImagenRed(p.urlResultado ?? ''),
                          Positioned(
                            left: 4,
                            bottom: 4,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                  color: Colors.white, borderRadius: BorderRadius.circular(6)),
                              child: Text(texto,
                                  style: TextStyle(
                                      fontSize: 10, fontWeight: FontWeight.w700, color: color)),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        );
  }
}
