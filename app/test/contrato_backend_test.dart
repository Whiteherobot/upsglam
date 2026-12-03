import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:upsglam/models/error_api.dart';
import 'package:upsglam/services/repositorio_api.dart';

/// Respuestas tal como las documenta backend/API.md (rama backend/base de Jordy).
const _perfil = {
  'id': 'u-1', 'usuario': 'ana', 'nombre': 'Ana', 'bio': '', 'avatar_url': null, 'publicaciones': 4
};
const _procesamiento = {
  'id': 'p-1', 'filtro': 'ups', 'nivel': 'alto', 'estado': 'completada', 'ancho': 1400, 'alto': 741,
  'creado': '2026-12-01T19:55:44Z',
  'url_resultado':
      'https://x.supabase.co/storage/v1/object/public/resultados/u-1/p-1',
  'metricas_gpu': {
    'bloque': [16, 16, 1], 'grid': [88, 47, 1], 'hilos_por_bloque': 256, 'hilos_totales': 1058816,
    'pixeles': 1037400, 'h2d_ms': 0.97, 'kernel_ms': 0.04, 'd2h_ms': 0.64, 'gpu_total_ms': 1.65,
    'servicio_ms': 28.1
  },
  'error': null
};
final _publicacion = {
  'id': 'pub-1', 'autor': _perfil, 'procesamiento_id': 'p-1', 'url_imagen': 'https://x/img.jpg',
  'filtro': 'ups', 'descripcion': 'hola', 'creada': '2026-12-01T20:00:00Z', 'likes': 3,
  'comentarios': 1, 'me_gusta': true
};

class _Servidor implements HttpClientAdapter {
  final pedidos = <RequestOptions>[];
  late ResponseBody Function(RequestOptions) responder;

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? cuerpo, Future<void>? cancel) async {
    pedidos.add(o);
    return responder(o);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Object cuerpo, {int status = 200, Map<String, List<String>> extra = const {}}) =>
    ResponseBody.fromString(jsonEncode(cuerpo), status, headers: {
      Headers.contentTypeHeader: ['application/json'],
      ...extra,
    });

void main() {
  late _Servidor srv;
  late RepositorioApi repo;
  setUp(() {
    srv = _Servidor();
    final dio = Dio(BaseOptions(baseUrl: 'http://192.168.1.50:8080/api'))..httpClientAdapter = srv;
    repo = RepositorioApi(dio);
  });

  test('POST /procesamientos: multipart y métricas con servicio_ms', () async {
    srv.responder = (_) => _json(_procesamiento);
    final p = await repo.procesar(bytes: [1, 2], nombreArchivo: 'f.jpg', filtro: 'ups', nivel: 'alto');
    final o = srv.pedidos.single;
    expect(o.method, 'POST');
    expect(o.uri.toString(), 'http://192.168.1.50:8080/api/procesamientos');
    final form = o.data as FormData;
    expect(form.fields.map((f) => f.key), containsAll(['filtro', 'nivel']));
    expect(form.files.single.key, 'imagen');
    expect(o.receiveTimeout, const Duration(seconds: 60));
    expect(p.metricas!.grid, [88, 47, 1]);
    expect(p.metricas!.servicioMs, 28.1);
    expect(p.urlResultado, contains('/resultados/'));
  });

  test('GET /feed y paginación con ?antes', () async {
    srv.responder = (_) => _json([_publicacion]);
    final pubs = await repo.feed();
    expect(pubs.single.autor.usuario, 'ana');
    expect(pubs.single.meGusta, isTrue);
    await repo.feed(antes: DateTime.utc(2026, 12, 1, 20));
    expect(srv.pedidos.last.uri.queryParameters['antes'], '2026-12-01T20:00:00.000Z');
  });

  test('comentarios, perfil e historial', () async {
    srv.responder = (o) => switch (o.path) {
          '/publicaciones/pub-1/comentarios' => _json([
              {'id': 'c-1', 'publicacion_id': 'pub-1', 'autor': _perfil, 'texto': 'hola',
               'creado': '2026-12-01T20:01:00Z'}
            ]),
          '/perfiles/u-1' => _json(_perfil),
          _ => _json([_procesamiento]),
        };
    expect((await repo.comentarios('pub-1')).single.texto, 'hola');
    final perfil = await repo.perfil('u-1');
    expect(perfil.publicaciones, 4);
    expect(perfil.bloqueado, isFalse); // el backend aún no manda este campo
    expect((await repo.historial()).single.publicado, isFalse);
  });

  test('POST /publicaciones responde 201 con la publicación', () async {
    srv.responder = (_) => _json(_publicacion, status: 201);
    final p = await repo.publicar(procesamientoId: 'p-1', descripcion: 'hola');
    expect(p.id, 'pub-1');
    expect(srv.pedidos.single.data, {'procesamiento_id': 'p-1', 'descripcion': 'hola'});
  });

  group('errores del backend', () {
    Future<ErrorApi> fallo(int status, Map<String, dynamic> cuerpo,
        {Map<String, List<String>> extra = const {}}) async {
      srv.responder = (_) => _json(cuerpo, status: status, extra: extra);
      try {
        await repo.feed();
      } on ErrorApi catch (e) {
        return e;
      }
      fail('debía fallar');
    }

    test('401 sesion_expirada', () async {
      expect((await fallo(401, {'error': 'sesion_expirada', 'mensaje': '…'})).tipo,
          TipoError.sesionExpirada);
    });
    test('504 tiempo_agotado', () async {
      expect((await fallo(504, {'error': 'tiempo_agotado'})).tipo, TipoError.tiempoAgotado);
    });
    test('503 cola_llena reenviado con Retry-After', () async {
      final e = await fallo(503, {'error': 'cola_llena'}, extra: {'retry-after': ['2']});
      expect(e.tipo, TipoError.colaLlena);
      expect(e.reintentarEn, const Duration(seconds: 2));
    });
    test('503 gpu_no_disponible se muestra como sin GPU', () async {
      expect((await fallo(503, {'error': 'gpu_no_disponible'})).tipo, TipoError.sinGpu);
    });
    test('413 imagen_muy_grande trae max_lado', () async {
      final e = await fallo(413, {'error': 'imagen_muy_grande', 'max_lado': 4096});
      expect(e.tipo, TipoError.imagenMuyGrande);
      expect(e.maxLado, 4096);
    });
    test('409 ya_publicada y 403 no_permitido', () async {
      expect((await fallo(409, {'error': 'ya_publicada'})).tipo, TipoError.conflicto);
      expect((await fallo(403, {'error': 'no_permitido'})).tipo, TipoError.noPermitido);
    });
    test('ruta que no existe (404 peticion_invalida) es "no encontrado"', () async {
      expect((await fallo(404, {'error': 'peticion_invalida'})).tipo, TipoError.noEncontrado);
    });
    test('502 gpu_fallo se puede reintentar', () async {
      final e = await fallo(502, {'error': 'gpu_fallo'});
      expect(e.tipo, TipoError.desconocido);
      expect(e.sePuedeReintentar, isTrue);
    });
  });

  test('GET /salud: 503 con la base de datos caída no es error de red', () async {
    srv.responder = (_) => _json({'error': 'base_de_datos_no_disponible'}, status: 503);
    final s = await repo.salud();
    expect(s.gpuDisponible, isFalse);
  });
}
