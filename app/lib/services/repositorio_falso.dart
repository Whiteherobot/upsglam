import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import '../config/app_config.dart';
import '../models/actividad.dart';
import '../models/comentario.dart';
import '../models/carrera.dart';
import '../models/error_api.dart';
import '../models/estado_servidor.dart';
import '../models/estadisticas_usuario.dart';
import '../models/filtro.dart';
import '../models/destacada.dart';
import '../models/historia.dart';
import '../models/metricas_gpu.dart';
import '../models/perfil.dart';
import '../models/procesamiento.dart';
import '../models/publicacion.dart';
import '../utils/constants/comunidad_ups.dart';
import 'repositorio.dart';

/// Datos en memoria con la misma forma que el contrato de WebFlux.
/// `latencia` en cero para las pruebas; `fallarCon` fuerza un error para ver los estados.
/// No aplica filtros de verdad: el "resultado" es la misma foto (lo hace la GPU real).
class RepositorioFalso implements Repositorio {
  RepositorioFalso({
    this.latencia = const Duration(milliseconds: 350),
    this.fallarCon,
  });

  final Duration latencia;
  TipoError? fallarCon;

  /// Avisa cambios como lo haría Supabase Realtime.
  final cambios = StreamController<String>.broadcast();

  static const yoId = 'yo';
  Perfil _yo = const Perfil(
    id: yoId,
    usuario: 'andres',
    nombre: 'Andrés Morocho',
    bio: 'Computación · UPS Cuenca',
    carrera: 'computacion',
    carreraNombre: 'Computación',
    sede: 'cuenca',
  );
  static const _michi = Perfil(
    id: 'u1',
    usuario: 'michi',
    nombre: 'Michael Lata',
    bio: 'Kernels 16×16 y café',
    carrera: 'computacion',
    carreraNombre: 'Computación',
    sede: 'cuenca',
  );
  static const _jordy = Perfil(
    id: 'u2',
    usuario: 'jordy',
    nombre: 'Jordy Romero',
    bio: 'Backend reactivo',
    carrera: 'electronica_automatizacion',
    carreraNombre: 'Electrónica y Automatización',
    sede: 'quito',
  );

  static const _filtros = [
    Filtro(clave: 'media', nombre: 'Suave', descripcion: 'Suaviza la foto'),
    Filtro(
      clave: 'nitidez',
      nombre: 'Nítido',
      descripcion: 'Realza los detalles',
    ),
    Filtro(
      clave: 'laplaciano',
      nombre: 'Contornos',
      descripcion: 'Dibuja los contornos',
    ),
    Filtro(
      clave: 'ups',
      nombre: 'Graduación UPS',
      descripcion: 'Confeti, bokeh y birretes en azul y dorado UPS',
    ),
    Filtro(
      clave: 'acuarela',
      nombre: 'Acuarela',
      descripcion: 'Manchas de pigmento y textura de papel',
    ),
    Filtro(
      clave: 'pelicula',
      nombre: 'Película',
      descripcion: 'Tono cálido, viñeta y grano analógico',
    ),
    Filtro(
      clave: 'glitch',
      nombre: 'Glitch VHS',
      descripcion: 'Canales RGB corridos y scanlines',
    ),
    Filtro(
      clave: 'neon',
      nombre: 'Neón',
      descripcion: 'Bordes coloreados con brillo sobre negro',
    ),
  ];

