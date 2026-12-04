import 'perfil.dart';

class Historia {
  const Historia({
    required this.id,
    required this.procesamientoId,
    required this.urlImagen,
    required this.filtro,
    required this.creada,
    required this.expira,
    this.kernelMs,
    this.vista = false,
    this.vistas = 0,
  });

  final String id;
  final String procesamientoId;
  final String urlImagen;
  final String filtro;
  final double? kernelMs;
  final DateTime creada;
  final DateTime expira;
  final bool vista;
  final int vistas;

  Historia copyWith({bool? vista, int? vistas}) => Historia(
        id: id,
        procesamientoId: procesamientoId,
        urlImagen: urlImagen,
        filtro: filtro,
        kernelMs: kernelMs,
        creada: creada,
        expira: expira,
        vista: vista ?? this.vista,
        vistas: vistas ?? this.vistas,
      );

  factory Historia.fromJson(Map<String, dynamic> j) => Historia(
        id: j['id'] as String,
        procesamientoId: j['procesamiento_id'] as String,
        urlImagen: j['url_imagen'] as String,
        filtro: j['filtro'] as String? ?? '',
        kernelMs: (j['kernel_ms'] as num?)?.toDouble(),
        creada: DateTime.parse(j['creada'] as String),
        expira: DateTime.parse(j['expira'] as String),
        vista: j['vista'] as bool? ?? false,
        vistas: (j['vistas'] as num?)?.toInt() ?? 0,
      );
}

class GrupoHistorias {
  const GrupoHistorias({
    required this.autor,
    required this.todasVistas,
    required this.historias,
  });

  final Perfil autor;
  final bool todasVistas;
  final List<Historia> historias;

  factory GrupoHistorias.fromJson(Map<String, dynamic> j) => GrupoHistorias(
        autor: Perfil.fromJson(j['autor'] as Map<String, dynamic>),
        todasVistas: j['todas_vistas'] as bool? ?? false,
        historias: (j['historias'] as List<dynamic>? ?? const [])
            .map((h) => Historia.fromJson(h as Map<String, dynamic>))
            .toList(),
      );
}
