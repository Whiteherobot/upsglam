import 'perfil.dart';

class Comentario {
  const Comentario({
    required this.id,
    required this.publicacionId,
    required this.autor,
    required this.texto,
    required this.creado,
  });

  final String id;
  final String publicacionId;
  final Perfil autor;
  final String texto;
  final DateTime creado;

  factory Comentario.fromJson(Map<String, dynamic> j) => Comentario(
        id: j['id'] as String,
        publicacionId: j['publicacion_id'] as String,
        autor: Perfil.fromJson(j['autor'] as Map<String, dynamic>),
        texto: j['texto'] as String,
        creado: DateTime.parse(j['creado'] as String),
      );
}
