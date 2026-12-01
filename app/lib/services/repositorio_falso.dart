import 'dart:math';

import '../config/app_config.dart';
import '../models/comentario.dart';
import '../models/error_api.dart';
import '../models/estado_servidor.dart';
import '../models/filtro.dart';
import '../models/metricas_gpu.dart';
import '../models/perfil.dart';
import '../models/procesamiento.dart';
import '../models/publicacion.dart';
import 'repositorio.dart';

/// Datos en memoria con la misma forma que el contrato de WebFlux.
/// `latencia` en cero para las pruebas; `fallarCon` fuerza un error para ver los estados.
class RepositorioFalso implements Repositorio {
  RepositorioFalso({this.latencia = const Duration(milliseconds: 350), this.fallarCon});

  final Duration latencia;
  TipoError? fallarCon;

  static const yo = Perfil(id: 'yo', usuario: 'andres', nombre: 'Andrés Morocho', publicaciones: 1);
  static const _michi = Perfil(id: 'u1', usuario: 'michi', nombre: 'Michael Lata', publicaciones: 2);
  static const _jordy = Perfil(id: 'u2', usuario: 'jordy', nombre: 'Jordy Romero', publicaciones: 1);

  static const _filtros = [
    Filtro(clave: 'media', nombre: 'Suave'),
    Filtro(clave: 'nitidez', nombre: 'Nítido'),
    Filtro(clave: 'laplaciano', nombre: 'Contornos'),
    Filtro(clave: 'sobel', nombre: 'Bordes'),
    Filtro(clave: 'relieve', nombre: 'Relieve'),
    Filtro(clave: 'ups', nombre: 'Efecto UPS'),
  ];

  final _historial = <Procesamiento>[];
  final _comentarios = <Comentario>[];
  late final List<Publicacion> _feed = [
    _pub('p1', _michi, 'ups', 'Coliseo con sello UPS, todo en GPU', 31, 2),
    _pub('p2', _jordy, 'sobel', 'Bordes del campus', 12, 0),
    _pub('p3', yo, 'media', 'Primera prueba con la app', 4, 0),
  ];
  var _contador = 0;

  Publicacion _pub(String id, Perfil autor, String filtro, String texto, int likes, int coms) =>
      Publicacion(
        id: id,
        autor: autor,
        procesamientoId: 'proc-$id',
        urlImagen: 'https://picsum.photos/seed/upsglam-$id/1080/1080',
        filtro: filtro,
        descripcion: texto,
        creada: DateTime.now().subtract(Duration(hours: int.parse(id.substring(1)) * 5)),
        likes: likes,
        comentarios: coms,
      );

  Future<void> _esperar() async {
    if (latencia > Duration.zero) await Future<void>.delayed(latencia);
    final f = fallarCon;
    if (f != null) {
      throw ErrorApi(f,
          codigoHttp: f == TipoError.sesionExpirada ? 401 : null,
          maxLado: f == TipoError.imagenMuyGrande ? AppConfig.maxLado : null);
    }
  }

  Publicacion _buscar(String id) => _feed.firstWhere((p) => p.id == id,
      orElse: () => throw const ErrorApi(TipoError.noEncontrado, codigoHttp: 404));

  void _reemplazar(Publicacion p) => _feed[_feed.indexWhere((x) => x.id == p.id)] = p;

  @override
  Future<EstadoServidor> salud() async {
    await _esperar();
    return EstadoServidor(
        gpuDisponible: true, latencia: const Duration(milliseconds: 42), nombreGpu: 'GPU falsa');
  }

  @override
  Future<List<Filtro>> filtros() async {
    await _esperar();
    return _filtros;
  }