  final _historial = <Procesamiento>[];
  final _bloqueados = <String>{};
  final Map<String, List<String>> _seguidosPorUsuario = {};
  late final Map<String, (Perfil, Historia)> _historias = {
    'h1': (_michi, _historia('h1', _michi, 'ups', 18, vistas: 2)),
    'h2': (_michi, _historia('h2', _michi, 'neon', 8, vistas: 1)),
    'h3': (
      _jordy,
      _historia('h3', _jordy, 'acuarela', 35, vista: true, vistas: 3),
    ),
  };
  final Map<String, List<Perfil>> _vistasHistorias = {};
  // Destacadas por usuario (michi trae una de ejemplo).
  late final Map<String, List<Destacada>> _destacadas = {
    _michi.id: [
      Destacada(id: 'd1', titulo: 'Campus', historias: [_historias['h1']!.$2, _historias['h2']!.$2]),
    ],
  };
  late final List<Comentario> _comentarios = [
    _com('c1', 'p1', _jordy, 'Brutal cómo quedó el duotono', 50),
    _com('c2', 'p1', _yo, '¿Cuánto tardó en la GPU?', 40),
  ];
  late final List<Publicacion> _feed = [
    _pub('p1', _michi, 'ups', 'Coliseo con sello UPS, todo en GPU', 31, 2, 1),
    _pub('p2', _jordy, 'neon', 'Neón en el campus', 12, 0, 5),
    _pub('p3', _yo, 'media', 'Primera prueba con la app', 4, 0, 26),
    _pub('p4', _michi, 'acuarela', 'Bloque B en acuarela', 8, 0, 50),
  ];
  late final List<Actividad> _actividad = [
    Actividad(
      id: 'a1',
      tipo: TipoActividad.like,
      fecha: DateTime.now().subtract(const Duration(minutes: 5)),
      autor: _michi,
      publicacionId: 'p3',
      urlMiniatura: _foto('p3'),
    ),
    Actividad(
      id: 'a-seguidor-u2',
      tipo: TipoActividad.seguidor,
      fecha: DateTime.now().subtract(const Duration(minutes: 2)),
      autor: _jordy,
    ),
    Actividad(
      id: 'a2',
      tipo: TipoActividad.procesamientoFallido,
      fecha: DateTime.now().subtract(const Duration(days: 1)),
      texto: 'No pudimos editar tu foto: supera 4096 px por lado.',
    ),
  ];
  var _contador = 0;

  static String _foto(String id) =>
      'https://picsum.photos/seed/upsglam-$id/1080/1080';

  Historia _historia(
    String id,
    Perfil autor,
    String filtro,
    int minutos, {
    bool vista = false,
    int vistas = 0,
  }) {
    final creada = DateTime.now().subtract(Duration(minutes: minutos));
    return Historia(
      id: id,
      procesamientoId: 'proc-${autor.id}-$id',
      urlImagen: _foto(id),
      filtro: filtro,
      creada: creada,
      expira: creada.add(const Duration(hours: 24)),
      kernelMs: 0.2 + Random().nextDouble(),
      vista: vista,
      vistas: vistas,
    );
  }

  Publicacion _pub(
    String id,
    Perfil autor,
    String filtro,
    String texto,
    int likes,
    int coms,
    int horas,
  ) => Publicacion(
    id: id,
    autor: autor,
    procesamientoId: 'proc-$id',
    urlImagen: _foto(id),
    urlOriginal: _foto(id),
    filtro: filtro,
    descripcion: texto,
    creada: DateTime.now().subtract(Duration(hours: horas)),
    likes: likes,
    comentarios: coms,
    kernelMs: 0.2 + Random().nextDouble() * 1.3,
    gpuTotalMs: 3.5 + Random().nextDouble() * 1.3,
  );

  Comentario _com(
    String id,
    String pub,
    Perfil autor,
    String texto,
    int minutos,
  ) => Comentario(
    id: id,
    publicacionId: pub,
    autor: autor,
    texto: texto,
    creado: DateTime.now().subtract(Duration(minutes: minutos)),
  );

  Future<void> _esperar() async {
    if (latencia > Duration.zero) await Future<void>.delayed(latencia);
    final f = fallarCon;
    if (f != null) {
      throw ErrorApi(
        f,
        codigoHttp: switch (f) {
          TipoError.sesionExpirada => 401,
          TipoError.imagenMuyGrande || TipoError.archivoMuyGrande => 413,
          TipoError.colaLlena || TipoError.sinGpu => 503,
          _ => null,
        },
        maxLado: f == TipoError.imagenMuyGrande ? AppConfig.maxLado : null,
      );
    }
  }

  T _o404<T>(Iterable<T> it) => it.isEmpty
      ? throw const ErrorApi(TipoError.noEncontrado, codigoHttp: 404)
      : it.first;

  Publicacion _buscar(String id) => _o404(_feed.where((p) => p.id == id));

  void _reemplazar(Publicacion p) =>
      _feed[_feed.indexWhere((x) => x.id == p.id)] = p;

  int _cuenta(String usuarioId) =>
      _feed.where((p) => p.autor.id == usuarioId).length;

