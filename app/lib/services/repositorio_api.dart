import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../config/app_config.dart';
import '../models/actividad.dart';
import '../models/carrera.dart';
import '../models/comentario.dart';
import '../models/error_api.dart';
import '../models/estado_servidor.dart';
import '../models/estadisticas_usuario.dart';
import '../models/filtro.dart';
import '../models/destacada.dart';
import '../models/historia.dart';
import '../models/perfil.dart';
import '../models/procesamiento.dart';
import '../models/publicacion.dart';
import 'repositorio.dart';

/// Cliente de WebFlux (`http://<IP>:8080/api`). La URL y el token los pone el provider.
///
/// JORDY: cada método dice la ruta que espera. Las marcadas "(propuesta)" no están en el contrato
/// del REPARTO: si las nombras distinto, solo cambia la ruta aquí. El formato de cada JSON está
/// en el `fromJson` del modelo (lib/models).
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

  Future<dynamic> _get(String ruta, {Map<String, dynamic>? query}) => _llamar(
    () async => (await _dio.get<dynamic>(ruta, queryParameters: query)).data,
  );

  Future<Map<String, dynamic>> _getMapa(String ruta) async =>
      (await _get(ruta)) as Map<String, dynamic>;

  List<Map<String, dynamic>> _lista(dynamic datos) =>
      (datos as List).cast<Map<String, dynamic>>();

  // GET /salud
  @override
  Future<EstadoServidor> salud() => _llamar(() async {
    final reloj = Stopwatch()..start();
    // /salud responde 503 si la GPU no está: eso no es un error de conexión.
    final r = await _dio.get<dynamic>(
      '/salud',
      options: Options(validateStatus: (s) => s == 200 || s == 503),
    );
    reloj.stop();
    final datos = r.data is Map ? r.data as Map : const {};
    final gpu = datos['gpu'];
    return EstadoServidor(
      gpuDisponible: r.statusCode == 200,
      latencia: reloj.elapsed,
      nombreGpu: gpu is Map ? gpu['nombre'] as String? : null,
    );
  });

  // GET /filtros
  @override
  Future<List<Filtro>> filtros() async =>
      _lista(await _get('/filtros')).map(Filtro.fromJson).toList();

  // GET /carreras
  @override
  Future<List<Carrera>> carreras() async =>
      _lista(await _get('/carreras')).map(Carrera.fromJson).toList();

  // POST /vistas-previas (multipart `imagen`) → [{"filtro": "ups", "imagen_base64": "…"}]
  // Lo define Michael en el servicio GPU; WebFlux solo lo reenvía.
  @override
  Future<Map<String, Uint8List>> vistasPrevias(
    List<int> bytes,
    String nombreArchivo,
  ) => _llamar(() async {
    final r = await _dio.post<dynamic>(
      '/vistas-previas',
      data: FormData.fromMap({
        'imagen': MultipartFile.fromBytes(bytes, filename: nombreArchivo),
      }),
    );
    return {
      for (final v in _lista(r.data))
        v['filtro'] as String: base64Decode(v['imagen_base64'] as String),
    };
  });

  // POST /procesamientos (multipart: imagen, filtro, nivel) → Procesamiento
  @override
  Future<Procesamiento> procesar({
    required List<int> bytes,
    required String nombreArchivo,
    required String filtro,
    required String nivel,
  }) => _llamar(() async {
    final form = FormData.fromMap({
      'imagen': MultipartFile.fromBytes(bytes, filename: nombreArchivo),
      'filtro': filtro,
      'nivel': nivel,
    });
    final r = await _dio.post<Map<String, dynamic>>(
      '/procesamientos',
      data: form,
      options: Options(
        sendTimeout: AppConfig.tiempoProcesar,
        receiveTimeout: AppConfig.tiempoProcesar,
      ),
    );
    return Procesamiento.fromJson(r.data!);
  });

  // GET /procesamientos/{id}
  @override
  Future<Procesamiento> procesamiento(String id) async =>
      Procesamiento.fromJson(await _getMapa('/procesamientos/$id'));

  // GET /me/historial
  @override
  Future<List<Procesamiento>> historial() async =>
      _lista(await _get('/me/historial')).map(Procesamiento.fromJson).toList();

  // GET /me/estadisticas
  @override
  Future<EstadisticasUsuario> estadisticas() async =>
      EstadisticasUsuario.fromJson(await _getMapa('/me/estadisticas'));

  // POST /publicaciones {procesamiento_id, descripcion}
  @override
  Future<Publicacion> publicar({
    required String procesamientoId,
    required String descripcion,
  }) => _llamar(() async {
    final r = await _dio.post<Map<String, dynamic>>(
      '/publicaciones',
      data: {'procesamiento_id': procesamientoId, 'descripcion': descripcion},
    );
    return Publicacion.fromJson(r.data!);
  });

  // GET /feed?alcance=todos|sede|carrera&antes=<fecha ISO>
  @override
  Future<List<Publicacion>> feed({
    DateTime? antes,
    String alcance = 'todos',
  }) async => _lista(
    await _get(
      '/feed',
      query: {
        'alcance': alcance,
        if (antes != null) 'antes': antes.toUtc().toIso8601String(),
      },
    ),
  ).map(Publicacion.fromJson).toList();

  // GET /historias
  @override
  Future<List<GrupoHistorias>> historias() async =>
      _lista(await _get('/historias')).map(GrupoHistorias.fromJson).toList();

  // POST /historias {procesamiento_id}
  @override
  Future<Historia> crearHistoria(String procesamientoId) => _llamar(() async {
    final r = await _dio.post<Map<String, dynamic>>(
      '/historias',
      data: {'procesamiento_id': procesamientoId},
    );
    return Historia.fromJson(r.data!);
  });

  // POST /historias/{id}/vista
  @override
  Future<void> marcarVista(String historiaId) =>
      _llamar(() => _dio.post<void>('/historias/$historiaId/vista'));

  // DELETE /historias/{id}
  @override
  Future<void> borrarHistoria(String historiaId) =>
      _llamar(() => _dio.delete<void>('/historias/$historiaId'));

  // GET /destacadas?usuario=
  @override
  Future<List<Destacada>> destacadasDe(String usuarioId) async =>
      _lista(await _get('/destacadas', query: {'usuario': usuarioId}))
          .map(Destacada.fromJson)
          .toList();

  // GET /destacadas/archivo
  @override
  Future<List<Historia>> archivoHistorias() async =>
      _lista(await _get('/destacadas/archivo')).map(Historia.fromJson).toList();

  // POST /destacadas {titulo, historia_ids}
  @override
  Future<Destacada> crearDestacada(String titulo, List<String> historiaIds) => _llamar(() async {
        final r = await _dio.post<Map<String, dynamic>>(
          '/destacadas',
          data: {'titulo': titulo, 'historia_ids': historiaIds},
        );
        return Destacada.fromJson(r.data!);
      });

  // DELETE /destacadas/{id}
  @override
  Future<void> borrarDestacada(String id) => _llamar(() => _dio.delete<void>('/destacadas/$id'));

  // GET /historias/{id}/vistas
  @override
  Future<List<Perfil>> vistasDe(String historiaId) async => _lista(
    await _get('/historias/$historiaId/vistas'),
  ).map(Perfil.fromJson).toList();

  // GET /publicaciones/{id} (propuesta)
  @override
  Future<Publicacion> publicacion(String id) async =>
      Publicacion.fromJson(await _getMapa('/publicaciones/$id'));

  // GET /perfiles/{id}/publicaciones (propuesta)
  @override
  Future<List<Publicacion>> publicacionesDe(String usuarioId) async => _lista(
    await _get('/perfiles/$usuarioId/publicaciones'),
  ).map(Publicacion.fromJson).toList();

  // PATCH /publicaciones/{id} {descripcion}
  @override
  Future<void> editarDescripcion(String publicacionId, String descripcion) =>
      _llamar(
        () => _dio.patch<void>(
          '/publicaciones/$publicacionId',
          data: {'descripcion': descripcion},
        ),
      );

  // DELETE /publicaciones/{id} (el historial queda)
  @override
  Future<void> eliminarPublicacion(String publicacionId) =>
      _llamar(() => _dio.delete<void>('/publicaciones/$publicacionId'));

  // POST /publicaciones/{id}/like
  @override
  Future<void> darLike(String publicacionId) =>
      _llamar(() => _dio.post<void>('/publicaciones/$publicacionId/like'));

  // DELETE /publicaciones/{id}/like
  @override
  Future<void> quitarLike(String publicacionId) =>
      _llamar(() => _dio.delete<void>('/publicaciones/$publicacionId/like'));

  // GET /publicaciones/{id}/comentarios
  @override
  Future<List<Comentario>> comentarios(String publicacionId) async => _lista(
    await _get('/publicaciones/$publicacionId/comentarios'),
  ).map(Comentario.fromJson).toList();

  // POST /publicaciones/{id}/comentarios {texto}
  @override
  Future<Comentario> comentar(String publicacionId, String texto) =>
      _llamar(() async {
        final r = await _dio.post<Map<String, dynamic>>(
          '/publicaciones/$publicacionId/comentarios',
          data: {'texto': texto},
        );
        return Comentario.fromJson(r.data!);
      });

  // GET /perfiles/{id}
  @override
  Future<Perfil> perfil(String id) async =>
      Perfil.fromJson(await _getMapa('/perfiles/$id'));

  @override
  Future<List<Perfil>> buscarPerfiles(String q) async => _lista(
    await _get('/perfiles/buscar', query: {'q': q}),
  ).map(Perfil.fromJson).toList();

  @override
  Future<void> seguir(String id) =>
      _llamar(() => _dio.post<void>('/perfiles/$id/seguir'));

  @override
  Future<void> dejarDeSeguir(String id) =>
      _llamar(() => _dio.delete<void>('/perfiles/$id/seguir'));

  @override
  Future<List<Perfil>> seguidores(String id) async =>
      _lista(await _get('/perfiles/$id/seguidores')).map(Perfil.fromJson).toList();

  @override
  Future<List<Perfil>> seguidos(String id) async =>
      _lista(await _get('/perfiles/$id/seguidos')).map(Perfil.fromJson).toList();

  // PATCH /me/perfil (multipart: nombre, usuario, bio y `avatar` opcional) → Perfil
  @override
  Future<Perfil> editarPerfil({
    required String nombre,
    required String usuario,
    required String bio,
    String? carrera,
    String? sede,
    List<int>? avatar,
  }) => _llamar(() async {
    final form = FormData.fromMap({
      'nombre': nombre,
      'usuario': usuario,
      'bio': bio,
      'carrera': ?carrera,
      'sede': ?sede,
      'avatar': ?(avatar == null
          ? null
          : MultipartFile.fromBytes(avatar, filename: 'avatar.jpg')),
    });
    final r = await _dio.patch<Map<String, dynamic>>('/me/perfil', data: form);
    return Perfil.fromJson(r.data!);
  });

  // GET /me/actividad
  @override
  Future<List<Actividad>> actividad() async =>
      _lista(await _get('/me/actividad')).map(Actividad.fromJson).toList();

  // POST /reportes {publicacion_id | usuario_id, motivo}
  @override
  Future<void> reportar({
    String? publicacionId,
    String? usuarioId,
    required String motivo,
  }) => _llamar(
    () => _dio.post<void>(
      '/reportes',
      data: {
        'publicacion_id': ?publicacionId,
        'usuario_id': ?usuarioId,
        'motivo': motivo,
      },
    ),
  );

  // POST /bloqueos/{usuario}
  @override
  Future<void> bloquear(String usuarioId) =>
      _llamar(() => _dio.post<void>('/bloqueos/$usuarioId'));

  // DELETE /bloqueos/{usuario}
  @override
  Future<void> desbloquear(String usuarioId) =>
      _llamar(() => _dio.delete<void>('/bloqueos/$usuarioId'));

  // GET /me/bloqueos (propuesta) → [Perfil]
  @override
  Future<List<Perfil>> bloqueados() async =>
      _lista(await _get('/me/bloqueos')).map(Perfil.fromJson).toList();

  // DELETE /me
  @override
  Future<void> eliminarCuenta() => _llamar(() => _dio.delete<void>('/me'));

  /// Acepta URL absoluta (Storage) o relativa al backend.
  @override
  Future<Uint8List> descargarImagen(String url) => _llamar(() async {
    final r = await _dio.get<List<int>>(
      url,
      options: Options(responseType: ResponseType.bytes),
    );
    return Uint8List.fromList(r.data!);
  });
}
