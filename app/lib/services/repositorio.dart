import 'dart:typed_data';

import '../models/actividad.dart';
import '../models/carrera.dart';
import '../models/comentario.dart';
import '../models/estado_servidor.dart';
import '../models/estadisticas_usuario.dart';
import '../models/filtro.dart';
import '../models/destacada.dart';
import '../models/historia.dart';
import '../models/perfil.dart';
import '../models/procesamiento.dart';
import '../models/publicacion.dart';

/// Todo lo que la app pide a WebFlux. Hay dos versiones: la real (RepositorioApi, HTTP) y una
/// falsa en memoria (RepositorioFalso) con el mismo contrato, para no esperar al backend.
/// Los errores salen siempre como ErrorApi.
abstract class Repositorio {
  // Servidor y filtros
  Future<EstadoServidor> salud();
  Future<List<Filtro>> filtros();
  Future<List<Carrera>> carreras();

  /// Miniaturas de los 8 filtros para el carrusel (clave → JPEG). Puede venir vacío.
  Future<Map<String, Uint8List>> vistasPrevias(
    List<int> bytes,
    String nombreArchivo,
  );

  // Procesamientos (historial)
  /// Sube la foto y la procesa. Lanza ErrorApi(imagenMuyGrande) con maxLado si pasa el límite.
  Future<Procesamiento> procesar({
    required List<int> bytes,
    required String nombreArchivo,
    required String filtro,
    required String nivel,
  });
  Future<Procesamiento> procesamiento(String id);
  Future<List<Procesamiento>> historial();
  Future<EstadisticasUsuario> estadisticas();

  // Publicaciones
  Future<Publicacion> publicar({
    required String procesamientoId,
    required String descripcion,
  });
  Future<List<Publicacion>> feed({DateTime? antes, String alcance = 'todos'});
  Future<List<GrupoHistorias>> historias();
  Future<Historia> crearHistoria(String procesamientoId);
  Future<void> marcarVista(String historiaId);
  Future<void> borrarHistoria(String historiaId);
  Future<List<Perfil>> vistasDe(String historiaId);

  // Destacadas
  Future<List<Destacada>> destacadasDe(String usuarioId);

  /// Todas mis historias, también las vencidas: de aquí se eligen las destacadas.
  Future<List<Historia>> archivoHistorias();
  Future<Destacada> crearDestacada(String titulo, List<String> historiaIds);
  Future<void> borrarDestacada(String id);
  Future<Publicacion> publicacion(String id);
  Future<List<Publicacion>> publicacionesDe(String usuarioId);
  Future<void> editarDescripcion(String publicacionId, String descripcion);

  /// Borra la publicación; el procesamiento queda en el historial.
  Future<void> eliminarPublicacion(String publicacionId);
  Future<void> darLike(String publicacionId);
  Future<void> quitarLike(String publicacionId);

  // Comentarios
  Future<List<Comentario>> comentarios(String publicacionId);
  Future<Comentario> comentar(String publicacionId, String texto);

  // Perfiles
  Future<Perfil> perfil(String id);
  Future<List<Perfil>> buscarPerfiles(String q);
  Future<void> seguir(String id);
  Future<void> dejarDeSeguir(String id);
  Future<List<Perfil>> seguidores(String id);
  Future<List<Perfil>> seguidos(String id);
  Future<Perfil> editarPerfil({
    required String nombre,
    required String usuario,
    required String bio,
    String? carrera,
    String? sede,
    List<int>? avatar,
  });

  // Actividad, moderación y cuenta
  Future<List<Actividad>> actividad();
  Future<void> reportar({
    String? publicacionId,
    String? usuarioId,
    required String motivo,
  });
  Future<void> bloquear(String usuarioId);
  Future<void> desbloquear(String usuarioId);
  Future<List<Perfil>> bloqueados();
  Future<void> eliminarCuenta();

  /// Bytes de una imagen (para guardarla en la galería).
  Future<Uint8List> descargarImagen(String url);
}