  Perfil _perfilConDatos(Perfil perfil) {
    final seguidos = _seguidosPorUsuario[perfil.id] ?? const <String>[];
    final seguidores = _seguidosPorUsuario.values
        .where((ids) => ids.contains(perfil.id))
        .length;
    return perfil.copyWith(
      publicaciones: _cuenta(perfil.id),
      seguidores: seguidores,
      seguidos: seguidos.length,
      loSigo: (_seguidosPorUsuario[yoId] ?? const <String>[]).contains(perfil.id),
    );
  }

  @override
  Future<EstadoServidor> salud() async {
    await _esperar();
    return const EstadoServidor(
      gpuDisponible: true,
      latencia: Duration(milliseconds: 42),
      nombreGpu: 'GPU falsa',
    );
  }

  @override
  Future<List<Filtro>> filtros() async {
    await _esperar();
    return _filtros;
  }

  @override
  Future<List<Carrera>> carreras() async {
    await _esperar();
    return carrerasUps;
  }

  /// Vacío a propósito: el carrusel usa una aproximación local hasta tener las de la GPU.
  @override
  Future<Map<String, Uint8List>> vistasPrevias(
    List<int> bytes,
    String nombreArchivo,
  ) async {
    await _esperar();
    return const {};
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
      throw const ErrorApi(
        TipoError.parametroNoPermitido,
        codigoHttp: 422,
        codigo: 'filtro_no_permitido',
      );
    }
    final id = 'proc-${++_contador}';
    // La foto se guarda en un archivo temporal para mostrarla como si viniera de Storage.
    final archivo = File('${Directory.systemTemp.path}/upsglam-$id.jpg');
    await archivo.writeAsBytes(bytes);
    const ancho = 1920, alto = 1080;
    final grid = [(ancho + 15) ~/ 16, (alto + 15) ~/ 16, 1];
    final kernel = 0.2 + Random().nextDouble() * 3;
    final p = Procesamiento(
      id: id,
      filtro: filtro,
      nivel: nivel,
      estado: EstadoProcesamiento.completada,
      creado: DateTime.now(),
      ancho: ancho,
      alto: alto,
      urlResultado: archivo.uri.toString(),
      urlOriginal: archivo.uri.toString(),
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
      tiemposMs: {'espera_cola': 0.1, 'servicio': 9.8 + kernel},
    );
    _historial.insert(0, p);
    return p;
  }

  @override
  Future<Procesamiento> procesamiento(String id) async {
    await _esperar();
    return _o404(_historial.where((p) => p.id == id));
  }

  @override
  Future<List<Procesamiento>> historial() async {
    await _esperar();
    return List.unmodifiable(_historial);
  }

  @override
  Future<EstadisticasUsuario> estadisticas() async {
    await _esperar();
    return const EstadisticasUsuario(
      procesadas: 42,
      publicadas: 18,
      kernelMsTotal: 7.8,
      gpuTotalMsTotal: 12.3,
      filtroFavorito: 'neon',
      likesRecibidos: 87,
    );
  }

  @override
  Future<Publicacion> publicar({
    required String procesamientoId,
    required String descripcion,
  }) async {
    await _esperar();
    final i = _historial.indexWhere((p) => p.id == procesamientoId);
    if (i < 0) throw const ErrorApi(TipoError.noEncontrado, codigoHttp: 404);
    final proc = _historial[i];
    final pub = Publicacion(
      id: 'p${100 + _contador}',
      autor: _yo,
      procesamientoId: proc.id,
      urlImagen: proc.urlResultado!,
      urlOriginal: proc.urlOriginal,
      filtro: proc.filtro,
      descripcion: descripcion,
      creada: DateTime.now(),
      kernelMs: proc.metricas?.kernelMs,
      gpuTotalMs: proc.metricas?.gpuTotalMs,
    );
    _feed.insert(0, pub);
    _historial[i] = proc.conPublicacion(pub.id);
    cambios.add('publicaciones');
    return pub;
  }

  @override
  Future<List<Publicacion>> feed({
    DateTime? antes,
    String alcance = 'todos',
  }) async {
    await _esperar();
    return _feed
        .where((p) => !_bloqueados.contains(p.autor.id))
        .where((p) {
          if (alcance == 'sede' && _yo.sede != null) {
            return p.autor.sede == _yo.sede;
          }
          if (alcance == 'carrera' && _yo.carrera != null) {
            return p.autor.carrera == _yo.carrera;
          }
          return true;
        })
        .where((p) => antes == null || p.creada.isBefore(antes))
        .toList();
  }

  @override
  Future<List<GrupoHistorias>> historias() async {
    await _esperar();
    final porAutor = <String, List<Historia>>{};
    for (final (autor, historia) in _historias.values) {
      final autorActual = autor.id == yoId ? _yo : autor;
      if (!_bloqueados.contains(autorActual.id)) {
        porAutor.putIfAbsent(autorActual.id, () => []).add(historia);
      }
    }
    porAutor.putIfAbsent(yoId, () => []);
    for (final historias in porAutor.values) {
      historias.sort((a, b) => b.creada.compareTo(a.creada));
    }
    final perfiles = {yoId: _yo, _michi.id: _michi, _jordy.id: _jordy};
    final ids = porAutor.keys.toList()
      ..sort((a, b) {
        if (a == yoId) return -1;
        if (b == yoId) return 1;
        return porAutor[b]!.first.creada.compareTo(porAutor[a]!.first.creada);
      });
    return ids.map((id) {
      final autor = perfiles[id]!;
      final stories = porAutor[id]!
        ..sort((a, b) => b.creada.compareTo(a.creada));
      return GrupoHistorias(
        autor: autor,
        todasVistas: id == yoId || stories.every((h) => h.vista),
        historias: List.unmodifiable(stories),
      );
    }).toList();
  }

  @override
  Future<List<Destacada>> destacadasDe(String usuarioId) async {
    await _esperar();
    return List.of(_destacadas[usuarioId] ?? const []);
  }

  @override
  Future<List<Historia>> archivoHistorias() async {
    await _esperar();
    return [
      for (final (autor, h) in _historias.values)
        if (autor.id == yoId) h,
    ]..sort((a, b) => b.creada.compareTo(a.creada));
  }

  @override
  Future<Destacada> crearDestacada(String titulo, List<String> historiaIds) async {
    await _esperar();
    final propias = [
      for (final id in historiaIds)
        if (_historias[id]?.$1.id == yoId) _historias[id]!.$2,
    ];
    if (titulo.trim().isEmpty || propias.isEmpty) {
      throw const ErrorApi(TipoError.noPermitido, codigoHttp: 422);
    }
    final d = Destacada(id: 'd-nueva-${++_contador}', titulo: titulo.trim(), historias: propias);
    _destacadas.putIfAbsent(yoId, () => []).add(d);
    cambios.add('destacadas');
    return d;
  }

  @override
  Future<void> borrarDestacada(String id) async {
    await _esperar();
    _destacadas[yoId]?.removeWhere((d) => d.id == id);
    cambios.add('destacadas');
  }

  @override
  Future<Historia> crearHistoria(String procesamientoId) async {
    await _esperar();
    final procesamientos = _historial.where((p) => p.id == procesamientoId);
    if (procesamientos.isEmpty) {
      throw const ErrorApi(TipoError.noEncontrado, codigoHttp: 404);
    }
    final proc = procesamientos.first;
    if (proc.estado != EstadoProcesamiento.completada) {
      throw const ErrorApi(TipoError.noPermitido, codigoHttp: 422);
    }
    final id = 'h-nueva-${++_contador}';
    final historia = Historia(
      id: id,
      procesamientoId: proc.id,
      urlImagen: proc.urlResultado!,
      filtro: proc.filtro,
      kernelMs: proc.metricas?.kernelMs,
      creada: DateTime.now(),
      expira: DateTime.now().add(const Duration(hours: 24)),
      vista: true,
    );
    _historias[id] = (_yo, historia);
    cambios.add('historias');
    return historia;
  }

  @override
  Future<void> marcarVista(String historiaId) async {
    await _esperar();
    final existente = _historias[historiaId];
    if (existente == null) {
      throw const ErrorApi(TipoError.noEncontrado, codigoHttp: 404);
    }
    final (autor, historia) = existente;
    _historias[historiaId] = (autor, historia.copyWith(vista: true));
    cambios.add('historias_vistas');
  }

  @override
  Future<void> borrarHistoria(String historiaId) async {
    await _esperar();
    final existente = _historias[historiaId];
    if (existente == null) {
      throw const ErrorApi(TipoError.noEncontrado, codigoHttp: 404);
    }
    if (existente.$1.id != yoId) {
      throw const ErrorApi(TipoError.noPermitido, codigoHttp: 403);
    }
    _historias.remove(historiaId);
    _vistasHistorias.remove(historiaId);
    cambios.add('historias');
  }

  @override
  Future<List<Perfil>> vistasDe(String historiaId) async {
    await _esperar();
    final existente = _historias[historiaId];
    if (existente == null) {
      throw const ErrorApi(TipoError.noEncontrado, codigoHttp: 404);
    }
    if (existente.$1.id != yoId) {
      throw const ErrorApi(TipoError.noPermitido, codigoHttp: 403);
    }
    return List.unmodifiable(_vistasHistorias[historiaId] ?? const []);
  }

  @override
  Future<Publicacion> publicacion(String id) async {
    await _esperar();
    return _buscar(id);
  }

  @override
  Future<List<Publicacion>> publicacionesDe(String usuarioId) async {
    await _esperar();
    return _feed.where((p) => p.autor.id == usuarioId).toList();
  }

  @override
  Future<void> editarDescripcion(
    String publicacionId,
    String descripcion,
  ) async {
    await _esperar();
    _reemplazar(_buscar(publicacionId).copyWith(descripcion: descripcion));
    cambios.add('publicaciones');
  }

  @override
  Future<void> eliminarPublicacion(String publicacionId) async {
    await _esperar();
    _feed.removeWhere((p) => p.id == publicacionId);
    final i = _historial.indexWhere((p) => p.publicacionId == publicacionId);
    if (i >= 0) _historial[i] = _historial[i].conPublicacion(null);
    cambios.add('publicaciones');
  }

  @override
  Future<void> darLike(String publicacionId) async {
    await _esperar();
    final p = _buscar(publicacionId);
    if (!p.meGusta) _reemplazar(p.copyWith(meGusta: true, likes: p.likes + 1));
    cambios.add('likes');
  }

  @override
  Future<void> quitarLike(String publicacionId) async {
    await _esperar();
    final p = _buscar(publicacionId);
    if (p.meGusta) _reemplazar(p.copyWith(meGusta: false, likes: p.likes - 1));
    cambios.add('likes');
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
      autor: _yo,
      texto: texto,
      creado: DateTime.now(),
    );
    _comentarios.add(c);
    _reemplazar(p.copyWith(comentarios: p.comentarios + 1));
    cambios.add('comentarios:$publicacionId');
    return c;
  }

  @override
  Future<Perfil> perfil(String id) async {
    await _esperar();
    final p = _o404([_yo, _michi, _jordy].where((p) => p.id == id));
    return _perfilConDatos(p).copyWith(
      bloqueado: _bloqueados.contains(id),
    );
  }

  @override
  Future<List<Perfil>> buscarPerfiles(String q) async {
    await _esperar();
    final consulta = q.trim().toLowerCase();
    if (consulta.isEmpty) return [];
    final encontrados = [_michi, _jordy]
        .where((p) =>
            !_bloqueados.contains(p.id) &&
            (p.usuario.toLowerCase().contains(consulta) ||
                p.nombre.toLowerCase().contains(consulta)))
        .toList()
      ..sort((a, b) {
        final aEmpieza = a.usuario.toLowerCase().startsWith(consulta);
        final bEmpieza = b.usuario.toLowerCase().startsWith(consulta);
        if (aEmpieza != bEmpieza) return aEmpieza ? -1 : 1;
        return a.usuario.toLowerCase().compareTo(b.usuario.toLowerCase());
      });
    return encontrados.take(30).map(_perfilConDatos).toList();
  }

  @override
  Future<void> seguir(String id) async {
    await _esperar();
    final perfil = _o404([_yo, _michi, _jordy].where((p) => p.id == id));
    if (perfil.id == yoId) {
      throw const ErrorApi(TipoError.parametroNoPermitido, codigoHttp: 400);
    }
    final ids = _seguidosPorUsuario.putIfAbsent(yoId, () => []);
    if (!ids.contains(id)) ids.insert(0, id);
    cambios.add('seguidores');
  }

  @override
  Future<void> dejarDeSeguir(String id) async {
    await _esperar();
    _seguidosPorUsuario[yoId]?.remove(id);
    cambios.add('seguidores');
  }

  @override
  Future<List<Perfil>> seguidores(String id) async {
    await _esperar();
    _o404([_yo, _michi, _jordy].where((p) => p.id == id));
    final ids = _seguidosPorUsuario.entries
        .where((e) => e.value.contains(id))
        .map((e) => e.key)
        .toList()
        .reversed;
    return ids.map((usuarioId) => _perfilConDatos(
        _o404([_yo, _michi, _jordy].where((p) => p.id == usuarioId)))).toList();
  }

  @override
  Future<List<Perfil>> seguidos(String id) async {
    await _esperar();
    _o404([_yo, _michi, _jordy].where((p) => p.id == id));
    final ids = _seguidosPorUsuario[id] ?? const <String>[];
    return ids.map((usuarioId) => _perfilConDatos(
        _o404([_yo, _michi, _jordy].where((p) => p.id == usuarioId)))).toList();
  }

  @override
  Future<Perfil> editarPerfil({
    required String nombre,
    required String usuario,
    required String bio,
    String? carrera,
    String? sede,
    List<int>? avatar,
  }) async {
    await _esperar();
    String? avatarUrl;
    if (avatar != null) {
      final f = File(
        '${Directory.systemTemp.path}/upsglam-avatar-${++_contador}.jpg',
      );
      await f.writeAsBytes(avatar);
      avatarUrl = f.uri.toString();
    }
    final nombresCarrera = carrerasUps
        .where((c) => c.clave == (carrera ?? _yo.carrera))
        .map((c) => c.nombre)
        .toList();
    final nombreCarrera = nombresCarrera.isEmpty ? null : nombresCarrera.first;
    _yo = _yo.copyWith(
      nombre: nombre,
      usuario: usuario,
      bio: bio,
      avatarUrl: avatarUrl,
      carrera: carrera,
      carreraNombre: nombreCarrera,
      sede: sede,
    );
    for (var i = 0; i < _feed.length; i++) {
      if (_feed[i].autor.id == yoId) {
        final p = _feed[i];
        _feed[i] = Publicacion(
          id: p.id,
          autor: _yo,
          procesamientoId: p.procesamientoId,
          urlImagen: p.urlImagen,
          urlOriginal: p.urlOriginal,
          filtro: p.filtro,
          descripcion: p.descripcion,
          creada: p.creada,
          likes: p.likes,
          comentarios: p.comentarios,
          meGusta: p.meGusta,
          kernelMs: p.kernelMs,
          gpuTotalMs: p.gpuTotalMs,
        );
      }
    }
    cambios.add('perfiles');
    return _perfilConDatos(_yo);
  }

  @override
  Future<List<Actividad>> actividad() async {
    await _esperar();
    return List.unmodifiable(_actividad);
  }

  @override
  Future<void> reportar({
    String? publicacionId,
    String? usuarioId,
    required String motivo,
  }) => _esperar();

  @override
  Future<void> bloquear(String usuarioId) async {
    await _esperar();
    _bloqueados.add(usuarioId);
    _seguidosPorUsuario[yoId]?.remove(usuarioId);
    _seguidosPorUsuario[usuarioId]?.remove(yoId);
  }

  @override
  Future<void> desbloquear(String usuarioId) async {
    await _esperar();
    _bloqueados.remove(usuarioId);
  }

  @override
  Future<List<Perfil>> bloqueados() async {
    await _esperar();
    return [_michi, _jordy].where((p) => _bloqueados.contains(p.id)).toList();
  }

  @override
  Future<void> eliminarCuenta() async {
    await _esperar();
    _feed.removeWhere((p) => p.autor.id == yoId);
    _historial.clear();
  }

  @override
  Future<Uint8List> descargarImagen(String url) async {
    await _esperar();
    final uri = Uri.parse(url);
    if (uri.scheme == 'file') return File.fromUri(uri).readAsBytes();
    final cliente = HttpClient();
    try {
      final r = await (await cliente.getUrl(uri)).close();
      final bytes = await r.fold<List<int>>([], (a, b) => a..addAll(b));
      return Uint8List.fromList(bytes);
    } finally {
      cliente.close();
    }
  }
}
