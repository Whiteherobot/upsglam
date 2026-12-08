import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../controllers/historias_controller.dart';
import '../../controllers/publicaciones_controller.dart';
import '../../l10n/generado/app_localizations.dart';
import '../../models/destacada.dart';
import '../../models/historia.dart';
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
            title: Text(esAncha(context) ? '' : p.usuario, style: const TextStyle(fontWeight: FontWeight.w700)),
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
                  ref.invalidate(destacadasProvider(id));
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

/// Cabecera como la de Instagram: foto (con aro si hay historia activa) y al lado nombre y
/// cifras; debajo carrera, bio, botones y la fila de historias.
class _Cabecera extends ConsumerWidget {
  const _Cabecera({required this.perfil, required this.esMio});
  final Perfil perfil;
  final bool esMio;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final perfil = this.perfil;
    final ancha = esAncha(context);
    final grupos = ref.watch(historiasProvider).valueOrNull ?? const <GrupoHistorias>[];
    final suyas = grupos.where((g) => g.autor.id == perfil.id && g.historias.isNotEmpty);
    final grupo = suyas.isEmpty ? null : suyas.first;
    void verHistoria() => context.push(AppRoutes.historiasDe(0), extra: [grupo!]);

    final estiloNumero = TextStyle(fontSize: ancha ? 18 : 17, fontWeight: FontWeight.w700);
    Widget dato(int n, String etiqueta, VoidCallback? onTap) {
      final hijo = ancha
          ? Text.rich(TextSpan(children: [
              TextSpan(text: '$n ', style: estiloNumero),
              TextSpan(text: etiqueta.toLowerCase(), style: const TextStyle(fontSize: 15)),
            ]))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$n', style: estiloNumero),
                Text(etiqueta.toLowerCase(),
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
              ],
            );
      final tocable = InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: hijo),
      );
      return ancha ? tocable : Expanded(child: tocable);
    }

    final listaCifras = [
        dato(perfil.publicaciones, l.publicacionesCuenta(perfil.publicaciones), null),
        dato(perfil.seguidores, l.seguidores, () => context.push(AppRoutes.seguidoresDe(perfil.id))),
        dato(perfil.seguidos, l.seguidos, () => context.push(AppRoutes.seguidosDe(perfil.id))),
    ];
    final cifras = ancha
        ? Wrap(spacing: 36, runSpacing: 4, children: listaCifras)
        : Row(children: listaCifras);

    final avatar = GestureDetector(
      key: const Key('perfil-avatar'),
      onTap: grupo != null ? verHistoria : (esMio ? () => context.push(AppRoutes.camara) : null),
      // Mantener presionada: la foto en grande, como Instagram.
      onLongPress: () => _verFotoGrande(context, perfil),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AvatarUsuario(perfil, radio: ancha ? 68 : 42, anillo: grupo != null),
          if (esMio && grupo == null)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                decoration: BoxDecoration(
                  color: AppColores.azul,
                  shape: BoxShape.circle,
                  border: Border.all(color: context.fondo, width: 3),
                ),
                padding: const EdgeInsets.all(2),
                child: const Icon(Icons.add, size: 18, color: Colors.white),
              ),
            ),
        ],
      ),
    );

    final datosPersona = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 3,
      children: [
        Text(perfil.nombre, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
        InsigniaUps(perfil: perfil),
        if (perfil.bio.isNotEmpty) Text(perfil.bio, style: const TextStyle(height: 1.35)),
      ],
    );

    ButtonStyle estiloGris() => FilledButton.styleFrom(
          backgroundColor: context.fondoSuave,
          foregroundColor: Theme.of(context).colorScheme.onSurface,
          minimumSize: const Size.fromHeight(36),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        );
    final compartir = FilledButton(
      style: estiloGris(),
      onPressed: () async {
        await Clipboard.setData(ClipboardData(text: l.textoCompartirPerfil(perfil.usuario)));
        if (context.mounted) avisar(context, l.perfilCopiado);
      },
      child: Text(l.compartirPerfil, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
    final botones = Row(
      spacing: 8,
      children: [
        if (esMio)
          Expanded(
            child: FilledButton(
              style: estiloGris(),
              onPressed: () => context.push(AppRoutes.editarPerfil),
              child: Text(l.editarPerfil, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          )
        else if (perfil.bloqueado)
          Expanded(
            child: FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(36)),
              onPressed: () => ref.read(accionesProvider).desbloquear(perfil.id),
              child: Text(l.desbloquear),
            ),
          )
        else
          Expanded(child: BotonSeguir(perfil: perfil, anchoCompleto: true)),
        Expanded(child: compartir),
        if (esMio)
          SizedBox(
            width: 40,
            child: IconButton.filled(
              tooltip: l.descubrirPersonas,
              style: IconButton.styleFrom(
                backgroundColor: context.fondoSuave,
                foregroundColor: Theme.of(context).colorScheme.onSurface,
                minimumSize: const Size(40, 36),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () => context.go(AppRoutes.buscar),
              icon: const Icon(Icons.person_add_alt_1_outlined, size: 20),
            ),
          ),
      ],
    );

    // Destacadas, como Instagram: quedan fijas aunque la historia venza. "Nueva" solo en el mío.
    final destacadas = ref.watch(destacadasProvider(perfil.id)).valueOrNull ?? const <Destacada>[];
    Widget burbuja({required Widget dentro, required String texto, required VoidCallback onTap,
            VoidCallback? alMantener, Key? key}) =>
        InkWell(
          key: key,
          onTap: onTap,
          onLongPress: alMantener,
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: 76,
            child: Column(
              spacing: 6,
              children: [
                dentro,
                Text(texto, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
              ],
            ),
          ),
        );
    Widget circulo(Widget hijo) => Container(
          width: 66,
          height: 66,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: context.borde, width: 1.5),
          ),
          child: ClipOval(child: hijo),
        );
    final historias = [
      if (esMio)
        burbuja(
          key: const Key('perfil-nueva-destacada'),
          texto: l.nuevaHistoriaCorta,
          onTap: () => context.push(AppRoutes.nuevaDestacada),
          dentro: circulo(Icon(Icons.add, size: 30, color: Theme.of(context).colorScheme.onSurface)),
        ),
      for (final d in destacadas)
        burbuja(
          key: ValueKey('destacada-${d.id}'),
          texto: d.titulo,
          onTap: () => context.push(AppRoutes.historiasDe(0), extra: (
            d.titulo,
            [GrupoHistorias(autor: perfil, todasVistas: true, historias: d.historias)],
          )),
          alMantener: esMio
              ? () => mostrarOpciones(context, [
                    OpcionHoja(l.eliminarDestacada, () async {
                      final ok = await confirmar(context,
                          titulo: l.eliminarDestacada,
                          texto: l.eliminarDestacadaTexto,
                          aceptar: l.eliminarDestacada);
                      if (ok) {
                        await ref.read(repositorioProvider).borrarDestacada(d.id);
                        ref.invalidate(destacadasProvider(perfil.id));
                      }
                    }, peligro: true),
                  ])
              : null,
          dentro: circulo(d.portada == null ? const SizedBox() : ImagenRed(d.portada!)),
        ),
    ];

    return Padding(
      padding: EdgeInsets.fromLTRB(16, ancha ? 20 : 8, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          if (ancha)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(padding: const EdgeInsets.symmetric(horizontal: 24), child: avatar),
                const SizedBox(width: 24),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 14,
                    children: [
                      Text(perfil.usuario,
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
                      cifras,
                      datosPersona,
                    ],
                  ),
                ),
              ],
            )
          else ...[
            Row(
              children: [
                avatar,
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 6,
                    children: [
                      Text(perfil.nombre,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      cifras,
                    ],
                  ),
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 3,
              children: [
                InsigniaUps(perfil: perfil),
                if (perfil.bio.isNotEmpty) Text(perfil.bio, style: const TextStyle(height: 1.35)),
              ],
            ),
          ],
          botones,
          if (historias.isNotEmpty)
            SizedBox(
              height: 96,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [for (final h in historias) Padding(padding: const EdgeInsets.only(right: 8), child: h)],
              ),
            ),
        ],
      ),
    );
  }
}

