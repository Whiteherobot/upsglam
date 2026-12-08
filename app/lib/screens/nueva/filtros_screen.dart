import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../controllers/editor_controller.dart';
import '../../l10n/generado/app_localizations.dart';
import '../../models/error_api.dart';
import '../../providers/app_providers.dart';
import '../../routes/app_routes.dart';
import '../../utils/constants/app_colores.dart';
import '../../utils/constants/app_filtros.dart';
import '../../utils/tiempo.dart';
import '../../widgets/common/imagen_red.dart';
import '../../widgets/common/textos_error.dart';
import '../../utils/pantalla.dart';

/// Pantalla 4: carrusel de filtros como Instagram y nivel bajo/medio/alto. Como la ruleta de la
/// cámara en vivo, elegir un filtro o nivel lo aplica en la GPU solo; gana el último elegido.
class FiltrosScreen extends ConsumerWidget {
  const FiltrosScreen({super.key});

  static const _fondo = AppColores.noche;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final e = ref.watch(editorProvider);
    final ctrl = ref.read(editorProvider.notifier);
    final foto = e.foto;
    if (foto == null) {
      return const Scaffold(backgroundColor: _fondo, body: SizedBox.shrink());
    }
    final previas = ref.watch(vistasPreviasProvider).valueOrNull ?? const {};
    final modoDev = ref.watch(modoDesarrolladorProvider);
    final claves = [EstadoEditor.original, ...AppFiltros.nombres.keys];

    final estado = switch (e.fase) {
      FaseEditor.original || FaseEditor.sinFoto => l.estadoOriginal,
      FaseEditor.sinAplicar => l.estadoSinAplicar,
      FaseEditor.aplicando => l.estadoAplicando,
      FaseEditor.listo => modoDev && e.resultado?.metricas != null
          ? l.estadoListoMs(ms(l, e.resultado!.metricas!.kernelMs))
          : l.estadoListo,
      FaseEditor.error => textosError(l, e.error!).$1,
    };

