// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appNombre => 'UPSGlam';

  @override
  String get iniciarSesionTitulo =>
      'Comparte tus fotos con filtros hechos en la GPU.';

  @override
  String get correo => 'Correo';

  @override
  String get contrasena => 'Contraseña';

  @override
  String get repetirContrasena => 'Repite la contraseña';

  @override
  String get nombreCompleto => 'Nombre completo';

  @override
  String get nombreUsuario => 'Nombre de usuario';

  @override
  String get entrar => 'Entrar';

  @override
  String get olvideContrasena => '¿Olvidaste tu contraseña?';

  @override
  String get sinCuenta => '¿No tienes cuenta?';

  @override
  String get registrate => 'Regístrate';

  @override
  String get conCuenta => '¿Ya tienes cuenta?';

  @override
  String get iniciaSesion => 'Inicia sesión';

  @override
  String get crearCuentaTitulo => 'Crea tu cuenta';

  @override
  String get crearCuentaSubtitulo => 'Usa tu correo para entrar a UPSGlam.';

  @override
  String get registrarme => 'Registrarme';

  @override
  String get registroNota =>
      'Al crear tu cuenta, podrás completar tu carrera y sede.';

  @override
  String get correoUpsNoInstitucional =>
      'Usa tu correo institucional de la UPS';

  @override
  String get recuperarTitulo => 'Recupera tu contraseña';

  @override
  String get recuperarTexto =>
      'Te enviaremos un enlace a tu correo para crear una nueva.';

  @override
  String get enviarEnlace => 'Enviar enlace';

  @override
  String get enlaceEnviado => 'Listo. Revisa tu correo.';

  @override
  String get campoObligatorio => 'Este campo es obligatorio';

  @override
  String get correoNoValido => 'Escribe un correo válido';

  @override
  String get contrasenaCorta => 'Mínimo 8 caracteres';

  @override
  String get contrasenasDistintas => 'Las contraseñas no coinciden';

  @override
  String get modoDatosFalsos => 'Modo de prueba: datos falsos, sin backend';

  @override
  String get feedVacioTitulo => 'Aún no hay fotos';

  @override
  String get feedVacioTexto =>
      'Cuando alguien de la comunidad publique, aparecerá aquí al instante. Puedes ser la primera persona.';

  @override
  String get subirPrimeraFoto => 'Subir mi primera foto';

  @override
  String get feedTodaUps => 'Toda la UPS';

  @override
  String get feedMiSede => 'Mi sede';

  @override
  String get feedMiCarrera => 'Mi carrera';

  @override
  String meGusta(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Me gusta',
      one: '1 Me gusta',
    );
    return '$_temp0';
  }

  @override
  String verComentarios(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Ver los $n comentarios',
      one: 'Ver el comentario',
      zero: 'Sin comentarios',
    );
    return '$_temp0';
  }

  @override
  String get configuracion => 'Configuración';

  @override
  String get servidor => 'SERVIDOR';

  @override
  String get urlApi => 'URL de la API';

  @override
  String get urlNoValida => 'Escribe una URL como http://192.168.1.50:8080';

  @override
  String get probar => 'Probar';

  @override
  String get guardar => 'Guardar';

  @override
  String get guardado => 'Guardado';

  @override
  String conectado(int ms) {
    return 'Conectado · responde en $ms ms';
  }

  @override
  String get gpuNoDisponibleServidor =>
      'El backend responde, pero la GPU no está disponible';

  @override
  String get sesion => 'SESIÓN';

  @override
  String get version => 'Versión';

  @override
  String get cerrarSesion => 'Cerrar sesión';

  @override
  String get modoDesarrolladorActivo =>
      'Modo desarrollador activado: verás las métricas GPU';

  @override
  String get reintentar => 'Reintentar';

  @override
  String get sinConexionTitulo => 'Sin conexión';

  @override
  String get sinConexionTexto =>
      'Revisa tu Wi-Fi o datos. Lo que ya cargaste sigue aquí.';

  @override
  String get errSesionExpiradaTitulo => 'Tu sesión expiró';

  @override
  String get errSesionExpiradaTexto =>
      'Vuelve a iniciar sesión para seguir. Tu foto no se perdió.';

  @override
  String get errSinRedTitulo => 'No hay conexión con el servidor';

  @override
  String get errSinRedTexto =>
      'Revisa tu red o la URL de la API en Configuración.';

  @override
  String get errTiempoTitulo => 'El servidor tardó demasiado';

  @override
  String get errTiempoTexto => 'Pasaron 30 s sin respuesta. Puedes reintentar.';

  @override
  String get errImagenGrandeTitulo => 'La foto supera el tamaño permitido';

  @override
  String errImagenGrandeTexto(int lado) {
    return 'El máximo es $lado px por lado. Podemos reducirla y enviarla.';
  }

  @override
  String get errArchivoGrandeTitulo => 'El archivo pesa demasiado';

  @override
  String get errFormatoTitulo => 'Este archivo no es una imagen';

  @override
  String get errFormatoTexto => 'Solo aceptamos JPG, PNG y WEBP.';

  @override
  String get errParametroTitulo => 'Filtro o nivel no permitido';

  @override
  String get errColaLlenaTitulo => 'El servidor está ocupado';

  @override
  String get errColaLlenaTexto =>
      'La GPU tiene la cola llena. Tu foto no se envió; reintenta en unos segundos.';

  @override
  String get errSinGpuTitulo => 'La GPU del servidor no está disponible';

  @override
  String get errSinGpuTexto =>
      'No procesamos en CPU para no darte un resultado distinto. Avisa a quien administra el servidor.';

  @override
  String get errNoEncontradoTitulo => 'No lo encontramos';

  @override
  String get errDesconocidoTitulo => 'Algo salió mal';

  @override
  String get cancelar => 'Cancelar';

  @override
  String get siguiente => 'Siguiente';

  @override
  String get listo => 'Listo';

  @override
  String get entendido => 'Entendido';

  @override
  String get navInicio => 'Inicio';

  @override
  String get navBuscar => 'Buscar';

  @override
  String get navNueva => 'Nueva publicación';

  @override
  String get navPerfil => 'Perfil';

  @override
  String get buscarHint => 'Buscar por usuario o nombre';

  @override
  String get buscarInicial => 'Busca estudiantes por usuario o nombre';

  @override
  String get buscarSinResultados =>
      'No encontramos estudiantes con esa búsqueda.';

  @override
  String get actividad => 'Actividad';

  @override
  String get opciones => 'Opciones';

  @override
  String get reportarPublicacion => 'Reportar publicación';

  @override
  String get verPerfil => 'Ver perfil';

  @override
  String get editarDescripcion => 'Editar descripción';

  @override
  String get verDetallesEdicion => 'Ver detalles de la edición';

  @override
  String get eliminarPublicacion => 'Eliminar publicación';

  @override
  String get reporteEnviadoTitulo => 'Gracias por avisarnos';

  @override
  String get reportePublicacionTexto =>
      'Revisaremos esta publicación en menos de 24 horas. Tu reporte es anónimo.';

  @override
  String get reportePerfilTexto =>
      'Revisaremos este perfil en menos de 24 horas. Tu reporte es anónimo.';

  @override
  String get meGustaAccion => 'Me gusta';

  @override
  String get comentar => 'Comentar';

  @override
  String get descargar => 'Descargar';

  @override
  String get guardadaEnGaleria => 'Guardada en tu galería';

  @override
  String get noSePudoGuardar => 'No se pudo guardar la foto';

  @override
  String get eliminarPublicacionTitulo => '¿Eliminar la publicación?';

  @override
  String get eliminarPublicacionTexto =>
      'Ya no aparecerá en el feed ni en tu perfil. La imagen sigue en tu historial de ediciones.';

  @override
  String get eliminarPublicacionAceptar => 'Sí, eliminar';

  @override
  String get publicacionEliminada => 'Publicación eliminada';

  @override
  String get publicacion => 'Publicación';

  @override
  String get eligeFoto => 'Elige una foto para empezar';

  @override
  String get galeria => 'Galería';

  @override
  String get camara => 'Cámara';

  @override
  String get recientes => 'Recientes';

  @override
  String get permitirFotos => 'Permitir acceso a tus fotos';

  @override
  String get permisoFotosTexto =>
      'UPSGlam necesita ver tus fotos para que elijas cuál publicar.';

  @override
  String get abrirAjustes => 'Abrir ajustes';

  @override
  String get galeriaVacia => 'No hay fotos en tu galería';

  @override
  String get otraCarpeta => 'Buscar en otra carpeta';

  @override
  String limitesFoto(int mb, int lado) {
    return 'JPG o PNG · hasta $mb MB · hasta $lado px por lado. Si es más grande, la reducimos antes de enviarla.';
  }

  @override
  String get original => 'Original';

  @override
  String get nivelBajo => 'Bajo';

  @override
  String get nivelMedio => 'Medio';

  @override
  String get nivelAlto => 'Alto';

  @override
  String get aplicar => 'Aplicar';

  @override
  String get aplicando => 'Aplicando…';

  @override
  String get cambiarFoto => 'Cambiar foto';

  @override
  String get verOriginal => 'Ver original';

  @override
  String get estadoOriginal => 'Desliza o toca un filtro';

  @override
  String get estadoSinAplicar => 'Elige un filtro en la ruleta';

  @override
  String get estadoAplicando => 'Aplicando filtro en la GPU…';

  @override
  String get estadoListo => 'Listo';

  @override
  String estadoListoMs(String ms) {
    return 'Listo · kernel $ms';
  }

  @override
  String get reducirYEnviar => 'Reducir y enviar';

  @override
  String get elegirOtraFoto => 'Elegir otra foto';

  @override
  String get volverAIniciarSesion => 'Iniciar sesión';

  @override
  String get descripcionHint => 'Escribe una descripción…';

  @override
  String get filtroAplicado => 'Filtro aplicado';

  @override
  String get guardarCopia => 'Guardar copia en el teléfono';

  @override
  String get metricasGpu => 'Métricas de GPU';

  @override
  String get compartir => 'Compartir';

  @override
  String get publicando => 'Publicando…';

  @override
  String get publicado => 'Publicado';

  @override
  String get tipoPublicacion => 'Publicación';

  @override
  String get tipoHistoria => 'Tu historia';

  @override
  String get publicarHistoria => 'Compartir en tu historia';

  @override
  String get historiaCompartida => 'Añadido a tu historia';

  @override
  String get tuHistoria => 'Tu historia';

  @override
  String get historiasError =>
      'No se pudieron cargar las historias · Reintentar';

  @override
  String get historiaCerrar => 'Cerrar historia';

  @override
  String get historiaSinVistas => 'Aún nadie ha visto esta historia';

  @override
  String historiaVistoPor(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Visto por $n personas',
      one: 'Visto por 1 persona',
      zero: 'Visto por 0',
    );
    return '$_temp0';
  }

  @override
  String get historiaEliminar => 'Eliminar historia';

  @override
  String get historiaEliminarTitulo => '¿Eliminar esta historia?';

  @override
  String get historiaEliminarTexto =>
      'Ya no estará disponible para tus seguidores.';

  @override
  String get historiaEliminada => 'Historia eliminada';

  @override
  String get comentarios => 'Comentarios';

  @override
  String get enVivo => 'En vivo';

  @override
  String get agregarComentario => 'Agrega un comentario…';

  @override
  String get publicar => 'Publicar';

  @override
  String get sinComentariosTitulo => 'Aún no hay comentarios';

  @override
  String get sinComentariosTexto => 'Sé la primera persona en comentar.';

  @override
  String publicacionesCuenta(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'publicaciones',
      one: 'publicación',
    );
    return '$_temp0';
  }

  @override
  String edicionesCuenta(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'ediciones',
      one: 'edición',
    );
    return '$_temp0';
  }

  @override
  String get editarPerfil => 'Editar perfil';

  @override
  String get seguidores => 'Seguidores';

  @override
  String get seguidos => 'Seguidos';

  @override
  String get seguir => 'Seguir';

  @override
  String get siguiendo => 'Siguiendo';

  @override
  String get sinSeguidores => 'Aún no tiene seguidores.';

  @override
  String get sinSeguidos => 'Aún no sigue a nadie.';

  @override
  String get tuCarreraSede => 'Tu carrera y sede';

  @override
  String get eligeCarrera => 'Elige tu carrera';

  @override
  String get buscarCarrera => 'Buscar carrera';

  @override
  String get sede => 'Sede';

  @override
  String get seleccionaSede => 'Selecciona tu sede';

  @override
  String get sedeCuenca => 'Cuenca';

  @override
  String get sedeQuito => 'Quito';

  @override
  String get sedeGuayaquil => 'Guayaquil';

  @override
  String get masTarde => 'Más tarde';

  @override
  String get guardando => 'Guardando…';

  @override
  String get editarCarreraSede => 'Editar carrera y sede';

  @override
  String get sinPublicacionesTitulo => 'Aún no hay publicaciones';

  @override
  String get sinPublicacionesMias =>
      'Cuando compartas una foto, aparecerá aquí.';

  @override
  String get sinEdicionesTitulo => 'Aún no hay ediciones';

  @override
  String get sinEdicionesTexto =>
      'Cada foto que pasa por la GPU queda aquí, aunque no la publiques.';

  @override
  String get estadoPublicada => 'Publicada';

  @override
  String get estadoSinPublicar => 'Sin publicar';

  @override
  String get estadoFallida => 'Fallida';

  @override
  String get estadoEnCurso => 'En curso';

  @override
  String get reportarPerfil => 'Reportar perfil';

  @override
  String bloquearUsuario(String usuario) {
    return 'Bloquear a $usuario';
  }

  @override
  String get desbloquear => 'Desbloquear';

  @override
  String get bloqueadoTitulo => 'Usuario bloqueado';

  @override
  String get bloqueadoTexto =>
      'Ya no verás sus publicaciones y no podrá comentar las tuyas. Puedes desbloquearlo en Configuración.';

  @override
  String get perfilBloqueadoAviso => 'Bloqueaste a esta cuenta';

  @override
  String get cambiarFotoPerfil => 'Cambiar foto de perfil';

  @override
  String get nombre => 'Nombre';

  @override
  String get usuario => 'Usuario';

  @override
  String get biografia => 'Biografía';

  @override
  String get correoNoEditable =>
      'El correo no se puede cambiar. Tu nombre de usuario debe ser único.';

  @override
  String get perfilGuardado => 'Perfil actualizado';

  @override
  String get detallesEdicion => 'Detalles de la edición';

  @override
  String get antes => 'Antes';

  @override
  String get despues => 'Después';

  @override
  String get filtro => 'Filtro';

  @override
  String get nivel => 'Nivel';

  @override
  String get fecha => 'Fecha';

  @override
  String get estado => 'Estado';

  @override
  String get modoDesarrollador => 'MODO DESARROLLADOR';

  @override
  String get imagen => 'Imagen';

  @override
  String get bloque => 'Bloque';

  @override
  String get grid => 'Grid';

  @override
  String get hilosLanzados => 'Hilos lanzados';

  @override
  String get tiempoKernel => 'Tiempo kernel';

  @override
  String get transferencias => 'Transferencias CPU↔GPU';

  @override
  String get tiempoGpu => 'Tiempo GPU total';

  @override
  String get esperaCola => 'Espera en cola';

  @override
  String get tiempoServicio => 'Tiempo total del servicio';

  @override
  String get verPublicacion => 'Ver publicación';

  @override
  String get solicitud => 'Solicitud';

  @override
  String get noDisponible => 'no disponible';

  @override
  String get hoy => 'Hoy';

  @override
  String get estaSemana => 'Esta semana';

  @override
  String get anteriores => 'Anteriores';

  @override
  String get actLike => 'le dio me gusta a tu publicación.';

  @override
  String get notifSeguidor => 'empezó a seguirte.';

  @override
  String actSeguidor(String tiempo) {
    return 'empezó a seguirte · hace $tiempo';
  }

  @override
  String actComentario(String texto) {
    return 'comentó: «$texto»';
  }

  @override
  String actListo(String filtro) {
    return 'Tu foto con $filtro ya está lista.';
  }

  @override
  String get actFallido => 'No pudimos editar tu foto.';

  @override
  String get sinActividadTitulo => 'Aún no hay actividad';

  @override
  String get sinActividadTexto =>
      'Aquí verás quién te sigue, los me gusta, los comentarios y cuándo tus fotos salen de la GPU.';

  @override
  String get cuenta => 'CUENTA';

  @override
  String get cambiarContrasena => 'Cambiar contraseña';

  @override
  String get enlaceContrasenaEnviado =>
      'Te enviamos un enlace a tu correo para cambiarla.';

  @override
  String get nuevaContrasena => 'Nueva contraseña';

  @override
  String get contrasenaActualizada => 'Listo, tu contraseña cambió.';

  @override
  String get preferencias => 'PREFERENCIAS';

  @override
  String get guardarCopiaPublicar => 'Guardar copia al publicar';

  @override
  String get privacidad => 'PRIVACIDAD Y SEGURIDAD';

  @override
  String get usuariosBloqueados => 'Usuarios bloqueados';

  @override
  String get sinBloqueados => 'No has bloqueado a nadie.';

  @override
  String get informacion => 'INFORMACIÓN';

  @override
  String get eliminarCuenta => 'Eliminar cuenta';

  @override
  String get eliminarCuentaTitulo => '¿Eliminar tu cuenta?';

  @override
  String get eliminarCuentaTexto =>
      'Se borrarán tu perfil, tus fotos, publicaciones, comentarios y me gusta. No se puede deshacer.';

  @override
  String get eliminarDefinitivamente => 'Eliminar definitivamente';

  @override
  String get opcionesDesarrollador => 'OPCIONES DE DESARROLLADOR';

  @override
  String get mostrarMetricas => 'Mostrar métricas de GPU';

  @override
  String get haceAhora => 'Ahora';

  @override
  String haceMin(int n) {
    return 'Hace $n min';
  }

  @override
  String haceH(int n) {
    return 'Hace $n h';
  }

  @override
  String haceD(int n) {
    return 'Hace $n d';
  }

  @override
  String get cortoAhora => 'ahora';

  @override
  String cortoMin(int n) {
    return '$n min';
  }

  @override
  String cortoH(int n) {
    return '$n h';
  }

  @override
  String cortoD(int n) {
    return '$n d';
  }

  @override
  String cortoSem(int n) {
    return '$n sem';
  }

  @override
  String get errNoPermitidoTitulo => 'No puedes hacer eso';

  @override
  String get errConflictoTitulo => 'Esa foto ya está publicada';

  @override
  String get usuarioNoValido =>
      'De 3 a 30 caracteres: minúsculas, números, _ y punto';

  @override
  String get camaraNormal => 'Normal';

  @override
  String get camaraCerrar => 'Cerrar cámara';

  @override
  String get camaraGirar => 'Girar cámara';

  @override
  String get camaraFlash => 'Flash';

  @override
  String camaraDisparar(String filtro) {
    return 'Tomar foto con $filtro';
  }

  @override
  String get camaraSinPermisoTitulo => 'UPSGlam no puede usar la cámara';

  @override
  String get camaraSinPermisoTexto =>
      'Activa el permiso de cámara en los ajustes del teléfono o elige una foto de la galería.';

  @override
  String get camaraImagenPrueba => 'Sin cámara: imagen de prueba';

  @override
  String camaraGpuEnVivo(int ms) {
    return 'GPU · $ms ms';
  }

  @override
  String get camaraGpuEsperando => 'GPU · cargando';

  @override
  String get camaraGpuNoDisponible => 'Sin GPU · local';

  @override
  String selloGpu(String ms) {
    return '⚡ GPU · $ms ms';
  }

  @override
  String get selloGpuTitulo => 'Así se procesó tu foto';

  @override
  String get selloGpuPasoFoto => 'La foto viaja al servicio GPU';

  @override
  String selloGpuPasoKernel(String filtro) {
    return 'Filtro $filtro en bloques de 16×16 (un hilo por píxel)';
  }

  @override
  String selloGpuPasoMetricas(String kernel, String gpuTotal) {
    return 'Kernel: $kernel ms · GPU total: $gpuTotal ms';
  }

  @override
  String get selloGpuPasoTelefono => 'Vuelve al teléfono';

  @override
  String get selloGpuDetalleTecnico => 'Ver detalle técnico';

  @override
  String get tuGpu => 'TU GPU';

  @override
  String estadisticasResumen(
    int procesadas,
    String gpu,
    String filtro,
    int likes,
  ) {
    return 'Has procesado $procesadas fotos · $gpu ms de GPU en total · Tu filtro favorito: $filtro · $likes likes recibidos';
  }

  @override
  String get estadisticasError => 'No se pudieron cargar tus estadísticas.';

  @override
  String get sinFiltroFavorito => 'aún sin filtro';

  @override
  String get filtroPredeterminado => 'Filtro predeterminado';

  @override
  String get tema => 'Tema';

  @override
  String get temaClaro => 'Claro';

  @override
  String get temaOscuro => 'Oscuro';

  @override
  String get temaSistema => 'Del sistema';

  @override
  String get comoFunciona => 'Cómo funciona';

  @override
  String get comoFuncionaPasoFoto => 'Tu foto viaja al servidor.';

  @override
  String get comoFuncionaPasoGpu =>
      'La GPU la divide en bloques de 16×16 y cada hilo calcula un píxel.';

  @override
  String get comoFuncionaPasoRegreso => 'Vuelve a tu teléfono en milisegundos.';

  @override
  String get comoFuncionaCola =>
      'Si la cola está llena, el servidor responde «ocupado» para que puedas reintentar; no te hace esperar sin fin.';

  @override
  String get historiaActiva => 'Historia';

  @override
  String get compartirPerfil => 'Compartir perfil';

  @override
  String get perfilCopiado =>
      'Perfil copiado: pégalo donde quieras compartirlo';

  @override
  String textoCompartirPerfil(String usuario) {
    return 'Mira el perfil de @$usuario en UPSGlam';
  }

  @override
  String get descubrirPersonas => 'Descubrir personas';

  @override
  String get nuevaHistoriaCorta => 'Nueva';

  @override
  String get buscarAjustes => 'Buscar';

  @override
  String get tuCuenta => 'Tu cuenta';

  @override
  String get editarPerfilTexto => 'Foto, nombre, bio, carrera y sede';

  @override
  String get contrasenaTexto => 'Cambia la contraseña de tu cuenta UPS';

  @override
  String get comoUsas => 'Cómo usas UPSGlam';

  @override
  String get tuActividadGpu => 'Tu actividad en la GPU';

  @override
  String get notificaciones => 'Notificaciones';

  @override
  String get notificacionesTexto => 'Likes, comentarios y seguidores nuevos';

  @override
  String get inicioSesion => 'Inicio de sesión';

  @override
  String get sinAjustes => 'No hay ajustes con ese nombre.';

  @override
  String get nuevaDestacada => 'Nueva destacada';

  @override
  String get crear => 'Crear';

  @override
  String get nombreDestacada => 'Nombre de la destacada';

  @override
  String get nombreDestacadaEjemplo => 'Campus, Viajes, GPU…';

  @override
  String get sinHistoriasArchivo => 'Aún no tienes historias';

  @override
  String get sinHistoriasArchivoTexto =>
      'Sube una historia y luego destácala para que quede fija en tu perfil.';

  @override
  String get subirHistoria => 'Subir una historia';

  @override
  String get eliminarDestacada => 'Eliminar destacada';

  @override
  String get eliminarDestacadaTexto =>
      'Se quita de tu perfil. Tus historias no se borran.';

  @override
  String eligeHistorias(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n historias elegidas',
      one: '1 historia elegida',
      zero: 'Elige las historias que quieres destacar',
    );
    return '$_temp0';
  }
}
