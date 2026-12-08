import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import '../models/error_api.dart';
import '../models/procesamiento.dart';
import '../providers/app_providers.dart';
import '../utils/imagenes.dart';

enum FaseEditor { sinFoto, original, sinAplicar, aplicando, listo, error }

/// Estado del flujo Nueva publicación → Filtros → Compartir (pantallas 3, 4 y 5).
class EstadoEditor {
  const EstadoEditor({
    this.foto,
    this.nombreArchivo = 'foto.jpg',
    this.filtro = original,
    this.nivel = 'medio',
    this.fase = FaseEditor.sinFoto,
    this.resultado,
    this.error,
    this.verOriginal = false,
  });

  static const original = 'original';

  final Uint8List? foto;
  final String nombreArchivo;
  final String filtro;
  final String nivel;
  final FaseEditor fase;
  final Procesamiento? resultado;
  final ErrorApi? error;

  /// Mantener presionado / botón "Ver original" para comparar.
  final bool verOriginal;

  bool get aplicando => fase == FaseEditor.aplicando;
  bool get puedeAplicar =>
      fase == FaseEditor.sinAplicar || fase == FaseEditor.error;
  bool get puedeSeguir => fase == FaseEditor.listo && resultado != null;

  EstadoEditor copyWith({
    Uint8List? foto,
    String? nombreArchivo,
    String? filtro,
    String? nivel,
    FaseEditor? fase,
    Procesamiento? resultado,
    ErrorApi? error,
    bool? verOriginal,
    bool limpiarResultado = false,
  }) => EstadoEditor(
    foto: foto ?? this.foto,
    nombreArchivo: nombreArchivo ?? this.nombreArchivo,
    filtro: filtro ?? this.filtro,
    nivel: nivel ?? this.nivel,
    fase: fase ?? this.fase,
    resultado: limpiarResultado ? null : (resultado ?? this.resultado),
    error: fase == FaseEditor.error ? (error ?? this.error) : null,
    verOriginal: verOriginal ?? this.verOriginal,
  );
}

class EditorController extends Notifier<EstadoEditor> {
  /// Resultados ya procesados de esta foto por "filtro|nivel": volver a un filtro es instantáneo
  /// y no crea otro procesamiento.
  final _hechos = <String, Procesamiento>{};
  Timer? _espera;
  int _turno = 0;
  String? _claveEnCurso;

  @override
  EstadoEditor build() {
    ref.onDispose(() => _espera?.cancel());
    return const EstadoEditor();
  }

  void _olvidar() {
    _espera?.cancel();
    _hechos.clear();
    _turno++;
    _claveEnCurso = null;
  }

  void reiniciar() {
    _olvidar();
    state = const EstadoEditor();
  }

  /// No envía nada todavía: la galería permite ir eligiendo fotos sin gastar GPU.
  /// La pantalla de filtros aplica el filtro al abrirse.
  void elegirFoto(Uint8List bytes, String nombre) {
    _olvidar();
    final filtro = ref.read(filtroPredeterminadoProvider);
    state = EstadoEditor(
      foto: bytes,
      nombreArchivo: nombre,
      filtro: filtro,
      fase: FaseEditor.sinAplicar,
    );
  }

  /// Como la ruleta de la cámara en vivo: elegir filtro o nivel lo aplica solo (tras una pausa
  /// corta, por si se está pasando rápido). Si llega otro antes de terminar, gana el último.
  void elegirFiltro(String clave) {
    if (clave == state.filtro) return;
    state = state.copyWith(filtro: clave, limpiarResultado: true, verOriginal: false);
    _alCambiar();
  }

  void elegirNivel(String nivel) {
    if (nivel == state.nivel) return;
    state = state.copyWith(nivel: nivel, limpiarResultado: true);
    _alCambiar();
  }

  String get _clave => '${state.filtro}|${state.nivel}';

  void _alCambiar() {
    _espera?.cancel();
    if (state.filtro == EstadoEditor.original) {
      _turno++;
      state = state.copyWith(fase: FaseEditor.original);
      return;
    }
    final hecho = _hechos[_clave];
    if (hecho != null) {
      _turno++;
      state = state.copyWith(fase: FaseEditor.listo, resultado: hecho);
      return;
    }
    state = state.copyWith(fase: FaseEditor.sinAplicar);
    _espera = Timer(const Duration(milliseconds: 300), aplicar);
  }

  void verOriginal(bool v) => state = state.copyWith(verOriginal: v);

  /// Envía a la GPU el filtro y nivel actuales. Mismo filtro ya en curso o ya hecho: no reenvía.
  Future<void> aplicar() async {
    _espera?.cancel();
    final foto = state.foto;
    if (foto == null || state.filtro == EstadoEditor.original) return;
    final clave = _clave;
    final hecho = _hechos[clave];
    if (hecho != null) {
      state = state.copyWith(fase: FaseEditor.listo, resultado: hecho);
      return;
    }
    if (state.aplicando && _claveEnCurso == clave) return; // sin doble envío
    final turno = ++_turno;
    _claveEnCurso = clave;
    final filtro = state.filtro, nivel = state.nivel;
    state = state.copyWith(fase: FaseEditor.aplicando);
    try {
      final r = await ref.read(repositorioProvider).procesar(
            bytes: foto,
            nombreArchivo: state.nombreArchivo,
            filtro: filtro,
            nivel: nivel,
          );
      if (r.estado == EstadoProcesamiento.fallida) {
        throw ErrorApi(TipoError.desconocido, mensaje: r.error);
      }
      if (!identical(state.foto, foto)) return; // cambiaron la foto mientras tanto
      _hechos[clave] = r;
      if (turno == _turno) state = state.copyWith(fase: FaseEditor.listo, resultado: r);
    } on ErrorApi catch (e) {
      if (turno == _turno) state = state.copyWith(fase: FaseEditor.error, error: e);
    } finally {
      if (turno == _turno) _claveEnCurso = null;
    }
  }

  /// Respuesta al 413 con max_lado: reduce en el teléfono y vuelve a enviar.
  Future<void> reducirYAplicar() async {
    final foto = state.foto;
    if (foto == null || state.aplicando) return;
    final lado = state.error?.maxLado ?? AppConfig.maxLado;
    state = state.copyWith(fase: FaseEditor.aplicando);
    final reducida = await reducirFoto(foto, lado);
    state = state.copyWith(
      foto: reducida,
      nombreArchivo: 'foto.jpg',
      fase: FaseEditor.sinAplicar,
    );
    await aplicar();
  }
}

final editorProvider = NotifierProvider<EditorController, EstadoEditor>(
  EditorController.new,
);

/// Miniaturas reales de la GPU para el carrusel; si fallan, el carrusel usa la aproximación local.
final vistasPreviasProvider =
    FutureProvider.autoDispose<Map<String, Uint8List>>((ref) async {
      final foto = ref.watch(editorProvider.select((e) => e.foto));
      if (foto == null) return const {};
      try {
        return await ref
            .read(repositorioProvider)
            .vistasPrevias(foto, 'foto.jpg');
      } on ErrorApi {
        return const {};
      }
    });
