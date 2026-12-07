import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../config/app_config.dart';
import '../../controllers/camara_controller.dart';
import '../../controllers/editor_controller.dart';
import '../../l10n/generado/app_localizations.dart';
import '../../providers/app_providers.dart';
import '../../routes/app_routes.dart';
import '../../utils/constants/app_filtros.dart';
import '../../utils/fotogramas.dart';
import 'vista_filtrada.dart';

/// Cámara en vivo al estilo de las Historias de Instagram: se abre deslizando el feed
/// hacia la derecha, los filtros pasan por dentro del aro del disparador y tocar el
/// filtro del centro toma la foto. Modo híbrido: ver [CamaraController].
class CamaraScreen extends ConsumerStatefulWidget {
  const CamaraScreen({super.key});

  @override
  ConsumerState<CamaraScreen> createState() => _CamaraScreenState();
}

class _CamaraScreenState extends ConsumerState<CamaraScreen>
    with WidgetsBindingObserver {
  // 5 burbujas a lo ancho, como en Instagram.
  late final PageController _carrusel;

  List<CameraDescription> _camaras = const [];
  CameraController? _cam;
  int _indiceCamara = 0;
  FlashMode _flash = FlashMode.off;
  bool _sinPermiso = false;
  bool _disparando = false;
  bool _convirtiendo = false;
  bool _flashPantalla = false;

  /// Evita dos aperturas a la vez: el diálogo de permiso dispara inactive/resumed mientras abre.
  bool _abriendo = false;
  // Cámara realmente abierta: los fotogramas se rotan/espejan según esta, no según el índice.
  CameraDescription? _descAbierta;
  // Liberación en curso: la siguiente apertura la espera (CameraX comparte el proveedor).
  Future<void>? _liberando;
  bool _enPrimerPlano = true;

  /// Sin cámara (simulador, pruebas): foto fija que hace de vista y de fotograma.
  Uint8List? _prueba;
  Timer? _relojPrueba;

  @override
  void initState() {
    super.initState();
    _carrusel = PageController(
      viewportFraction: 0.2,
      initialPage: ref.read(camaraProvider).indice,
    );
    WidgetsBinding.instance.addObserver(this);
    _iniciar();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _relojPrueba?.cancel();
    _soltar(_cam);
    _carrusel.dispose();
    super.dispose();
  }

  // Al salir de la app se suelta la cámara (la exige iOS y la usan otras apps).
  @override
  void didChangeAppLifecycleState(AppLifecycleState estado) {
    if (_prueba != null) return;
    _enPrimerPlano = estado == AppLifecycleState.resumed;
    // Si se está abriendo, _abrir() revisa _enPrimerPlano al terminar.
    if (_abriendo) return;
    if (estado == AppLifecycleState.inactive) {
      final c = _cam;
      _cam = null;
      _liberando = _soltar(c);
    } else if (estado == AppLifecycleState.resumed && _cam == null) {
      _abrirCamara();
    }
  }

  Future<void> _iniciar() async {
    _camaras = await ref.read(camarasProvider.future);
    if (!mounted) return;
    if (_camaras.isEmpty) {
      final foto = await imagenDePrueba();
      final mini = await miniaturaJpeg(foto);
      if (!mounted) return;
      setState(() => _prueba = foto);
      // Mismo ritmo que con la cámara: el GPU recibe "fotogramas" de la imagen fija.
      void enviar() {
        final ctrl = ref.read(camaraProvider.notifier);
        if (ctrl.quiereFotograma()) ctrl.enviarFotograma(mini);
      }

      enviar();
      _relojPrueba = Timer.periodic(
        const Duration(milliseconds: 500),
        (_) => enviar(),
      );
      return;
    }
    // La trasera primero, como Instagram.
    final trasera = _camaras.indexWhere(
      (c) => c.lensDirection == CameraLensDirection.back,
    );
    _indiceCamara = trasera < 0 ? 0 : trasera;
    await _abrirCamara();
  }

  /// El plugin de Android lanza error si se suelta una cámara cuya vista previa no llegó a
  /// crearse; en ese caso no hay nada que liberar.
  Future<void> _soltar(CameraController? c) async {
    try {
      await c?.dispose();
    } catch (_) {}
  }

  Future<void> _abrirCamara() async {
    if (_abriendo) return;
    _abriendo = true;
    try {
      await _abrir();
    } finally {
      _abriendo = false;
    }
  }

  Future<void> _abrir() async {
    // En Android, CameraX comparte un solo proveedor: soltar la cámara vieja DESPUÉS de abrir
    // la nueva hace unbindAll() y apaga también la nueva (pantalla negra al girar).
    final pendiente = _liberando;
    if (pendiente != null) await pendiente;
    final vieja = _cam;
    if (vieja != null) {
      setState(() => _cam = null);
      await _soltar(vieja);
    }
    final desc = _camaras[_indiceCamara];
    final cam = CameraController(
      desc,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: Platform.isIOS
          ? ImageFormatGroup.bgra8888
          : ImageFormatGroup.yuv420,
    );
    try {
      await cam.initialize();
      try {
        await cam.setFlashMode(FlashMode.off);
      } on CameraException {
        // Algunas cámaras frontales no implementan el control de flash.
      }
      await cam.startImageStream(_alFotograma);
    } on CameraException catch (e) {
      await _soltar(cam);
      if (!mounted) return;
      setState(
        () => _sinPermiso =
            e.code.contains('Access') || e.code.contains('ermission'),
      );
      return;
    }
    // La app pasó a segundo plano mientras se abría: no quedarse con la cámara.
    if (!mounted || !_enPrimerPlano) {
      await _soltar(cam);
      return;
    }
    _descAbierta = desc;
    setState(() {
      _cam = cam;
      _sinPermiso = false;
    });
  }

  /// Llega ~30 veces por segundo; solo se convierte uno cada 1,5 s (lo decide el controller).
  void _alFotograma(CameraImage im) {
    // Pueden llegar fotogramas en cola después de cerrar la pantalla.
    if (!mounted) return;
    if (_convirtiendo || !ref.read(camaraProvider.notifier).quiereFotograma()) {
      return;
    }
    final desc = _descAbierta;
    if (desc == null) return;
    _convirtiendo = true;
    final crudo = FotogramaCrudo(
      ancho: im.width,
      alto: im.height,
      bgra: im.format.group == ImageFormatGroup.bgra8888,
      // Copia: el búfer de la cámara se reutiliza en el siguiente fotograma.
      planos: [
        for (final p in im.planes)
          PlanoCrudo(
            Uint8List.fromList(p.bytes),
            p.bytesPerRow,
            p.bytesPerPixel ?? 1,
          ),
      ],
      // El sensor entrega horizontal; la app va en vertical.
      rotacion: im.width > im.height ? desc.sensorOrientation : 0,
      espejo: desc.lensDirection == CameraLensDirection.front,
    );
    fotogramaAJpeg(crudo).then(
      (jpeg) {
        _convirtiendo = false;
        if (mounted) ref.read(camaraProvider.notifier).enviarFotograma(jpeg);
      },
      onError: (_) {
        _convirtiendo = false;
      },
    );
  }

  Future<void> _girar() async {
    // Durante una apertura se ignora el toque: el índice no se adelanta a la cámara abierta.
    if (_camaras.length < 2 || _disparando || _abriendo) return;
    _indiceCamara = (_indiceCamara + 1) % _camaras.length;
    await _abrirCamara();
  }

  void _cambiarFlash() {
    setState(() {
      _flash = _flash == FlashMode.off ? FlashMode.always : FlashMode.off;
    });
  }

  Future<void> _disparar() async {
    if (_disparando) return;
    setState(() => _disparando = true);
    HapticFeedback.mediumImpact();
    try {
      Uint8List? bytes = _prueba;
      final cam = _cam;
      if (bytes == null && cam != null && cam.value.isInitialized) {
        // Android no deja tomar foto con el flujo de fotogramas abierto.
        if (cam.value.isStreamingImages) await cam.stopImageStream();
        if (_flash != FlashMode.off &&
            _descAbierta?.lensDirection == CameraLensDirection.front) {
          if (mounted) setState(() => _flashPantalla = true);
          try {
            await Future.delayed(const Duration(milliseconds: 350));
            bytes = await (await cam.takePicture()).readAsBytes();
          } finally {
            if (mounted) setState(() => _flashPantalla = false);
          }
        } else if (_flash != FlashMode.off) {
          try {
            await cam.setFlashMode(FlashMode.torch);
            await Future.delayed(const Duration(milliseconds: 350));
            bytes = await (await cam.takePicture()).readAsBytes();
          } finally {
            try {
              await cam.setFlashMode(FlashMode.off);
            } on CameraException {
              // La captura ya terminó; no impedir que la vista previa se recupere.
            }
          }
        } else {
          bytes = await (await cam.takePicture()).readAsBytes();
        }
      }
      if (bytes != null) await _seguirConFoto(bytes, 'camara.jpg');
    } on CameraException {
      // Si falla la captura se queda en la cámara; el usuario puede volver a tocar.
    } finally {
      if (mounted) setState(() => _disparando = false);
      final cam = _cam;
      if (cam != null &&
          cam.value.isInitialized &&
          !cam.value.isStreamingImages) {
        try {
          await cam.startImageStream(_alFotograma);
        } on CameraException {
          // La próxima apertura volverá a inicializar la vista previa.
        }
      }
    }
  }

  Future<void> _galeria() async {
    final x = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: AppConfig.maxLado.toDouble(),
      maxHeight: AppConfig.maxLado.toDouble(),
      imageQuality: 92,
    );
    if (x == null || !mounted) return;
    await _seguirConFoto(await x.readAsBytes(), x.name);
  }

  /// La foto completa sigue el flujo de siempre: editor con el filtro ya elegido,
  /// enviado al GPU de una vez (en la cámara ya se eligió, no hace falta "Aplicar").
  Future<void> _seguirConFoto(Uint8List bytes, String nombre) async {
    final filtro = ref.read(camaraProvider).filtro;
    final ed = ref.read(editorProvider.notifier)
      ..elegirFoto(bytes, nombre)
      ..elegirFiltro(filtro);
    if (filtro != EstadoEditor.original) ed.aplicar();
    await context.push(AppRoutes.filtros);
  }

  void _irA(int i) => _carrusel.animateToPage(
    i,
    duration: const Duration(milliseconds: 250),
    curve: Curves.easeOut,
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final e = ref.watch(camaraProvider);
    final modoDev = ref.watch(modoDesarrolladorProvider);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          _vista(e.filtro),
                          // Degradados para que los íconos blancos se lean sobre cielo claro.
                          const _Degradado(arriba: true),
                          const _Degradado(arriba: false),
                          _barraSuperior(l, e, modoDev),
                          if (_prueba != null)
                            Positioned(
                              top: 64,
                              left: 0,
                              right: 0,
                              child: Center(
                                child: _Chip(texto: l.camaraImagenPrueba),
                              ),
                            ),
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 20,
                            child: _carruselFiltros(l, e),
                          ),
                        ],
                      ),
                    ),
                  ),
                  _barraInferior(l),
                ],
              ),
            ),
            IgnorePointer(
              child: AnimatedOpacity(
                opacity: _flashPantalla ? 1 : 0,
                duration: const Duration(milliseconds: 80),
                child: const ColoredBox(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _vista(String filtro) {
    final l = AppLocalizations.of(context);
    Widget? vista;
    final cam = _cam;
    if (_prueba != null) {
      vista = Image.memory(_prueba!, fit: BoxFit.cover, gaplessPlayback: true);
    } else if (cam != null &&
        cam.value.isInitialized &&
        cam.value.previewSize != null) {
      // previewSize viene en horizontal; se invierte para llenar la pantalla vertical.
      final t = cam.value.previewSize!;
      vista = FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: t.height,
          height: t.width,
          child: CameraPreview(cam),
        ),
      );
    } else if (_sinPermiso) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: [
              const Icon(
                Icons.no_photography_outlined,
                color: Colors.white,
                size: 48,
              ),
              Text(
                l.camaraSinPermisoTitulo,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                l.camaraSinPermisoTexto,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70),
              ),
              FilledButton(onPressed: _galeria, child: Text(l.galeria)),
            ],
          ),
        ),
      );
    }
    if (vista == null) return const ColoredBox(color: Color(0xFF111111));
    // Visor en vivo con shaders en la GPU del teléfono; la foto la procesa PyCUDA.
    return VistaFiltrada(filtro: filtro, child: vista);
  }

  Widget _barraSuperior(
    AppLocalizations l,
    EstadoCamara e,
    bool modoDev,
  ) => Positioned(
    top: 8,
    left: 8,
    right: 8,
    child: Row(
      children: [
        IconButton(
          tooltip: l.camaraCerrar,
          onPressed: () => context.pop(),
          icon: const Icon(Icons.close, color: Colors.white, size: 30),
        ),
        const Spacer(),
        IconButton(
          tooltip: l.camaraFlash,
          onPressed: _prueba == null ? _cambiarFlash : null,
          icon: Icon(
            _flash == FlashMode.off ? Icons.flash_off : Icons.flash_on,
            color: Colors.white,
            size: 28,
          ),
        ),
        const Spacer(),
        // El indicador del GPU solo en modo desarrollador: la cámara queda como Instagram.
        SizedBox(
          width: 140,
          child: Align(
            alignment: Alignment.centerRight,
            child: modoDev
                ? _Chip(
                    texto: switch (e.gpu) {
                      EstadoGpu.enVivo => l.camaraGpuEnVivo(e.latenciaMs ?? 0),
                      EstadoGpu.esperando => l.camaraGpuEsperando,
                      EstadoGpu.noDisponible => l.camaraGpuNoDisponible,
                    },
                  )
                : null,
          ),
        ),
      ],
    ),
  );

  Widget _carruselFiltros(AppLocalizations l, EstadoCamara e) {
    final claves = CamaraController.claves;
    String nombre(String c) =>
        c == EstadoEditor.original ? l.camaraNormal : AppFiltros.nombre(c);
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 10,
      children: [
        // Nombre del filtro sobre el disparador, como el nombre del efecto en Instagram.
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: Text(
            nombre(e.filtro),
            key: ValueKey(e.filtro),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w600,
              shadows: [
                Shadow(blurRadius: 8, color: Colors.black87),
                Shadow(blurRadius: 2, color: Colors.black54),
              ],
            ),
          ),
        ),
        SizedBox(
          height: 92,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PageView.builder(
                controller: _carrusel,
                itemCount: claves.length,
                onPageChanged: (i) {
                  HapticFeedback.selectionClick();
                  ref.read(camaraProvider.notifier).elegir(i);
                },
                itemBuilder: (_, i) {
                  final elegida = i == e.indice;
                  return Center(
                    child: Semantics(
                      button: true,
                      selected: elegida,
                      label: elegida
                          ? l.camaraDisparar(nombre(claves[i]))
                          : '${l.filtro} ${nombre(claves[i])}',
                      child: GestureDetector(
                        onTap: elegida ? _disparar : () => _irA(i),
                        child: _Burbuja(
                          clave: claves[i],
                          elegida: elegida,
                          previaGpu: e.previasGpu[claves[i]],
                          fotograma: e.fotograma,
                          cargando: e.gpu == EstadoGpu.esperando,
                        ),
                      ),
                    ),
                  );
                },
              ),
              // El aro del disparador queda fijo y los filtros pasan por dentro.
              IgnorePointer(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  width: _disparando ? 78 : 86,
                  height: _disparando ? 78 : 86,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 5),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _barraInferior(AppLocalizations l) => SizedBox(
    height: 64,
    child: Row(
      children: [
        const SizedBox(width: 16),
        // Galería: cuadradito con borde, como Instagram.
        Semantics(
          button: true,
          label: l.galeria,
          child: GestureDetector(
            onTap: _galeria,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white, width: 2),
                color: Colors.white12,
              ),
              child: const Icon(
                Icons.photo_library_outlined,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
        ),
        const Spacer(),
        Text(
          l.navNueva.toUpperCase(),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
          ),
        ),
        const Spacer(),
        IconButton(
          tooltip: l.camaraGirar,
          onPressed: _camaras.length > 1 ? _girar : null,
          icon: const Icon(Icons.cached, color: Colors.white, size: 30),
        ),
        const SizedBox(width: 4),
      ],
    ),
  );
}

