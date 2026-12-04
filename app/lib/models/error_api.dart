import 'package:dio/dio.dart';

/// Tipos de error que la UI sabe mostrar. Salen del campo `error` del cuerpo
/// (`{"error": "<codigo>", "mensaje": "…"}`) o, si no hay cuerpo, del HTTP y de Dio.
enum TipoError {
  sesionExpirada,
  sinRed,
  tiempoAgotado,
  imagenMuyGrande,
  archivoMuyGrande,
  formatoNoSoportado,
  parametroNoPermitido,
  colaLlena,
  sinGpu,
  noEncontrado,
  noPermitido,
  conflicto,
  desconocido,
}

class ErrorApi implements Exception {
  const ErrorApi(
    this.tipo, {
    this.mensaje,
    this.codigoHttp,
    this.codigo,
    this.maxLado,
    this.reintentarEn,
  });

  final TipoError tipo;

  /// Mensaje del servidor; la UI muestra el suyo y este solo como detalle.
  final String? mensaje;
  final int? codigoHttp;
  final String? codigo;

  /// Llega con 413 `imagen_muy_grande` para ofrecer reducir la foto.
  final int? maxLado;

  /// Cabecera Retry-After del 503 `cola_llena`.
  final Duration? reintentarEn;

  bool get sePuedeReintentar => switch (tipo) {
        TipoError.sinRed ||
        TipoError.tiempoAgotado ||
        TipoError.colaLlena ||
        TipoError.sinGpu ||
        TipoError.desconocido =>
          true,
        _ => false,
      };

  /// Código corto para mostrar en la tarjeta de error (p. ej. "HTTP 503 · cola_llena").
  String? get detalle {
    final partes = [
      if (codigoHttp != null) 'HTTP $codigoHttp',
      ?codigo,
    ];
    return partes.isEmpty ? null : partes.join(' · ');
  }

  static const _porCodigo = {
    'imagen_muy_grande': TipoError.imagenMuyGrande,
    'archivo_muy_grande': TipoError.archivoMuyGrande,
    'no_es_imagen': TipoError.formatoNoSoportado,
    'formato_no_soportado': TipoError.formatoNoSoportado,
    'filtro_no_permitido': TipoError.parametroNoPermitido,
    'nivel_no_permitido': TipoError.parametroNoPermitido,
    'imagen_muy_chica': TipoError.parametroNoPermitido,
    'imagen_vacia': TipoError.parametroNoPermitido,
    'cola_llena': TipoError.colaLlena,
    'sin_gpu': TipoError.sinGpu,
    'no_encontrada': TipoError.noEncontrado,
    // Códigos propios de WebFlux (backend/API.md)
    'sesion_expirada': TipoError.sesionExpirada,
    'datos_invalidos': TipoError.parametroNoPermitido,
    'no_permitido': TipoError.noPermitido,
    'ya_publicada': TipoError.conflicto,
    'no_terminada': TipoError.conflicto,
    'tiempo_agotado': TipoError.tiempoAgotado,
    'gpu_no_disponible': TipoError.sinGpu,
    // peticion_invalida no va aquí: Spring la usa también para rutas que no existen (404).
  };

  factory ErrorApi.desdeDio(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const ErrorApi(TipoError.tiempoAgotado);
      case DioExceptionType.connectionError:
        return const ErrorApi(TipoError.sinRed);
      default:
        break;
    }
    final r = e.response;
    if (r == null) return ErrorApi(TipoError.sinRed, mensaje: e.message);
    return ErrorApi.desdeRespuesta(r.statusCode ?? 0, r.data,
        retryAfter: r.headers.value('retry-after'));
  }

  factory ErrorApi.desdeRespuesta(int status, Object? cuerpo, {String? retryAfter}) {
    final datos = cuerpo is Map ? cuerpo : const {};
    final codigo = datos['error'] as String?;
    final mensaje = datos['mensaje'] as String?;
    TipoError tipo = _porCodigo[codigo] ??
        switch (status) {
          401 => TipoError.sesionExpirada,
          403 => TipoError.noPermitido,
          404 => TipoError.noEncontrado,
          409 => TipoError.conflicto,
          504 => TipoError.tiempoAgotado,
          413 => TipoError.archivoMuyGrande,
          415 => TipoError.formatoNoSoportado,
          400 || 422 => TipoError.parametroNoPermitido,
          _ => TipoError.desconocido,
        };
    if (status == 401) tipo = TipoError.sesionExpirada;
    final segundos = int.tryParse(retryAfter ?? '');
    return ErrorApi(
      tipo,
      mensaje: mensaje,
      codigoHttp: status,
      codigo: codigo,
      maxLado: (datos['max_lado'] as num?)?.toInt(),
      reintentarEn: segundos == null ? null : Duration(seconds: segundos),
    );
  }

  @override
  String toString() => 'ErrorApi($tipo, ${detalle ?? ''}, $mensaje)';
}
