/// Respuesta de `GET /salud`, para el botón "Probar" de Configuración.
class EstadoServidor {
  const EstadoServidor({required this.gpuDisponible, required this.latencia, this.nombreGpu});

  final bool gpuDisponible;
  final Duration latencia;
  final String? nombreGpu;
}
