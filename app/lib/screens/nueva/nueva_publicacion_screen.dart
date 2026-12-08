import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../config/app_config.dart';
import '../../controllers/editor_controller.dart';
import '../../l10n/generado/app_localizations.dart';
import '../../providers/app_providers.dart';
import '../../routes/app_routes.dart';
import '../../services/galeria.dart';
import '../../utils/constants/app_colores.dart';
import '../../utils/pantalla.dart';

/// Pantalla 3: elegir la foto, como Instagram. La galería del teléfono sale directo en una
/// cuadrícula (pide permiso a las fotos); la foto elegida se ve arriba (o a la izquierda en
/// tablet horizontal) y "Siguiente" lleva a los filtros. La cámara queda para las historias
/// (deslizar el feed a la derecha). En web/escritorio, o si no hay permiso, se usa el
/// selector del sistema.
class NuevaPublicacionScreen extends ConsumerStatefulWidget {
  const NuevaPublicacionScreen({super.key});

  @override
  ConsumerState<NuevaPublicacionScreen> createState() => _NuevaPublicacionScreenState();
}

class _NuevaPublicacionScreenState extends ConsumerState<NuevaPublicacionScreen> {
  PermisoGaleria? _permiso;
  final _fotos = <FotoGaleria>[];
  final _miniaturas = <String, Future<Uint8List?>>{};
  String? _elegida;
  int _pagina = 0;
  bool _hayMas = true;
  bool _cargando = false;
  bool _abriendo = false;

  @override
  void initState() {
    super.initState();
    _iniciar();
  }

  Future<void> _iniciar() async {
    final galeria = ref.read(galeriaProvider);
    final permiso = await galeria.pedirPermiso();
    if (!mounted) return;
    setState(() => _permiso = permiso);
    if (permiso == PermisoGaleria.concedido) {
      await _cargarMas();
      // Como Instagram: la más reciente queda elegida al entrar.
      if (_fotos.isNotEmpty && ref.read(editorProvider).foto == null) _seleccionar(_fotos.first);
    }
  }

  Future<void> _cargarMas() async {
    if (_cargando || !_hayMas) return;
    _cargando = true;
    try {
      final nuevas = await ref.read(galeriaProvider).fotos(pagina: _pagina);
      if (!mounted) return;
      setState(() {
        _fotos.addAll(nuevas);
        _pagina++;
        _hayMas = nuevas.isNotEmpty;
      });
    } finally {
      _cargando = false;
    }
  }

  Future<void> _seleccionar(FotoGaleria f) async {
    setState(() {
      _elegida = f.id;
      _abriendo = true;
    });
    final bytes = await f.completa();
    if (!mounted || _elegida != f.id) return;
    setState(() => _abriendo = false);
    if (bytes != null) ref.read(editorProvider.notifier).elegirFoto(bytes, f.nombre);
  }

