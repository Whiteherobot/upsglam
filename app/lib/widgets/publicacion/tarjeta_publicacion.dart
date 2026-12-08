import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../controllers/publicaciones_controller.dart';
import '../../l10n/generado/app_localizations.dart';
import '../../models/publicacion.dart';
import '../../providers/app_providers.dart';
import '../../routes/app_routes.dart';
import '../../utils/constants/app_colores.dart';
import '../../utils/constants/app_filtros.dart';
import '../../utils/tiempo.dart';
import '../common/avatar_usuario.dart';
import '../common/hoja_opciones.dart';
import '../common/imagen_red.dart';
import '../common/insignia_ups.dart';
import '../common/sello_gpu.dart';
import 'editar_descripcion.dart';

/// Publicación como en Instagram: cabecera, foto cuadrada (doble toque = me gusta con corazón),
/// acciones, me gusta, descripción, comentarios y hace cuánto.
class TarjetaPublicacion extends ConsumerStatefulWidget {
  const TarjetaPublicacion({
    super.key,
    required this.publicacion,
    required this.alAlternarLike,
    this.alEliminar,
  });

  final Publicacion publicacion;
  final Future<void> Function(Publicacion) alAlternarLike;

  /// En la pantalla de detalle, para volver atrás después de borrar.
  final VoidCallback? alEliminar;

  @override
  ConsumerState<TarjetaPublicacion> createState() => _TarjetaPublicacionState();
}

