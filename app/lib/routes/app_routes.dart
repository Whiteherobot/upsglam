/// Todas las rutas de la app (pantallas de la maqueta del REPARTO).
class AppRoutes {
  const AppRoutes._();

  // Sin sesión (1 y 8)
  static const iniciarSesion = '/iniciar-sesion';
  static const registro = '/registro';
  static const recuperar = '/recuperar';

  // Pestañas de la barra inferior (2 y 7)
  static const feed = '/';
  static const buscar = '/buscar';
  static const perfil = '/perfil';

  // Encima de las pestañas
  static const nueva = '/nueva'; // 3
  static const camara =
      '/camara'; // cámara en vivo (deslizar el feed a la derecha)
  static const filtros = '/nueva/filtros'; // 4
  static const compartir = '/nueva/compartir'; // 5
  static const comentarios = '/publicacion/:id/comentarios'; // 6
  static const perfilOtro = '/usuario/:id'; // 9
  static const seguidores = '/usuario/:id/seguidores';
  static const seguidos = '/usuario/:id/seguidos';
  static const configuracion = '/configuracion'; // 10
  static const bloqueados = '/configuracion/bloqueados';
  static const comoFunciona = '/configuracion/como-funciona';
  static const editarPerfil = '/editar-perfil'; // 11
  static const carreraSede = '/tu-carrera-sede';
  static const carreraSedeInicio = '$carreraSede?inicio=1';
  static const carreraSedeEditar = '$carreraSede?editar=1';
  static const publicacion = '/publicacion/:id'; // 12
  static const procesamiento = '/procesamiento/:id'; // 13
  static const actividad = '/actividad'; // 14
  static const historias = '/historias/:autorIndex';
  static const nuevaDestacada = '/destacadas/nueva';

  static String comentariosDe(String id) => '/publicacion/$id/comentarios';
  static String historiasDe(int autorIndex) => '/historias/$autorIndex';
  static String perfilDe(String id) => '/usuario/$id';
  static String seguidoresDe(String id) => '/usuario/$id/seguidores';
  static String seguidosDe(String id) => '/usuario/$id/seguidos';
  static String publicacionDe(String id) => '/publicacion/$id';
  static String procesamientoDe(String id) => '/procesamiento/$id';

  static const publicas = {iniciarSesion, registro, recuperar};
}