/// Burbuja de un filtro: miniatura real del GPU si ya llegó; si no, el último
/// fotograma con la aproximación local, y un aro girando mientras carga.
class _Burbuja extends StatelessWidget {
  const _Burbuja({
    required this.clave,
    required this.elegida,
    required this.previaGpu,
    required this.fotograma,
    required this.cargando,
  });

  final String clave;
  final bool elegida;
  final Uint8List? previaGpu;
  final Uint8List? fotograma;
  final bool cargando;

  @override
  Widget build(BuildContext context) {
    final tam = elegida ? 70.0 : 56.0;
    final normal = clave == EstadoEditor.original;
    Widget contenido;
    if (normal) {
      // "Normal" es el disparador vacío de Instagram.
      contenido = const ColoredBox(color: Colors.white24);
    } else if (previaGpu != null) {
      contenido = Image.memory(
        previaGpu!,
        fit: BoxFit.cover,
        gaplessPlayback: true,
      );
    } else if (fotograma != null) {
      final aprox = AppFiltros.aproximacion(clave);
      final img = Image.memory(
        fotograma!,
        fit: BoxFit.cover,
        gaplessPlayback: true,
      );
      contenido = aprox == null
          ? img
          : ColorFiltered(colorFilter: aprox, child: img);
    } else {
      contenido = const ColoredBox(color: Colors.white12);
    }
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: tam,
      height: tam,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: elegida || normal
            ? null
            : Border.all(color: Colors.white70, width: 1.5),
        boxShadow: const [BoxShadow(blurRadius: 6, color: Colors.black26)],
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipOval(child: contenido),
          if (cargando && !normal && previaGpu == null)
            const Padding(
              padding: EdgeInsets.all(2),
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.texto});
  final String texto;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: Colors.black45,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      texto,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

class _Degradado extends StatelessWidget {
  const _Degradado({required this.arriba});
  final bool arriba;

  @override
  Widget build(BuildContext context) => Align(
    alignment: arriba ? Alignment.topCenter : Alignment.bottomCenter,
    child: IgnorePointer(
      child: Container(
        height: arriba ? 110 : 230,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: arriba ? Alignment.topCenter : Alignment.bottomCenter,
            end: arriba ? Alignment.bottomCenter : Alignment.topCenter,
            colors: [
              arriba ? Colors.black45 : Colors.black54,
              Colors.transparent,
            ],
          ),
        ),
      ),
    ),
  );
}