class _TarjetaPublicacionState extends ConsumerState<TarjetaPublicacion>
    with SingleTickerProviderStateMixin {
  late final _corazon = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 700));
  var _verOriginal = false;

  @override
  void dispose() {
    _corazon.dispose();
    super.dispose();
  }

  /// Like optimista: el corazón y el contador cambian al instante en cualquier pantalla;
  /// cuando llega la publicación del servidor se descarta, y si falla se revierte.
  Publicacion? _optimista;

  @override
  void didUpdateWidget(covariant TarjetaPublicacion anterior) {
    super.didUpdateWidget(anterior);
    if (!identical(anterior.publicacion, widget.publicacion)) _optimista = null;
  }

  Publicacion get p => _optimista ?? widget.publicacion;

  void _like() {
    final actual = p;
    setState(() => _optimista = actual.copyWith(
        meGusta: !actual.meGusta, likes: actual.likes + (actual.meGusta ? -1 : 1)));
    widget.alAlternarLike(actual).catchError((_) {
      if (mounted) setState(() => _optimista = null);
    });
  }

  void _dobleToque() {
    _corazon.forward(from: 0);
    if (!p.meGusta) _like();
  }

  void _irPerfil() {
    final mio = p.autor.id == ref.read(miIdProvider);
    mio ? context.go(AppRoutes.perfil) : context.push(AppRoutes.perfilDe(p.autor.id));
  }

  Future<void> _descargar() async {
    final l = AppLocalizations.of(context);
    try {
      await ref.read(accionesProvider).guardarEnGaleria(p.urlImagen);
      if (mounted) avisar(context, l.guardadaEnGaleria);
    } catch (_) {
      if (mounted) avisar(context, l.noSePudoGuardar);
    }
  }

  Future<void> _eliminar() async {
    final l = AppLocalizations.of(context);
    final ok = await confirmar(context,
        titulo: l.eliminarPublicacionTitulo,
        texto: l.eliminarPublicacionTexto,
        aceptar: l.eliminarPublicacionAceptar);
    if (!ok || !mounted) return;
    await ref.read(accionesProvider).eliminar(p);
    if (!mounted) return;
    avisar(context, l.publicacionEliminada);
    widget.alEliminar?.call();
  }

  void _opciones() {
    final l = AppLocalizations.of(context);
    final mio = p.autor.id == ref.read(miIdProvider);
    mostrarOpciones(context, [
      if (mio) ...[
        OpcionHoja(l.editarDescripcion, () => editarDescripcion(context, ref, p)),
        OpcionHoja(l.verDetallesEdicion,
            () => context.push(AppRoutes.procesamientoDe(p.procesamientoId))),
        OpcionHoja(l.eliminarPublicacion, _eliminar, peligro: true),
      ] else ...[
        OpcionHoja(l.reportarPublicacion, () async {
          await ref.read(accionesProvider).reportarPublicacion(p.id);
          if (mounted) avisar(context, '${l.reporteEnviadoTitulo}. ${l.reportePublicacionTexto}');
        }, peligro: true),
        OpcionHoja(l.verPerfil, _irPerfil),
      ],
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    const negrita = TextStyle(fontWeight: FontWeight.w700);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Cabecera
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
          child: Row(
            children: [
              GestureDetector(onTap: _irPerfil, child: AvatarUsuario(p.autor)),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  onTap: _irPerfil,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.autor.usuario,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      InsigniaUps(perfil: p.autor, compacta: true),
                      Text(AppFiltros.nombre(p.filtro),
                          style:
                              const TextStyle(fontSize: 11, color: AppColores.textoSecundario)),
                    ],
                  ),
                ),
              ),
              IconButton(
                  tooltip: l.opciones, icon: const Icon(Icons.more_horiz), onPressed: _opciones),
            ],
          ),
        ),
        // Foto
        GestureDetector(
          onDoubleTap: _dobleToque,
          onLongPressStart:
              p.urlOriginal == null ? null : (_) => setState(() => _verOriginal = true),
          onLongPressEnd:
              p.urlOriginal == null ? null : (_) => setState(() => _verOriginal = false),
          child: AspectRatio(
            aspectRatio: 1,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ImagenRed(_verOriginal ? p.urlOriginal! : p.urlImagen),
                if (_verOriginal)
                  Positioned(
                    top: 12,
                    left: 12,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColores.azul.withValues(alpha: 0.86),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        child: Text(l.antes,
                            style: const TextStyle(
                                color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ),
                Positioned(
                  bottom: 12,
                  left: 12,
                  child: SelloGpu(publicacion: p),
                ),
                Center(
                  child: AnimatedBuilder(
                    animation: _corazon,
                    builder: (_, _) {
                      final t = _corazon.value;
                      if (t == 0 || t == 1) return const SizedBox.shrink();
                      final escala = t < 0.3 ? t / 0.3 * 1.2 : (t < 0.5 ? 1.2 - (t - 0.3) : 1.0);
                      return Opacity(
                        opacity: t < 0.8 ? 1 : (1 - t) / 0.2,
                        child: Transform.scale(
                          scale: escala,
                          child: const Icon(Icons.favorite, color: Colors.white, size: 96,
                              shadows: [Shadow(blurRadius: 12, color: Colors.black38)]),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        // Acciones
        Row(
          children: [
            IconButton(
              tooltip: l.meGustaAccion,
              onPressed: _like,
              icon: Icon(p.meGusta ? Icons.favorite : Icons.favorite_border,
                  color: p.meGusta ? AppColores.error : Theme.of(context).colorScheme.onSurface,
                  size: 26),
            ),
            IconButton(
              tooltip: l.comentar,
              onPressed: () => context.push(AppRoutes.comentariosDe(p.id)),
              icon: const Icon(Icons.mode_comment_outlined, size: 24),
            ),
            const Spacer(),
            IconButton(
                tooltip: l.descargar,
                onPressed: _descargar,
                icon: const Icon(Icons.download_outlined, size: 26)),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(l.meGusta(p.likes), style: negrita),
              if (p.descripcion.isNotEmpty)
                Text.rich(TextSpan(children: [
                  TextSpan(text: '${p.autor.usuario} ', style: negrita),
                  TextSpan(text: p.descripcion),
                ])),
              if (p.comentarios > 0)
                GestureDetector(
                  onTap: () => context.push(AppRoutes.comentariosDe(p.id)),
                  child: Text(l.verComentarios(p.comentarios),
                      style: const TextStyle(color: AppColores.textoSecundario)),
                ),
              Text(haceCuanto(l, p.creada),
                  style: const TextStyle(fontSize: 11, color: AppColores.textoSecundario)),
            ],
          ),
        ),
      ],
    );
  }
}
