import 'package:flutter_test/flutter_test.dart';
import 'package:upsglam/models/error_api.dart';

/// Cuerpos reales del servicio GPU (README) y lo que WebFlux debe reenviar igual.
void main() {
  test('413 imagen_muy_grande trae max_lado para ofrecer reducir', () {
    final e = ErrorApi.desdeRespuesta(413, {
      'error': 'imagen_muy_grande',
      'mensaje': 'La imagen mide 6000x4000; el máximo es 4096 px por lado.',
      'max_lado': 4096,
    });
    expect(e.tipo, TipoError.imagenMuyGrande);
    expect(e.maxLado, 4096);
    expect(e.detalle, 'HTTP 413 · imagen_muy_grande');
  });

  test('503 cola_llena con Retry-After se puede reintentar', () {
    final e = ErrorApi.desdeRespuesta(503, {'error': 'cola_llena', 'mensaje': 'ocupada'},
        retryAfter: '2');
    expect(e.tipo, TipoError.colaLlena);
    expect(e.reintentarEn, const Duration(seconds: 2));
    expect(e.sePuedeReintentar, isTrue);
  });

  test('503 sin_gpu no se confunde con cola llena', () {
    expect(ErrorApi.desdeRespuesta(503, {'error': 'sin_gpu'}).tipo, TipoError.sinGpu);
  });

  test('422 de parámetros y 415 de formato', () {
    expect(ErrorApi.desdeRespuesta(422, {'error': 'nivel_no_permitido'}).tipo,
        TipoError.parametroNoPermitido);
    expect(ErrorApi.desdeRespuesta(415, {'error': 'no_es_imagen'}).tipo,
        TipoError.formatoNoSoportado);
    expect(ErrorApi.desdeRespuesta(400, null).tipo, TipoError.parametroNoPermitido);
  });

  test('401 siempre es sesión expirada aunque no traiga cuerpo', () {
    final e = ErrorApi.desdeRespuesta(401, 'Unauthorized');
    expect(e.tipo, TipoError.sesionExpirada);
    expect(e.sePuedeReintentar, isFalse);
  });

  test('código desconocido cae en desconocido sin romperse', () {
    expect(ErrorApi.desdeRespuesta(500, {'error': 'otra_cosa'}).tipo, TipoError.desconocido);
  });
}
