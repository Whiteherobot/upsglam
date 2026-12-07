import 'perfil.dart';

enum TipoActividad {
  like,
  comentario,
  seguidor,
  procesamientoListo,
  procesamientoFallido,
}

/// Un aviso de la pestaña Actividad (`GET /me/actividad`).
class Actividad {
  const Actividad({
    required this.id,
    required this.tipo,
    required this.fecha,
    this.autor,
    this.texto,
    this.publicacionId,
    this.procesamientoId,
    this.urlMiniatura,
  });

  final String id;
  final TipoActividad tipo;
  final DateTime fecha;

  /// null en los avisos del sistema (procesamiento listo o fallido).
  final Perfil? autor;

  /// Texto del comentario o motivo del fallo.
  final String? texto;
  final String? publicacionId;
  final String? procesamientoId;
  final String? urlMiniatura;

  static TipoActividad _tipo(String? s) => switch (s) {
        'comentario' => TipoActividad.comentario,
        'seguidor' => TipoActividad.seguidor,
        'procesamiento_listo' => TipoActividad.procesamientoListo,
        'procesamiento_fallido' => TipoActividad.procesamientoFallido,
        _ => TipoActividad.like,
      };

  factory Actividad.fromJson(Map<String, dynamic> j) => Actividad(
        id: j['id'] as String,
        tipo: _tipo(j['tipo'] as String?),
        fecha: DateTime.parse(j['fecha'] as String),
        autor: j['autor'] is Map<String, dynamic>
            ? Perfil.fromJson(j['autor'] as Map<String, dynamic>)
            : null,
        texto: j['texto'] as String?,
        publicacionId: j['publicacion_id'] as String?,
        procesamientoId: j['procesamiento_id'] as String?,
        urlMiniatura: j['url_miniatura'] as String?,
      );
}
