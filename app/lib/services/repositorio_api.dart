import 'package:dio/dio.dart';

import '../models/comentario.dart';
import '../models/error_api.dart';
import '../models/estado_servidor.dart';
import '../models/filtro.dart';
import '../models/perfil.dart';
import '../models/procesamiento.dart';
import '../models/publicacion.dart';
import 'repositorio.dart';

/// Cliente de WebFlux (`http://<IP>:8080/api`). La URL y el token los pone el provider.
class RepositorioApi implements Repositorio {
  RepositorioApi(this._dio);
  final Dio _dio;

  Future<T> _llamar<T>(Future<T> Function() f) async {
    try {
      return await f();
    } on DioException catch (e) {
      throw ErrorApi.desdeDio(e);
    }
  }

  Future<dynamic> _get(String ruta, {Map<String, dynamic>? query}) =>
      _llamar(() async => (await _dio.get<dynamic>(ruta, queryParameters: query)).data);

  List<Map<String, dynamic>> _lista(dynamic datos) =>
      (datos as List).cast<Map<String, dynamic>>();

  @override
  Future<EstadoServidor> salud() => _llamar(() async {
        final reloj = Stopwatch()..start();
        // /salud responde 503 si la GPU no está: eso no es un error de conexión.
        final r = await _dio.get<dynamic>('/salud',
            options: Options(validateStatus: (s) => s == 200 || s == 503));
        reloj.stop();
        final datos = r.data is Map ? r.data as Map : const {};
        final gpu = datos['gpu'];
        return EstadoServidor(
          gpuDisponible: r.statusCode == 200,
          latencia: reloj.elapsed,
          nombreGpu: gpu is Map ? gpu['nombre'] as String? : null,
        );
      });

  @override
  Future<List<Filtro>> filtros() async =>
      _lista(await _get('/filtros')).map(Filtro.fromJson).toList();

  @override
  Future<Procesamiento> procesar({
    required List<int> bytes,
    required String nombreArchivo,
    required String filtro,
    required String nivel,
  }) =>
      _llamar(() async {
        final form = FormData.fromMap({
          'imagen': MultipartFile.fromBytes(bytes, filename: nombreArchivo),
          'filtro': filtro,
          'nivel': nivel,
        });
        final r = await _dio.post<Map<String, dynamic>>('/procesamientos', data: form);
        return Procesamiento.fromJson(r.data!);
      });

  @override
  Future<Procesamiento> procesamiento(String id) async =>
      Procesamiento.fromJson(await _get('/procesamientos/$id') as Map<String, dynamic>);

  @override
  Future<List<Procesamiento>> historial() async =>
      _lista(await _get('/me/historial')).map(Procesamiento.fromJson).toList();

  @override
  Future<Publicacion> publicar({required String procesamientoId, required String descripcion}) =>
      _llamar(() async {
        final r = await _dio.post<Map<String, dynamic>>('/publicaciones',
            data: {'procesamiento_id': procesamientoId, 'descripcion': descripcion});
        return Publicacion.fromJson(r.data!);
      });

  @override
  Future<List<Publicacion>> feed({DateTime? antes}) async => _lista(await _get('/feed',
          query: antes == null ? null : {'antes': antes.toUtc().toIso8601String()}))
      .map(Publicacion.fromJson)
      .toList();

  @override
  Future<void> editarDescripcion(String publicacionId, String descripcion) => _llamar(
      () => _dio.patch<void>('/publicaciones/$publicacionId', data: {'descripcion': descripcion}));

  @override
  Future<void> eliminarPublicacion(String publicacionId) =>
      _llamar(() => _dio.delete<void>('/publicaciones/$publicacionId'));

  @override
  Future<void> darLike(String publicacionId) =>
      _llamar(() => _dio.post<void>('/publicaciones/$publicacionId/like'));

  @override
  Future<void> quitarLike(String publicacionId) =>
      _llamar(() => _dio.delete<void>('/publicaciones/$publicacionId/like'));

  @override
  Future<List<Comentario>> comentarios(String publicacionId) async =>
      _lista(await _get('/publicaciones/$publicacionId/comentarios'))
          .map(Comentario.fromJson)
          .toList();

  @override
  Future<Comentario> comentar(String publicacionId, String texto) => _llamar(() async {
        final r = await _dio.post<Map<String, dynamic>>(
            '/publicaciones/$publicacionId/comentarios',
            data: {'texto': texto});
        return Comentario.fromJson(r.data!);
      });

  @override
  Future<Perfil> perfil(String id) async =>
      Perfil.fromJson(await _get('/perfiles/$id') as Map<String, dynamic>);
}
