import 'historia.dart';

/// Historias destacadas del perfil, como en Instagram: quedan fijas aunque la historia venza.
class Destacada {
  const Destacada({required this.id, required this.titulo, required this.historias});

  final String id;
  final String titulo;
  final List<Historia> historias;

  String? get portada => historias.isEmpty ? null : historias.first.urlImagen;

  factory Destacada.fromJson(Map<String, dynamic> j) => Destacada(
        id: j['id'] as String,
        titulo: j['titulo'] as String,
        historias: [
          for (final h in (j['historias'] as List? ?? const []))
            Historia.fromJson(h as Map<String, dynamic>),
        ],
      );
}
