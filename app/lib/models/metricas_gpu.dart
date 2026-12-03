/// Métricas que mide el servicio GPU con eventos CUDA (ver README, "Respuesta completada").
class MetricasGpu {
  const MetricasGpu({
    required this.bloque,
    required this.grid,
    required this.hilosTotales,
    required this.pixeles,
    this.h2dMs,
    this.kernelMs,
    this.d2hMs,
    this.gpuTotalMs,
    this.servicioMs,
  });

  final List<int> bloque;
  final List<int> grid;
  final int hilosTotales;
  final int pixeles;
  final double? h2dMs;
  final double? kernelMs;
  final double? d2hMs;

  /// null = "no disponible" (falló antes del kernel), como pide la guía.
  final double? gpuTotalMs;

  /// Tiempo total del servicio GPU (WebFlux lo guarda junto a las métricas).
  final double? servicioMs;

  factory MetricasGpu.fromJson(Map<String, dynamic> j) => MetricasGpu(
        bloque: (j['bloque'] as List).map((e) => (e as num).toInt()).toList(),
        grid: (j['grid'] as List).map((e) => (e as num).toInt()).toList(),
        hilosTotales: (j['hilos_totales'] as num).toInt(),
        pixeles: (j['pixeles'] as num?)?.toInt() ?? 0,
        h2dMs: (j['h2d_ms'] as num?)?.toDouble(),
        kernelMs: (j['kernel_ms'] as num?)?.toDouble(),
        d2hMs: (j['d2h_ms'] as num?)?.toDouble(),
        gpuTotalMs: (j['gpu_total_ms'] as num?)?.toDouble(),
        servicioMs: (j['servicio_ms'] as num?)?.toDouble(),
      );
}