  Future<void> _selectorDelSistema() async {
    // image_picker ya la entrega con el lado mayor en 4096 px: casi nunca llega un 413.
    final x = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: AppConfig.maxLado.toDouble(),
      maxHeight: AppConfig.maxLado.toDouble(),
      imageQuality: 92,
    );
    if (x == null) return;
    final bytes = await x.readAsBytes();
    ref.read(editorProvider.notifier).elegirFoto(bytes, x.name);
    if (mounted) setState(() => _elegida = null);
    // Sin galería propia (web/escritorio) se sigue directo a filtros, como antes.
    if (_permiso != PermisoGaleria.concedido && mounted) _irAFiltros();
  }

  /// Al pasar a filtros ya se aplica el filtro predeterminado: la ruleta abre con resultado.
  void _irAFiltros() {
    ref.read(editorProvider.notifier).aplicar();
    context.push(AppRoutes.filtros);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final foto = ref.watch(editorProvider.select((e) => e.foto));
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
            tooltip: l.cancelar, icon: const Icon(Icons.close), onPressed: () => context.pop()),
        title: Text(l.navNueva, style: const TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          TextButton(
            onPressed: foto == null || _abriendo ? null : _irAFiltros,
            child: Text(l.siguiente, style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
      body: SafeArea(
        child: DisposicionFoto(
          foto: _vistaPrevia(l, foto),
          controles: _permiso == PermisoGaleria.concedido
              ? [_barraGaleria(l), Expanded(child: _cuadricula(l))]
              : [Expanded(child: _sinGaleria(l))],
        ),
      ),
    );
  }

  Widget _vistaPrevia(AppLocalizations l, Uint8List? foto) => AspectRatio(
        aspectRatio: 1,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (foto != null)
              Image.memory(foto, fit: BoxFit.cover, gaplessPlayback: true)
            else
              ColoredBox(
                color: context.fondoSuave,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 10,
                  children: [
                    Icon(Icons.photo_library_outlined, size: 56, color: context.textoSecundario),
                    Text(l.eligeFoto,
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: context.textoSecundario)),
                  ],
                ),
              ),
            if (_abriendo) const Center(child: CircularProgressIndicator()),
          ],
        ),
      );

  Widget _barraGaleria(AppLocalizations l) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Row(
          children: [
            Text(l.recientes, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const Spacer(),
            IconButton(
              tooltip: l.otraCarpeta,
              icon: const Icon(Icons.folder_open_outlined),
              onPressed: _selectorDelSistema,
            ),
          ],
        ),
      );

  Widget _cuadricula(AppLocalizations l) {
    if (_fotos.isEmpty) {
      return Center(
        child: Text(_cargando ? '' : l.galeriaVacia,
            style: TextStyle(color: context.textoSecundario)),
      );
    }
    final columnas = esAncha(context) ? 5 : 4;
    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n.metrics.pixels > n.metrics.maxScrollExtent - 400) _cargarMas();
        return false;
      },
      child: GridView.builder(
        key: const Key('grilla-galeria'),
        padding: EdgeInsets.zero,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columnas, mainAxisSpacing: 2, crossAxisSpacing: 2),
        itemCount: _fotos.length,
        itemBuilder: (context, i) {
          final f = _fotos[i];
          final miniatura = _miniaturas.putIfAbsent(f.id, f.miniatura);
          final elegida = f.id == _elegida;
          return GestureDetector(
            onTap: () => _seleccionar(f),
            child: Stack(
              fit: StackFit.expand,
              children: [
                FutureBuilder<Uint8List?>(
                  future: miniatura,
                  builder: (context, s) => s.data == null
                      ? ColoredBox(color: context.fondoSuave)
                      : Image.memory(s.data!, fit: BoxFit.cover, gaplessPlayback: true),
                ),
                if (elegida) ColoredBox(color: Colors.white.withValues(alpha: 0.35)),
                if (elegida)
                  const Positioned(
                    right: 6,
                    top: 6,
                    child: Icon(Icons.check_circle, color: AppColores.oro, size: 22),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Sin permiso (o en web/escritorio): explicar y ofrecer el selector del sistema.
  Widget _sinGaleria(AppLocalizations l) {
    final denegado = _permiso == PermisoGaleria.denegado;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      child: Column(
        spacing: 12,
        children: [
          if (denegado)
            Text(l.permisoFotosTexto,
                textAlign: TextAlign.center, style: TextStyle(color: context.textoSecundario)),
          if (denegado)
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
                foregroundColor: Theme.of(context).colorScheme.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () async {
                await ref.read(galeriaProvider).abrirAjustes();
                _iniciar();
              },
              icon: const Icon(Icons.lock_open_outlined),
              label: Text(l.permitirFotos),
            ),
          if (_permiso != null)
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _selectorDelSistema,
                icon: const Icon(Icons.photo_outlined),
                label: Text(l.galeria),
              ),
            ),
          const Spacer(),
          Text(l.limitesFoto(AppConfig.maxMb, AppConfig.maxLado),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: context.textoSecundario)),
        ],
      ),
    );
  }
}
