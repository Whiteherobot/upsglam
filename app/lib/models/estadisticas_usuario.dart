class EstadisticasUsuario {
  const EstadisticasUsuario({
    required this.procesadas,
    required this.publicadas,
    required this.kernelMsTotal,
    required this.gpuTotalMsTotal,
    required this.filtroFavorito,
    required this.likesRecibidos,
  });

  final int procesadas;
  final int publicadas;
  final double kernelMsTotal;
  final double gpuTotalMsTotal;
  final String? filtroFavorito;
  final int likesRecibidos;

  factory EstadisticasUsuario.fromJson(Map<String, dynamic> json) =>
      EstadisticasUsuario(
        procesadas: (json['procesadas'] as num).toInt(),
        publicadas: (json['publicadas'] as num).toInt(),
        kernelMsTotal: (json['kernel_ms_total'] as num).toDouble(),
        gpuTotalMsTotal: (json['gpu_total_ms_total'] as num).toDouble(),
        filtroFavorito: json['filtro_favorito'] as String?,
        likesRecibidos: (json['likes_recibidos'] as num).toInt(),
      );
}
