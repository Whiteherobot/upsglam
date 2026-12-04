import 'perfil.dart';

class Publicacion {
  const Publicacion({
    required this.id,
    required this.autor,
    required this.procesamientoId,
    required this.urlImagen,
    required this.filtro,
    required this.descripcion,
    required this.creada,
    this.likes = 0,
    this.comentarios = 0,
    this.meGusta = false,
    this.kernelMs,
    this.gpuTotalMs,
    this.urlOriginal,
  });

  final String id;
  final Perfil autor;
  final String procesamientoId;
  final String urlImagen;
  final String filtro;
  final String descripcion;
  final DateTime creada;
  final int likes;
  final int comentarios;
  final bool meGusta;
  final double? kernelMs;
  final double? gpuTotalMs;
  final String? urlOriginal;

  Publicacion copyWith({String? descripcion, int? likes, int? comentarios, bool? meGusta}) =>
      Publicacion(
        id: id,
        autor: autor,
        procesamientoId: procesamientoId,
        urlImagen: urlImagen,
        filtro: filtro,
        descripcion: descripcion ?? this.descripcion,
        creada: creada,
        likes: likes ?? this.likes,
        comentarios: comentarios ?? this.comentarios,
        meGusta: meGusta ?? this.meGusta,
        kernelMs: kernelMs,
        gpuTotalMs: gpuTotalMs,
        urlOriginal: urlOriginal,
      );

  factory Publicacion.fromJson(Map<String, dynamic> j) => Publicacion(
        id: j['id'] as String,
        autor: Perfil.fromJson(j['autor'] as Map<String, dynamic>),
        procesamientoId: j['procesamiento_id'] as String,
        urlImagen: j['url_imagen'] as String,
        filtro: j['filtro'] as String? ?? '',
        descripcion: j['descripcion'] as String? ?? '',
        creada: DateTime.parse(j['creada'] as String),
        likes: (j['likes'] as num?)?.toInt() ?? 0,
        comentarios: (j['comentarios'] as num?)?.toInt() ?? 0,
        meGusta: j['me_gusta'] as bool? ?? false,
        kernelMs: (j['kernel_ms'] as num?)?.toDouble(),
        gpuTotalMs: (j['gpu_total_ms'] as num?)?.toDouble(),
        urlOriginal: j['url_original'] as String?,
      );
}