    final mostrarResultado = e.fase == FaseEditor.listo && !e.verOriginal;
    return Scaffold(
      backgroundColor: _fondo,
      appBar: AppBar(
        backgroundColor: _fondo,
        foregroundColor: Colors.white,
        leading: IconButton(
          tooltip: l.cancelar,
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        actions: [
          TextButton(
            onPressed: e.puedeSeguir ? () => context.push(AppRoutes.compartir) : null,
            style: TextButton.styleFrom(
                foregroundColor: AppColores.oro, disabledForegroundColor: Colors.white38),
            child: Text(l.siguiente, style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
      body: SafeArea(
        child: DisposicionFoto(
            // Nivel, ruleta y barra inferior siempre visibles.
            reservaControles: 270,
            // Foto
            foto: AspectRatio(
              aspectRatio: 1,
              child: GestureDetector(
                // Mantener presionado para comparar con la original, como Instagram.
                onLongPressStart: (_) => ctrl.verOriginal(true),
                onLongPressEnd: (_) => ctrl.verOriginal(false),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (mostrarResultado)
                      ImagenRed(e.resultado!.urlResultado ?? '')
                    else
                      Image.memory(foto, fit: BoxFit.cover, gaplessPlayback: true),
                    if (e.aplicando)
                      const ColoredBox(
                        color: Colors.black45,
                        child: Center(child: CircularProgressIndicator(color: AppColores.oro)),
                      ),
                    if (e.fase == FaseEditor.listo)
                      Positioned(
                        left: 12,
                        bottom: 12,
                        child: _Pastilla(
                          texto: l.verOriginal,
                          activa: e.verOriginal,
                          alTocar: () => ctrl.verOriginal(!e.verOriginal),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          controles: [
            const SizedBox(height: 10),
            Text(estado,
                key: const Key('estado-editor'),
                style: TextStyle(
                    color: e.fase == FaseEditor.error ? const Color(0xFFFCA5A5) : Colors.white70,
                    fontSize: 13)),
            const SizedBox(height: 8),
            // Nivel
            if (e.filtro != EstadoEditor.original)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 8,
                children: [
                  for (final (n, t) in [
                    ('bajo', l.nivelBajo),
                    ('medio', l.nivelMedio),
                    ('alto', l.nivelAlto)
                  ])
                    _Pastilla(
                        texto: t,
                        activa: e.nivel == n,
                        alTocar: () => ctrl.elegirNivel(n)),
                ],
              ),
            const Spacer(),
            if (e.fase == FaseEditor.error)
              _TarjetaError(error: e.error!)
            else
              // Carrusel
              SizedBox(
                height: 118,
                child: _Carrusel(
                  inicial: claves.indexOf(e.filtro),
                  itemCount: claves.length,
                  itemBuilder: (i) => _Miniatura(
                    clave: claves[i],
                    foto: foto,
                    previa: previas[claves[i]],
                    elegida: e.filtro == claves[i],
                    alTocar: () => ctrl.elegirFiltro(claves[i]),
                  ),
                ),
              ),
            // Barra inferior
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                spacing: 12,
                children: [
                  TextButton(
                    style: TextButton.styleFrom(foregroundColor: Colors.white),
                    onPressed: () => context.pop(),
                    child: Text(l.cambiarFoto),
                  ),
                  Expanded(
                    child: FilledButton(
                      key: const Key('boton-siguiente'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColores.oro,
                        foregroundColor: AppColores.azul,
                        disabledBackgroundColor: Colors.white12,
                        disabledForegroundColor: Colors.white54,
                      ),
                      onPressed: e.puedeSeguir ? () => context.push(AppRoutes.compartir) : null,
                      child: Text(e.aplicando ? l.aplicando : l.siguiente),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Carrusel horizontal que abre centrado en el filtro elegido: al venir de la cámara
/// con "Neón", ese filtro debe verse marcado y no quedar fuera de la pantalla.
class _Carrusel extends StatefulWidget {
  const _Carrusel({required this.inicial, required this.itemCount, required this.itemBuilder});

  final int inicial;
  final int itemCount;
  final Widget Function(int) itemBuilder;

  static const ancho = 80.0, separacion = 14.0, margen = 16.0;

  @override
  State<_Carrusel> createState() => _CarruselState();
}

class _CarruselState extends State<_Carrusel> {
  ScrollController? _scroll;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_scroll != null) return;
    const paso = _Carrusel.ancho + _Carrusel.separacion;
    final pantalla = MediaQuery.sizeOf(context).width;
    final centro = _Carrusel.margen + widget.inicial * paso + _Carrusel.ancho / 2;
    final maximo = 2 * _Carrusel.margen + widget.itemCount * paso - _Carrusel.separacion - pantalla;
    _scroll = ScrollController(
        initialScrollOffset: (centro - pantalla / 2).clamp(0.0, maximo < 0 ? 0.0 : maximo));
  }

  @override
  void dispose() {
    _scroll?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListView.separated(
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: _Carrusel.margen),
        itemCount: widget.itemCount,
        separatorBuilder: (_, _) => const SizedBox(width: _Carrusel.separacion),
        itemBuilder: (_, i) => widget.itemBuilder(i),
      );
}

class _Pastilla extends StatelessWidget {
  const _Pastilla({required this.texto, required this.activa, required this.alTocar});
  final String texto;
  final bool activa;
  final VoidCallback? alTocar;

  @override
  Widget build(BuildContext context) => Material(
        color: activa ? AppColores.oro : Colors.white.withValues(alpha: 0.15),
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: alTocar,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40, minWidth: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Center(
                child: Text(texto,
                    style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: activa ? AppColores.azul : Colors.white)),
              ),
            ),
          ),
        ),
      );
}

class _Miniatura extends StatelessWidget {
  const _Miniatura({
    required this.clave,
    required this.foto,
    required this.previa,
    required this.elegida,
    required this.alTocar,
  });

  final String clave;
  final Uint8List foto;
  final Uint8List? previa;
  final bool elegida;
  final VoidCallback? alTocar;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final nombre = clave == EstadoEditor.original ? l.original : AppFiltros.nombre(clave);
    final tam = elegida ? 76.0 : 64.0;
    // cacheWidth: decodifica una miniatura y no la foto entera 7 veces.
    Widget img = previa != null
        ? Image.memory(previa!, fit: BoxFit.cover, cacheWidth: 200, gaplessPlayback: true)
        : Image.memory(foto, fit: BoxFit.cover, cacheWidth: 200, gaplessPlayback: true);
    final aprox = previa == null ? AppFiltros.aproximacion(clave) : null;
    if (aprox != null) img = ColorFiltered(colorFilter: aprox, child: img);
    return Semantics(
      button: true,
      selected: elegida,
      label: '${l.filtro} $nombre',
      child: GestureDetector(
        onTap: alTocar,
        child: SizedBox(
          width: 80,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            spacing: 6,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: tam,
                height: tam,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: elegida ? Colors.white : Colors.white38, width: 2),
                ),
                child: ClipOval(child: img),
              ),
              Text(nombre,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: elegida ? Colors.white : Colors.white70,
                      fontSize: 12,
                      fontWeight: elegida ? FontWeight.w700 : FontWeight.w500)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Errores del procesamiento en la misma pantalla (tableros 15 y 15b), con la acción que toca.
class _TarjetaError extends ConsumerWidget {
  const _TarjetaError({required this.error});
  final ErrorApi error;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final ctrl = ref.read(editorProvider.notifier);
    final (titulo, texto) = textosError(l, error);
    final (String principal, VoidCallback accion) = switch (error.tipo) {
      TipoError.imagenMuyGrande => (l.reducirYEnviar, ctrl.reducirYAplicar),
      TipoError.sesionExpirada => (
          l.volverAIniciarSesion,
          () => ref.read(authProvider).cerrarSesion()
        ),
      TipoError.formatoNoSoportado ||
      TipoError.archivoMuyGrande ||
      TipoError.parametroNoPermitido =>
        (l.elegirOtraFoto, () => context.pop()),
      _ => (l.reintentar, ctrl.aplicar),
    };
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Text(titulo, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          if (texto != null)
            Text(texto, style: const TextStyle(fontSize: 13, color: AppColores.textoSecundario)),
          if (error.detalle != null)
            Text(error.detalle!,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 11,
                    color: AppColores.textoSecundario)),
          const SizedBox(height: 4),
          FilledButton(onPressed: accion, child: Text(principal)),
        ],
      ),
    );
  }
}
