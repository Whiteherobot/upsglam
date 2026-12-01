import 'metricas_gpu.dart';

enum EstadoProcesamiento { enCola, procesando, completada, fallida }

/// Una foto procesada en la GPU. Es el historial: publicar o borrar la publicación no lo toca.
class Procesamiento {
  const Procesamiento({
    required this.id,
    required this.filtro,
    required this.nivel,
    required this.estado,
    required this.creado,
    this.ancho,
    this.alto,
    this.urlResultado,
    this.metricas,
    this.error,
  });

  final String id;
  final String filtro;
  final String nivel;
  final EstadoProcesamiento estado;
  final DateTime creado;
  final int? ancho;
  final int? alto;
  final String? urlResultado;
  final MetricasGpu? metricas;
  final String? error;

  static EstadoProcesamiento _estado(String? s) => switch (s) {
        'en_cola' => EstadoProcesamiento.enCola,
        'procesando' => EstadoProcesamiento.procesando,
        'fallida' => EstadoProcesamiento.fallida,
        _ => EstadoProcesamiento.completada,
      };

  factory Procesamiento.fromJson(Map<String, dynamic> j) => Procesamiento(
        id: j['id'] as String,
        filtro: j['filtro'] as String,
        nivel: j['nivel'] as String? ?? 'medio',
        estado: _estado(j['estado'] as String?),
        creado: DateTime.tryParse(j['creado'] as String? ?? j['creada'] as String? ?? '') ??
            DateTime.now(),
        ancho: (j['ancho'] as num?)?.toInt(),
        alto: (j['alto'] as num?)?.toInt(),
        urlResultado: j['url_resultado'] as String?,
        metricas: j['metricas_gpu'] is Map<String, dynamic>
            ? MetricasGpu.fromJson(j['metricas_gpu'] as Map<String, dynamic>)
            : null,
        error: j['error'] as String?,
      );
}