/// Foto de perfil en grande sobre fondo oscuro con desenfoque; se cierra tocando fuera.
void _verFotoGrande(BuildContext context, Perfil perfil) {
  HapticFeedback.mediumImpact();
  showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: perfil.usuario,
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (contexto, _, _) {
      final medida = MediaQuery.sizeOf(contexto);
      final lado = (medida.shortestSide * 0.72).clamp(180.0, 420.0);
      return GestureDetector(
        key: const Key('foto-grande'),
        behavior: HitTestBehavior.opaque,
        onTap: () => Navigator.pop(contexto),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Center(child: AvatarUsuario(perfil, radio: lado / 2)),
        ),
      );
    },
    transitionBuilder: (_, animacion, _, hijo) => FadeTransition(
      opacity: animacion,
      child: ScaleTransition(
        scale: Tween(begin: 0.6, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOutBack))
            .animate(animacion),
        child: hijo,
      ),
    ),
  );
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

/// Estado vacío dentro de la pestaña: si la cabecera ocupa casi todo (teléfono horizontal),
/// se desplaza en vez de desbordarse.
class _Desplazable extends StatelessWidget {
  const _Desplazable(this.hijo);
  final Widget hijo;
  @override
  Widget build(BuildContext context) =>
      ListView(padding: const EdgeInsets.only(top: 32), children: [hijo]);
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
              ? _Desplazable(EstadoVista.vacio(
                  titulo: l.sinPublicacionesTitulo, texto: esMio ? l.sinPublicacionesMias : null))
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
              ? _Desplazable(EstadoVista.vacio(titulo: l.sinEdicionesTitulo, texto: l.sinEdicionesTexto))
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
