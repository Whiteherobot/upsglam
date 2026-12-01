import '../models/comentario.dart';
import '../models/estado_servidor.dart';
import '../models/filtro.dart';
import '../models/perfil.dart';
import '../models/procesamiento.dart';
import '../models/publicacion.dart';

/// Todo lo que la app pide a WebFlux. Hay dos versiones: la real (HTTP) y una falsa
/// en memoria que sigue el mismo contrato, para no esperar al backend.
/// Los errores salen siempre como ErrorApi.
abstract class Repositorio {
  Future<EstadoServidor> salud();
  Future<List<Filtro>> filtros();

  /// Sube la foto y la procesa. Lanza ErrorApi(imagenMuyGrande) con maxLado si pasa el límite.
  Future<Procesamiento> procesar({
    required List<int> bytes,
    required String nombreArchivo,
    required String filtro,
    required String nivel,
  });
  Future<Procesamiento> procesamiento(String id);
  Future<List<Procesamiento>> historial();

  Future<Publicacion> publicar({required String procesamientoId, required String descripcion});
  Future<List<Publicacion>> feed({DateTime? antes});
  Future<void> editarDescripcion(String publicacionId, String descripcion);

  /// Borra la publicación; el procesamiento queda en el historial.
  Future<void> eliminarPublicacion(String publicacionId);
  Future<void> darLike(String publicacionId);
  Future<void> quitarLike(String publicacionId);

  Future<List<Comentario>> comentarios(String publicacionId);
  Future<Comentario> comentar(String publicacionId, String texto);

  Future<Perfil> perfil(String id);
}
