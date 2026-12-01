/// Todas las rutas de la app. Las que aún no tienen pantalla quedan anotadas para el orden del REPARTO.
class AppRoutes {
  const AppRoutes._();

  static const iniciarSesion = '/iniciar-sesion';
  static const registro = '/registro';
  static const recuperar = '/recuperar';
  static const feed = '/';
  static const configuracion = '/configuracion';

  // Siguientes (pantallas 3 a 16 de la maqueta):
  static const nueva = '/nueva';
  static const filtros = '/nueva/filtros';
  static const compartir = '/nueva/compartir';
  static const comentarios = '/publicacion/:id/comentarios';
  static const perfil = '/perfil';
  static const perfilOtro = '/perfil/:id';
  static const editarPerfil = '/perfil/editar';
  static const publicacion = '/publicacion/:id';
  static const procesamiento = '/procesamiento/:id';
  static const actividad = '/actividad';

  static const publicas = {iniciarSesion, registro, recuperar};
}
