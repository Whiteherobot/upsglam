import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/error_api.dart';
import '../providers/app_providers.dart';
import '../utils/constants/app_filtros.dart';
import 'editor_controller.dart';

/// Cámaras del teléfono. Aparte para poder sustituirlo en pruebas y en el simulador
/// (que no tiene cámara): una lista vacía hace que la pantalla use la imagen de prueba.
final camarasProvider = FutureProvider<List<CameraDescription>>((ref) async {
  try {
    return await availableCameras();
  } catch (_) {
    return const [];
  }
});

/// Cómo va la parte del GPU del modo híbrido.
enum EstadoGpu {
  /// Todavía no llega la primera respuesta: el carrusel muestra la aproximación local.
  esperando,

  /// Las miniaturas del carrusel son las reales del kernel.
  enVivo,

  /// El GPU no tiene `/vistas-previas` todavía, o no responde: se sigue con la
  /// aproximación y se reintenta cada [CamaraController.esperaSinGpu].
  noDisponible,
}

class EstadoCamara {
  const EstadoCamara({
    this.indice = 0,
    this.previasGpu = const {},
    this.fotograma,
    this.gpu = EstadoGpu.esperando,
    this.latenciaMs,
  });

  /// Posición en [CamaraController.claves]; 0 es "Normal" (sin filtro).
  final int indice;

  /// Último resultado de `POST /vistas-previas`: filtro → JPEG del kernel.
  final Map<String, Uint8List> previasGpu;

  /// Último fotograma enviado. Sirve de miniatura (con aproximación) mientras no hay GPU.
  final Uint8List? fotograma;
  final EstadoGpu gpu;

  /// Ida y vuelta de la última vista previa, para el indicador del modo desarrollador.
  final int? latenciaMs;

  String get filtro => CamaraController.claves[indice];

  EstadoCamara copyWith({
    int? indice,
    Map<String, Uint8List>? previasGpu,
    Uint8List? fotograma,
    EstadoGpu? gpu,
    int? latenciaMs,
  }) => EstadoCamara(
    indice: indice ?? this.indice,
    previasGpu: previasGpu ?? this.previasGpu,
    fotograma: fotograma ?? this.fotograma,
    gpu: gpu ?? this.gpu,
    latenciaMs: latenciaMs ?? this.latenciaMs,
  );
}

/// Lógica de la cámara en vivo (modo híbrido):
/// - la vista se tiñe al instante en el teléfono con [AppFiltros.aproximacion];
/// - cada [intervalo] un fotograma de 256 px va a `POST /vistas-previas` y las
///   miniaturas del carrusel pasan a ser las reales del GPU;
/// - al disparar, la foto completa sigue el flujo normal del editor (GPU + publicar).
/// Solo hay una petición en vuelo, para no llenar la cola del GPU con fotogramas.
class CamaraController extends AutoDisposeNotifier<EstadoCamara> {
  static final claves = [EstadoEditor.original, ...AppFiltros.nombres.keys];
  static const intervalo = Duration(milliseconds: 1500);
  static const esperaSinGpu = Duration(seconds: 10);

  bool _enviando = false;
  bool _vivo = true;
  DateTime? _ultimoEnvio;

  @override
  EstadoCamara build() {
    _vivo = true;
    ref.onDispose(() => _vivo = false);
    final predeterminado = claves.indexOf(
      ref.watch(filtroPredeterminadoProvider),
    );
    return EstadoCamara(indice: predeterminado < 0 ? 0 : predeterminado);
  }

  void elegir(int indice) {
    if (indice == state.indice || indice < 0 || indice >= claves.length) return;
    state = state.copyWith(indice: indice);
  }

  /// La pantalla pregunta esto antes de convertir un fotograma, que es lo costoso.
  bool quiereFotograma([DateTime? ahora]) {
    if (_enviando) return false;
    final u = _ultimoEnvio;
    if (u == null) return true;
    final espera = state.gpu == EstadoGpu.noDisponible
        ? esperaSinGpu
        : intervalo;
    return (ahora ?? DateTime.now()).difference(u) >= espera;
  }

  /// Recibe un fotograma ya en JPEG pequeño y pide las vistas previas reales al GPU.
  Future<void> enviarFotograma(Uint8List jpeg) async {
    if (_enviando) return;
    _enviando = true;
    _ultimoEnvio = DateTime.now();
    state = state.copyWith(fotograma: jpeg);
    final cronometro = Stopwatch()..start();
    try {
      final previas = await ref
          .read(repositorioProvider)
          .vistasPrevias(jpeg, 'fotograma.jpg');
      if (!_vivo) return;
      // Mapa vacío = el backend aún no las genera (datos falsos o GPU sin el endpoint).
      state = previas.isEmpty
          ? state.copyWith(gpu: EstadoGpu.noDisponible)
          : state.copyWith(
              previasGpu: previas,
              gpu: EstadoGpu.enVivo,
              latenciaMs: cronometro.elapsedMilliseconds,
            );
    } on ErrorApi {
      // 502 gpu_fallo mientras Michael no tenga el endpoint, sin red, cola llena...
      // La cámara sigue igual con la aproximación; se reintenta más tarde.
      if (_vivo) state = state.copyWith(gpu: EstadoGpu.noDisponible);
    } finally {
      _enviando = false;
    }
  }
}

final camaraProvider =
    AutoDisposeNotifierProvider<CamaraController, EstadoCamara>(
      CamaraController.new,
    );
