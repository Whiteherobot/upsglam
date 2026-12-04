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
  @override
  EstadoEditor build() => const EstadoEditor();

  void reiniciar() => state = const EstadoEditor();

  void elegirFoto(Uint8List bytes, String nombre) {
    final filtro = ref.read(filtroPredeterminadoProvider);
    state = EstadoEditor(
      foto: bytes,
      nombreArchivo: nombre,
      filtro: filtro,
      fase: FaseEditor.sinAplicar,
    );
  }

  /// Elegir filtro o nivel no envía nada: hace falta tocar "Aplicar" (corrección de la v3).
  void elegirFiltro(String clave) {
    if (state.aplicando || clave == state.filtro) return;
    state = state.copyWith(
      filtro: clave,
      fase: clave == EstadoEditor.original
          ? FaseEditor.original
          : FaseEditor.sinAplicar,
      limpiarResultado: true,
      verOriginal: false,
    );
  }

  void elegirNivel(String nivel) {
    if (state.aplicando || nivel == state.nivel) return;
    state = state.copyWith(
      nivel: nivel,
      fase: state.filtro == EstadoEditor.original
          ? FaseEditor.original
          : FaseEditor.sinAplicar,
      limpiarResultado: true,
    );
  }

  void verOriginal(bool v) => state = state.copyWith(verOriginal: v);

  /// Envía a la GPU. Si ya hay una en curso no hace nada: sin doble envío.
  Future<void> aplicar() async {
    final foto = state.foto;
    if (foto == null || !state.puedeAplicar) return;
    state = state.copyWith(fase: FaseEditor.aplicando);
    try {
      final r = await ref
          .read(repositorioProvider)
          .procesar(
            bytes: foto,
            nombreArchivo: state.nombreArchivo,
            filtro: state.filtro,
            nivel: state.nivel,
          );
      if (r.estado == EstadoProcesamiento.fallida) {
        throw ErrorApi(TipoError.desconocido, mensaje: r.error);
      }
      state = state.copyWith(fase: FaseEditor.listo, resultado: r);
    } on ErrorApi catch (e) {
      state = state.copyWith(fase: FaseEditor.error, error: e);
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