  @override
  Future<Procesamiento> procesar({
    required List<int> bytes,
    required String nombreArchivo,
    required String filtro,
    required String nivel,
  }) async {
    await _esperar();
    if (!_filtros.any((f) => f.clave == filtro)) {
      throw const ErrorApi(TipoError.parametroNoPermitido,
          codigoHttp: 422, codigo: 'filtro_no_permitido');
    }
    const ancho = 1920, alto = 1080;
    final grid = [(ancho + 15) ~/ 16, (alto + 15) ~/ 16, 1];
    final kernel = 0.2 + Random().nextDouble();
    final p = Procesamiento(
      id: 'proc-${++_contador}',
      filtro: filtro,
      nivel: nivel,
      estado: EstadoProcesamiento.completada,
      creado: DateTime.now(),
      ancho: ancho,
      alto: alto,
      urlResultado: 'https://picsum.photos/seed/upsglam-proc$_contador/1080/1080',
      metricas: MetricasGpu(
        bloque: const [16, 16, 1],
        grid: grid,
        hilosTotales: grid[0] * grid[1] * 256,
        pixeles: ancho * alto,
        h2dMs: 2.9,
        kernelMs: kernel,
        d2hMs: 2.3,
        gpuTotalMs: 5.2 + kernel,
      ),
    );
    _historial.insert(0, p);
    return p;
  }

  @override
  Future<Procesamiento> procesamiento(String id) async {
    await _esperar();
    return _historial.firstWhere((p) => p.id == id,
        orElse: () => throw const ErrorApi(TipoError.noEncontrado, codigoHttp: 404));
  }

  @override
  Future<List<Procesamiento>> historial() async {
    await _esperar();
    return List.unmodifiable(_historial);
  }

  @override
  Future<Publicacion> publicar({required String procesamientoId, required String descripcion}) async {
    await _esperar();
    final proc = _historial.firstWhere((p) => p.id == procesamientoId,
        orElse: () => throw const ErrorApi(TipoError.noEncontrado, codigoHttp: 404));
    final pub = Publicacion(
      id: 'p${100 + _contador}',
      autor: yo,
      procesamientoId: proc.id,
      urlImagen: proc.urlResultado!,
      filtro: proc.filtro,
      descripcion: descripcion,
      creada: DateTime.now(),
    );
    _feed.insert(0, pub);
    return pub;
  }

  @override
  Future<List<Publicacion>> feed({DateTime? antes}) async {
    await _esperar();
    return _feed.where((p) => antes == null || p.creada.isBefore(antes)).toList();
  }

  @override
  Future<void> editarDescripcion(String publicacionId, String descripcion) async {
    await _esperar();
    _reemplazar(_buscar(publicacionId).copyWith(descripcion: descripcion));
  }

  @override
  Future<void> eliminarPublicacion(String publicacionId) async {
    await _esperar();
    _feed.removeWhere((p) => p.id == publicacionId);
  }

  @override
  Future<void> darLike(String publicacionId) async {
    await _esperar();
    final p = _buscar(publicacionId);
    if (!p.meGusta) _reemplazar(p.copyWith(meGusta: true, likes: p.likes + 1));
  }

  @override
  Future<void> quitarLike(String publicacionId) async {
    await _esperar();
    final p = _buscar(publicacionId);
    if (p.meGusta) _reemplazar(p.copyWith(meGusta: false, likes: p.likes - 1));
  }

  @override
  Future<List<Comentario>> comentarios(String publicacionId) async {
    await _esperar();
    return _comentarios.where((c) => c.publicacionId == publicacionId).toList();
  }

  @override
  Future<Comentario> comentar(String publicacionId, String texto) async {
    await _esperar();
    final p = _buscar(publicacionId);
    final c = Comentario(
        id: 'c${_comentarios.length + 1}',
        publicacionId: publicacionId,
        autor: yo,
        texto: texto,
        creado: DateTime.now());
    _comentarios.add(c);
    _reemplazar(p.copyWith(comentarios: p.comentarios + 1));
    return c;
  }

  @override
  Future<Perfil> perfil(String id) async {
    await _esperar();
    return [yo, _michi, _jordy].firstWhere((p) => p.id == id,
        orElse: () => throw const ErrorApi(TipoError.noEncontrado, codigoHttp: 404));
  }
}
