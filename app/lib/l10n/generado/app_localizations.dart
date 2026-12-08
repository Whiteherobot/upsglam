import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generado/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('es')];

  /// No description provided for @appNombre.
  ///
  /// In es, this message translates to:
  /// **'UPSGlam'**
  String get appNombre;

  /// No description provided for @iniciarSesionTitulo.
  ///
  /// In es, this message translates to:
  /// **'Comparte tus fotos con filtros hechos en la GPU.'**
  String get iniciarSesionTitulo;

  /// No description provided for @correo.
  ///
  /// In es, this message translates to:
  /// **'Correo'**
  String get correo;

  /// No description provided for @contrasena.
  ///
  /// In es, this message translates to:
  /// **'Contraseña'**
  String get contrasena;

  /// No description provided for @repetirContrasena.
  ///
  /// In es, this message translates to:
  /// **'Repite la contraseña'**
  String get repetirContrasena;

  /// No description provided for @nombreCompleto.
  ///
  /// In es, this message translates to:
  /// **'Nombre completo'**
  String get nombreCompleto;

  /// No description provided for @nombreUsuario.
  ///
  /// In es, this message translates to:
  /// **'Nombre de usuario'**
  String get nombreUsuario;

  /// No description provided for @entrar.
  ///
  /// In es, this message translates to:
  /// **'Entrar'**
  String get entrar;

  /// No description provided for @olvideContrasena.
  ///
  /// In es, this message translates to:
  /// **'¿Olvidaste tu contraseña?'**
  String get olvideContrasena;

  /// No description provided for @sinCuenta.
  ///
  /// In es, this message translates to:
  /// **'¿No tienes cuenta?'**
  String get sinCuenta;

  /// No description provided for @registrate.
  ///
  /// In es, this message translates to:
  /// **'Regístrate'**
  String get registrate;

  /// No description provided for @conCuenta.
  ///
  /// In es, this message translates to:
  /// **'¿Ya tienes cuenta?'**
  String get conCuenta;

  /// No description provided for @iniciaSesion.
  ///
  /// In es, this message translates to:
  /// **'Inicia sesión'**
  String get iniciaSesion;

  /// No description provided for @crearCuentaTitulo.
  ///
  /// In es, this message translates to:
  /// **'Crea tu cuenta'**
  String get crearCuentaTitulo;

  /// No description provided for @crearCuentaSubtitulo.
  ///
  /// In es, this message translates to:
  /// **'Usa tu correo para entrar a UPSGlam.'**
  String get crearCuentaSubtitulo;

  /// No description provided for @registrarme.
  ///
  /// In es, this message translates to:
  /// **'Registrarme'**
  String get registrarme;

  /// No description provided for @registroNota.
  ///
  /// In es, this message translates to:
  /// **'Al crear tu cuenta, podrás completar tu carrera y sede.'**
  String get registroNota;

  /// No description provided for @correoUpsNoInstitucional.
  ///
  /// In es, this message translates to:
  /// **'Usa tu correo institucional de la UPS'**
  String get correoUpsNoInstitucional;

  /// No description provided for @recuperarTitulo.
  ///
  /// In es, this message translates to:
  /// **'Recupera tu contraseña'**
  String get recuperarTitulo;

  /// No description provided for @recuperarTexto.
  ///
  /// In es, this message translates to:
  /// **'Te enviaremos un enlace a tu correo para crear una nueva.'**
  String get recuperarTexto;

  /// No description provided for @enviarEnlace.
  ///
  /// In es, this message translates to:
  /// **'Enviar enlace'**
  String get enviarEnlace;

  /// No description provided for @enlaceEnviado.
  ///
  /// In es, this message translates to:
  /// **'Listo. Revisa tu correo.'**
  String get enlaceEnviado;

  /// No description provided for @campoObligatorio.
  ///
  /// In es, this message translates to:
  /// **'Este campo es obligatorio'**
  String get campoObligatorio;

  /// No description provided for @correoNoValido.
  ///
  /// In es, this message translates to:
  /// **'Escribe un correo válido'**
  String get correoNoValido;

  /// No description provided for @contrasenaCorta.
  ///
  /// In es, this message translates to:
  /// **'Mínimo 8 caracteres'**
  String get contrasenaCorta;

  /// No description provided for @contrasenasDistintas.
  ///
  /// In es, this message translates to:
  /// **'Las contraseñas no coinciden'**
  String get contrasenasDistintas;

  /// No description provided for @modoDatosFalsos.
  ///
  /// In es, this message translates to:
  /// **'Modo de prueba: datos falsos, sin backend'**
  String get modoDatosFalsos;

  /// No description provided for @feedVacioTitulo.
  ///
  /// In es, this message translates to:
  /// **'Aún no hay fotos'**
  String get feedVacioTitulo;

  /// No description provided for @feedVacioTexto.
  ///
  /// In es, this message translates to:
  /// **'Cuando alguien de la comunidad publique, aparecerá aquí al instante. Puedes ser la primera persona.'**
  String get feedVacioTexto;

  /// No description provided for @subirPrimeraFoto.
  ///
  /// In es, this message translates to:
  /// **'Subir mi primera foto'**
  String get subirPrimeraFoto;

  /// No description provided for @feedTodaUps.
  ///
  /// In es, this message translates to:
  /// **'Toda la UPS'**
  String get feedTodaUps;

  /// No description provided for @feedMiSede.
  ///
  /// In es, this message translates to:
  /// **'Mi sede'**
  String get feedMiSede;

  /// No description provided for @feedMiCarrera.
  ///
  /// In es, this message translates to:
  /// **'Mi carrera'**
  String get feedMiCarrera;

  /// No description provided for @meGusta.
  ///
  /// In es, this message translates to:
  /// **'{n, plural, =1{1 Me gusta} other{{n} Me gusta}}'**
  String meGusta(int n);

  /// No description provided for @verComentarios.
  ///
  /// In es, this message translates to:
  /// **'{n, plural, =0{Sin comentarios} =1{Ver el comentario} other{Ver los {n} comentarios}}'**
  String verComentarios(int n);

  /// No description provided for @configuracion.
  ///
  /// In es, this message translates to:
  /// **'Configuración'**
  String get configuracion;

  /// No description provided for @servidor.
  ///
  /// In es, this message translates to:
  /// **'SERVIDOR'**
  String get servidor;

  /// No description provided for @urlApi.
  ///
  /// In es, this message translates to:
  /// **'URL de la API'**
  String get urlApi;

  /// No description provided for @urlNoValida.
  ///
  /// In es, this message translates to:
  /// **'Escribe una URL como http://192.168.1.50:8080'**
  String get urlNoValida;

  /// No description provided for @probar.
  ///
  /// In es, this message translates to:
  /// **'Probar'**
  String get probar;

  /// No description provided for @guardar.
  ///
  /// In es, this message translates to:
  /// **'Guardar'**
  String get guardar;

  /// No description provided for @guardado.
  ///
  /// In es, this message translates to:
  /// **'Guardado'**
  String get guardado;

  /// No description provided for @conectado.
  ///
  /// In es, this message translates to:
  /// **'Conectado · responde en {ms} ms'**
  String conectado(int ms);

  /// No description provided for @gpuNoDisponibleServidor.
  ///
  /// In es, this message translates to:
  /// **'El backend responde, pero la GPU no está disponible'**
  String get gpuNoDisponibleServidor;

  /// No description provided for @sesion.
  ///
  /// In es, this message translates to:
  /// **'SESIÓN'**
  String get sesion;

  /// No description provided for @version.
  ///
  /// In es, this message translates to:
  /// **'Versión'**
  String get version;

  /// No description provided for @cerrarSesion.
  ///
  /// In es, this message translates to:
  /// **'Cerrar sesión'**
  String get cerrarSesion;

  /// No description provided for @modoDesarrolladorActivo.
  ///
  /// In es, this message translates to:
  /// **'Modo desarrollador activado: verás las métricas GPU'**
  String get modoDesarrolladorActivo;

  /// No description provided for @reintentar.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get reintentar;

  /// No description provided for @sinConexionTitulo.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión'**
  String get sinConexionTitulo;

  /// No description provided for @sinConexionTexto.
  ///
  /// In es, this message translates to:
  /// **'Revisa tu Wi-Fi o datos. Lo que ya cargaste sigue aquí.'**
  String get sinConexionTexto;

  /// No description provided for @errSesionExpiradaTitulo.
  ///
  /// In es, this message translates to:
  /// **'Tu sesión expiró'**
  String get errSesionExpiradaTitulo;

  /// No description provided for @errSesionExpiradaTexto.
  ///
  /// In es, this message translates to:
  /// **'Vuelve a iniciar sesión para seguir. Tu foto no se perdió.'**
  String get errSesionExpiradaTexto;

  /// No description provided for @errSinRedTitulo.
  ///
  /// In es, this message translates to:
  /// **'No hay conexión con el servidor'**
  String get errSinRedTitulo;

  /// No description provided for @errSinRedTexto.
  ///
  /// In es, this message translates to:
  /// **'Revisa tu red o la URL de la API en Configuración.'**
  String get errSinRedTexto;

  /// No description provided for @errTiempoTitulo.
  ///
  /// In es, this message translates to:
  /// **'El servidor tardó demasiado'**
  String get errTiempoTitulo;

  /// No description provided for @errTiempoTexto.
  ///
  /// In es, this message translates to:
  /// **'Pasaron 30 s sin respuesta. Puedes reintentar.'**
  String get errTiempoTexto;

  /// No description provided for @errImagenGrandeTitulo.
  ///
  /// In es, this message translates to:
  /// **'La foto supera el tamaño permitido'**
  String get errImagenGrandeTitulo;

  /// No description provided for @errImagenGrandeTexto.
  ///
  /// In es, this message translates to:
  /// **'El máximo es {lado} px por lado. Podemos reducirla y enviarla.'**
  String errImagenGrandeTexto(int lado);

  /// No description provided for @errArchivoGrandeTitulo.
  ///
  /// In es, this message translates to:
  /// **'El archivo pesa demasiado'**
  String get errArchivoGrandeTitulo;

  /// No description provided for @errFormatoTitulo.
  ///
  /// In es, this message translates to:
  /// **'Este archivo no es una imagen'**
  String get errFormatoTitulo;

  /// No description provided for @errFormatoTexto.
  ///
  /// In es, this message translates to:
  /// **'Solo aceptamos JPG, PNG y WEBP.'**
  String get errFormatoTexto;

  /// No description provided for @errParametroTitulo.
  ///
  /// In es, this message translates to:
  /// **'Filtro o nivel no permitido'**
  String get errParametroTitulo;

  /// No description provided for @errColaLlenaTitulo.
  ///
  /// In es, this message translates to:
  /// **'El servidor está ocupado'**
  String get errColaLlenaTitulo;

  /// No description provided for @errColaLlenaTexto.
  ///
  /// In es, this message translates to:
  /// **'La GPU tiene la cola llena. Tu foto no se envió; reintenta en unos segundos.'**
  String get errColaLlenaTexto;

  /// No description provided for @errSinGpuTitulo.
  ///
  /// In es, this message translates to:
  /// **'La GPU del servidor no está disponible'**
  String get errSinGpuTitulo;

  /// No description provided for @errSinGpuTexto.
  ///
  /// In es, this message translates to:
  /// **'No procesamos en CPU para no darte un resultado distinto. Avisa a quien administra el servidor.'**
  String get errSinGpuTexto;

  /// No description provided for @errNoEncontradoTitulo.
  ///
  /// In es, this message translates to:
  /// **'No lo encontramos'**
  String get errNoEncontradoTitulo;

  /// No description provided for @errDesconocidoTitulo.
  ///
  /// In es, this message translates to:
  /// **'Algo salió mal'**
  String get errDesconocidoTitulo;

  /// No description provided for @cancelar.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get cancelar;

  /// No description provided for @siguiente.
  ///
  /// In es, this message translates to:
  /// **'Siguiente'**
  String get siguiente;

  /// No description provided for @listo.
  ///
  /// In es, this message translates to:
  /// **'Listo'**
  String get listo;

  /// No description provided for @entendido.
  ///
  /// In es, this message translates to:
  /// **'Entendido'**
  String get entendido;

  /// No description provided for @navInicio.
  ///
  /// In es, this message translates to:
  /// **'Inicio'**
  String get navInicio;

  /// No description provided for @navBuscar.
  ///
  /// In es, this message translates to:
  /// **'Buscar'**
  String get navBuscar;

  /// No description provided for @navNueva.
  ///
  /// In es, this message translates to:
  /// **'Nueva publicación'**
  String get navNueva;

  /// No description provided for @navPerfil.
  ///
  /// In es, this message translates to:
  /// **'Perfil'**
  String get navPerfil;

  /// No description provided for @buscarHint.
  ///
  /// In es, this message translates to:
  /// **'Buscar por usuario o nombre'**
  String get buscarHint;

  /// No description provided for @buscarInicial.
  ///
  /// In es, this message translates to:
  /// **'Busca estudiantes por usuario o nombre'**
  String get buscarInicial;

  /// No description provided for @buscarSinResultados.
  ///
  /// In es, this message translates to:
  /// **'No encontramos estudiantes con esa búsqueda.'**
  String get buscarSinResultados;

  /// No description provided for @actividad.
  ///
  /// In es, this message translates to:
  /// **'Actividad'**
  String get actividad;

  /// No description provided for @opciones.
  ///
  /// In es, this message translates to:
  /// **'Opciones'**
  String get opciones;

  /// No description provided for @reportarPublicacion.
  ///
  /// In es, this message translates to:
  /// **'Reportar publicación'**
  String get reportarPublicacion;

  /// No description provided for @verPerfil.
  ///
  /// In es, this message translates to:
  /// **'Ver perfil'**
  String get verPerfil;

  /// No description provided for @editarDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Editar descripción'**
  String get editarDescripcion;

  /// No description provided for @verDetallesEdicion.
  ///
  /// In es, this message translates to:
  /// **'Ver detalles de la edición'**
  String get verDetallesEdicion;

  /// No description provided for @eliminarPublicacion.
  ///
  /// In es, this message translates to:
  /// **'Eliminar publicación'**
  String get eliminarPublicacion;

  /// No description provided for @reporteEnviadoTitulo.
  ///
  /// In es, this message translates to:
  /// **'Gracias por avisarnos'**
  String get reporteEnviadoTitulo;

  /// No description provided for @reportePublicacionTexto.
  ///
  /// In es, this message translates to:
  /// **'Revisaremos esta publicación en menos de 24 horas. Tu reporte es anónimo.'**
  String get reportePublicacionTexto;

  /// No description provided for @reportePerfilTexto.
  ///
  /// In es, this message translates to:
  /// **'Revisaremos este perfil en menos de 24 horas. Tu reporte es anónimo.'**
  String get reportePerfilTexto;

  /// No description provided for @meGustaAccion.
  ///
  /// In es, this message translates to:
  /// **'Me gusta'**
  String get meGustaAccion;

  /// No description provided for @comentar.
  ///
  /// In es, this message translates to:
  /// **'Comentar'**
  String get comentar;

  /// No description provided for @descargar.
  ///
  /// In es, this message translates to:
  /// **'Descargar'**
  String get descargar;

  /// No description provided for @guardadaEnGaleria.
  ///
  /// In es, this message translates to:
  /// **'Guardada en tu galería'**
  String get guardadaEnGaleria;

  /// No description provided for @noSePudoGuardar.
  ///
  /// In es, this message translates to:
  /// **'No se pudo guardar la foto'**
  String get noSePudoGuardar;

  /// No description provided for @eliminarPublicacionTitulo.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar la publicación?'**
  String get eliminarPublicacionTitulo;

  /// No description provided for @eliminarPublicacionTexto.
  ///
  /// In es, this message translates to:
  /// **'Ya no aparecerá en el feed ni en tu perfil. La imagen sigue en tu historial de ediciones.'**
  String get eliminarPublicacionTexto;

  /// No description provided for @eliminarPublicacionAceptar.
  ///
  /// In es, this message translates to:
  /// **'Sí, eliminar'**
  String get eliminarPublicacionAceptar;

  /// No description provided for @publicacionEliminada.
  ///
  /// In es, this message translates to:
  /// **'Publicación eliminada'**
  String get publicacionEliminada;

  /// No description provided for @publicacion.
  ///
  /// In es, this message translates to:
  /// **'Publicación'**
  String get publicacion;

  /// No description provided for @eligeFoto.
  ///
  /// In es, this message translates to:
  /// **'Elige una foto para empezar'**
  String get eligeFoto;

  /// No description provided for @galeria.
  ///
  /// In es, this message translates to:
  /// **'Galería'**
  String get galeria;

  /// No description provided for @camara.
  ///
  /// In es, this message translates to:
  /// **'Cámara'**
  String get camara;

  /// No description provided for @recientes.
  ///
  /// In es, this message translates to:
  /// **'Recientes'**
  String get recientes;

  /// No description provided for @permitirFotos.
  ///
  /// In es, this message translates to:
  /// **'Permitir acceso a tus fotos'**
  String get permitirFotos;

  /// No description provided for @permisoFotosTexto.
  ///
  /// In es, this message translates to:
  /// **'UPSGlam necesita ver tus fotos para que elijas cuál publicar.'**
  String get permisoFotosTexto;

  /// No description provided for @abrirAjustes.
  ///
  /// In es, this message translates to:
  /// **'Abrir ajustes'**
  String get abrirAjustes;

  /// No description provided for @galeriaVacia.
  ///
  /// In es, this message translates to:
  /// **'No hay fotos en tu galería'**
  String get galeriaVacia;

  /// No description provided for @otraCarpeta.
  ///
  /// In es, this message translates to:
  /// **'Buscar en otra carpeta'**
  String get otraCarpeta;

  /// No description provided for @limitesFoto.
  ///
  /// In es, this message translates to:
  /// **'JPG o PNG · hasta {mb} MB · hasta {lado} px por lado. Si es más grande, la reducimos antes de enviarla.'**
  String limitesFoto(int mb, int lado);

  /// No description provided for @original.
  ///
  /// In es, this message translates to:
  /// **'Original'**
  String get original;

  /// No description provided for @nivelBajo.
  ///
  /// In es, this message translates to:
  /// **'Bajo'**
  String get nivelBajo;

  /// No description provided for @nivelMedio.
  ///
  /// In es, this message translates to:
  /// **'Medio'**
  String get nivelMedio;

  /// No description provided for @nivelAlto.
  ///
  /// In es, this message translates to:
  /// **'Alto'**
  String get nivelAlto;

  /// No description provided for @aplicar.
  ///
  /// In es, this message translates to:
  /// **'Aplicar'**
  String get aplicar;

  /// No description provided for @aplicando.
  ///
  /// In es, this message translates to:
  /// **'Aplicando…'**
  String get aplicando;

  /// No description provided for @cambiarFoto.
  ///
  /// In es, this message translates to:
  /// **'Cambiar foto'**
  String get cambiarFoto;

  /// No description provided for @verOriginal.
  ///
  /// In es, this message translates to:
  /// **'Ver original'**
  String get verOriginal;

  /// No description provided for @estadoOriginal.
  ///
  /// In es, this message translates to:
  /// **'Desliza o toca un filtro'**
  String get estadoOriginal;

  /// No description provided for @estadoSinAplicar.
  ///
  /// In es, this message translates to:
  /// **'Elige un filtro en la ruleta'**
  String get estadoSinAplicar;

  /// No description provided for @estadoAplicando.
  ///
  /// In es, this message translates to:
  /// **'Aplicando filtro en la GPU…'**
  String get estadoAplicando;

  /// No description provided for @estadoListo.
  ///
  /// In es, this message translates to:
  /// **'Listo'**
  String get estadoListo;

  /// No description provided for @estadoListoMs.
  ///
  /// In es, this message translates to:
  /// **'Listo · kernel {ms}'**
  String estadoListoMs(String ms);

  /// No description provided for @reducirYEnviar.
  ///
  /// In es, this message translates to:
  /// **'Reducir y enviar'**
  String get reducirYEnviar;

  /// No description provided for @elegirOtraFoto.
  ///
  /// In es, this message translates to:
  /// **'Elegir otra foto'**
  String get elegirOtraFoto;

  /// No description provided for @volverAIniciarSesion.
  ///
  /// In es, this message translates to:
  /// **'Iniciar sesión'**
  String get volverAIniciarSesion;

  /// No description provided for @descripcionHint.
  ///
  /// In es, this message translates to:
  /// **'Escribe una descripción…'**
  String get descripcionHint;

  /// No description provided for @filtroAplicado.
  ///
  /// In es, this message translates to:
  /// **'Filtro aplicado'**
  String get filtroAplicado;

  /// No description provided for @guardarCopia.
  ///
  /// In es, this message translates to:
  /// **'Guardar copia en el teléfono'**
  String get guardarCopia;

  /// No description provided for @metricasGpu.
  ///
  /// In es, this message translates to:
  /// **'Métricas de GPU'**
  String get metricasGpu;

  /// No description provided for @compartir.
  ///
  /// In es, this message translates to:
  /// **'Compartir'**
  String get compartir;

  /// No description provided for @publicando.
  ///
  /// In es, this message translates to:
  /// **'Publicando…'**
  String get publicando;

  /// No description provided for @publicado.
  ///
  /// In es, this message translates to:
  /// **'Publicado'**
  String get publicado;

  /// No description provided for @tipoPublicacion.
  ///
  /// In es, this message translates to:
  /// **'Publicación'**
  String get tipoPublicacion;

  /// No description provided for @tipoHistoria.
  ///
  /// In es, this message translates to:
  /// **'Tu historia'**
  String get tipoHistoria;

  /// No description provided for @publicarHistoria.
  ///
  /// In es, this message translates to:
  /// **'Compartir en tu historia'**
  String get publicarHistoria;

  /// No description provided for @historiaCompartida.
  ///
  /// In es, this message translates to:
  /// **'Añadido a tu historia'**
  String get historiaCompartida;

  /// No description provided for @tuHistoria.
  ///
  /// In es, this message translates to:
  /// **'Tu historia'**
  String get tuHistoria;

  /// No description provided for @historiasError.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar las historias · Reintentar'**
  String get historiasError;

  /// No description provided for @historiaCerrar.
  ///
  /// In es, this message translates to:
  /// **'Cerrar historia'**
  String get historiaCerrar;

  /// No description provided for @historiaSinVistas.
  ///
  /// In es, this message translates to:
  /// **'Aún nadie ha visto esta historia'**
  String get historiaSinVistas;

  /// No description provided for @historiaVistoPor.
  ///
  /// In es, this message translates to:
  /// **'{n, plural, =0{Visto por 0} =1{Visto por 1 persona} other{Visto por {n} personas}}'**
  String historiaVistoPor(int n);

  /// No description provided for @historiaEliminar.
  ///
  /// In es, this message translates to:
  /// **'Eliminar historia'**
  String get historiaEliminar;

  /// No description provided for @historiaEliminarTitulo.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar esta historia?'**
  String get historiaEliminarTitulo;

  /// No description provided for @historiaEliminarTexto.
  ///
  /// In es, this message translates to:
  /// **'Ya no estará disponible para tus seguidores.'**
  String get historiaEliminarTexto;

  /// No description provided for @historiaEliminada.
  ///
  /// In es, this message translates to:
  /// **'Historia eliminada'**
  String get historiaEliminada;

  /// No description provided for @comentarios.
  ///
  /// In es, this message translates to:
  /// **'Comentarios'**
  String get comentarios;

  /// No description provided for @enVivo.
  ///
  /// In es, this message translates to:
  /// **'En vivo'**
  String get enVivo;

  /// No description provided for @agregarComentario.
  ///
  /// In es, this message translates to:
  /// **'Agrega un comentario…'**
  String get agregarComentario;

  /// No description provided for @publicar.
  ///
  /// In es, this message translates to:
  /// **'Publicar'**
  String get publicar;

  /// No description provided for @sinComentariosTitulo.
  ///
  /// In es, this message translates to:
  /// **'Aún no hay comentarios'**
  String get sinComentariosTitulo;

  /// No description provided for @sinComentariosTexto.
  ///
  /// In es, this message translates to:
  /// **'Sé la primera persona en comentar.'**
  String get sinComentariosTexto;

  /// No description provided for @publicacionesCuenta.
  ///
  /// In es, this message translates to:
  /// **'{n, plural, =1{publicación} other{publicaciones}}'**
  String publicacionesCuenta(int n);

  /// No description provided for @edicionesCuenta.
  ///
  /// In es, this message translates to:
  /// **'{n, plural, =1{edición} other{ediciones}}'**
  String edicionesCuenta(int n);

  /// No description provided for @editarPerfil.
  ///
  /// In es, this message translates to:
  /// **'Editar perfil'**
  String get editarPerfil;

  /// No description provided for @seguidores.
  ///
  /// In es, this message translates to:
  /// **'Seguidores'**
  String get seguidores;

  /// No description provided for @seguidos.
  ///
  /// In es, this message translates to:
  /// **'Seguidos'**
  String get seguidos;

  /// No description provided for @seguir.
  ///
  /// In es, this message translates to:
  /// **'Seguir'**
  String get seguir;

  /// No description provided for @siguiendo.
  ///
  /// In es, this message translates to:
  /// **'Siguiendo'**
  String get siguiendo;

  /// No description provided for @sinSeguidores.
  ///
  /// In es, this message translates to:
  /// **'Aún no tiene seguidores.'**
  String get sinSeguidores;

  /// No description provided for @sinSeguidos.
  ///
  /// In es, this message translates to:
  /// **'Aún no sigue a nadie.'**
  String get sinSeguidos;

  /// No description provided for @tuCarreraSede.
  ///
  /// In es, this message translates to:
  /// **'Tu carrera y sede'**
  String get tuCarreraSede;

  /// No description provided for @eligeCarrera.
  ///
  /// In es, this message translates to:
  /// **'Elige tu carrera'**
  String get eligeCarrera;

  /// No description provided for @buscarCarrera.
  ///
  /// In es, this message translates to:
  /// **'Buscar carrera'**
  String get buscarCarrera;

  /// No description provided for @sede.
  ///
  /// In es, this message translates to:
  /// **'Sede'**
  String get sede;

  /// No description provided for @seleccionaSede.
  ///
  /// In es, this message translates to:
  /// **'Selecciona tu sede'**
  String get seleccionaSede;

  /// No description provided for @sedeCuenca.
  ///
  /// In es, this message translates to:
  /// **'Cuenca'**
  String get sedeCuenca;

  /// No description provided for @sedeQuito.
  ///
  /// In es, this message translates to:
  /// **'Quito'**
  String get sedeQuito;

  /// No description provided for @sedeGuayaquil.
  ///
  /// In es, this message translates to:
  /// **'Guayaquil'**
  String get sedeGuayaquil;

  /// No description provided for @masTarde.
  ///
  /// In es, this message translates to:
  /// **'Más tarde'**
  String get masTarde;

  /// No description provided for @guardando.
  ///
  /// In es, this message translates to:
  /// **'Guardando…'**
  String get guardando;

  /// No description provided for @editarCarreraSede.
  ///
  /// In es, this message translates to:
  /// **'Editar carrera y sede'**
  String get editarCarreraSede;

  /// No description provided for @sinPublicacionesTitulo.
  ///
  /// In es, this message translates to:
  /// **'Aún no hay publicaciones'**
  String get sinPublicacionesTitulo;

  /// No description provided for @sinPublicacionesMias.
  ///
  /// In es, this message translates to:
  /// **'Cuando compartas una foto, aparecerá aquí.'**
  String get sinPublicacionesMias;

  /// No description provided for @sinEdicionesTitulo.
  ///
  /// In es, this message translates to:
  /// **'Aún no hay ediciones'**
  String get sinEdicionesTitulo;

  /// No description provided for @sinEdicionesTexto.
  ///
  /// In es, this message translates to:
  /// **'Cada foto que pasa por la GPU queda aquí, aunque no la publiques.'**
  String get sinEdicionesTexto;

  /// No description provided for @estadoPublicada.
  ///
  /// In es, this message translates to:
  /// **'Publicada'**
  String get estadoPublicada;

  /// No description provided for @estadoSinPublicar.
  ///
  /// In es, this message translates to:
  /// **'Sin publicar'**
  String get estadoSinPublicar;

  /// No description provided for @estadoFallida.
  ///
  /// In es, this message translates to:
  /// **'Fallida'**
  String get estadoFallida;

  /// No description provided for @estadoEnCurso.
  ///
  /// In es, this message translates to:
  /// **'En curso'**
  String get estadoEnCurso;

  /// No description provided for @reportarPerfil.
  ///
  /// In es, this message translates to:
  /// **'Reportar perfil'**
  String get reportarPerfil;

  /// No description provided for @bloquearUsuario.
  ///
  /// In es, this message translates to:
  /// **'Bloquear a {usuario}'**
  String bloquearUsuario(String usuario);

  /// No description provided for @desbloquear.
  ///
  /// In es, this message translates to:
  /// **'Desbloquear'**
  String get desbloquear;

  /// No description provided for @bloqueadoTitulo.
  ///
  /// In es, this message translates to:
  /// **'Usuario bloqueado'**
  String get bloqueadoTitulo;

  /// No description provided for @bloqueadoTexto.
  ///
  /// In es, this message translates to:
  /// **'Ya no verás sus publicaciones y no podrá comentar las tuyas. Puedes desbloquearlo en Configuración.'**
  String get bloqueadoTexto;

  /// No description provided for @perfilBloqueadoAviso.
  ///
  /// In es, this message translates to:
  /// **'Bloqueaste a esta cuenta'**
  String get perfilBloqueadoAviso;

  /// No description provided for @cambiarFotoPerfil.
  ///
  /// In es, this message translates to:
  /// **'Cambiar foto de perfil'**
  String get cambiarFotoPerfil;

  /// No description provided for @nombre.
  ///
  /// In es, this message translates to:
  /// **'Nombre'**
  String get nombre;

  /// No description provided for @usuario.
  ///
  /// In es, this message translates to:
  /// **'Usuario'**
  String get usuario;

  /// No description provided for @biografia.
  ///
  /// In es, this message translates to:
  /// **'Biografía'**
  String get biografia;

  /// No description provided for @correoNoEditable.
  ///
  /// In es, this message translates to:
  /// **'El correo no se puede cambiar. Tu nombre de usuario debe ser único.'**
  String get correoNoEditable;

  /// No description provided for @perfilGuardado.
  ///
  /// In es, this message translates to:
  /// **'Perfil actualizado'**
  String get perfilGuardado;

  /// No description provided for @detallesEdicion.
  ///
  /// In es, this message translates to:
  /// **'Detalles de la edición'**
  String get detallesEdicion;

  /// No description provided for @antes.
  ///
  /// In es, this message translates to:
  /// **'Antes'**
  String get antes;

  /// No description provided for @despues.
  ///
  /// In es, this message translates to:
  /// **'Después'**
  String get despues;

  /// No description provided for @filtro.
  ///
  /// In es, this message translates to:
  /// **'Filtro'**
  String get filtro;

  /// No description provided for @nivel.
  ///
  /// In es, this message translates to:
  /// **'Nivel'**
  String get nivel;

  /// No description provided for @fecha.
  ///
  /// In es, this message translates to:
  /// **'Fecha'**
  String get fecha;

  /// No description provided for @estado.
  ///
  /// In es, this message translates to:
  /// **'Estado'**
  String get estado;

  /// No description provided for @modoDesarrollador.
  ///
  /// In es, this message translates to:
  /// **'MODO DESARROLLADOR'**
  String get modoDesarrollador;

  /// No description provided for @imagen.
  ///
  /// In es, this message translates to:
  /// **'Imagen'**
  String get imagen;

  /// No description provided for @bloque.
  ///
  /// In es, this message translates to:
  /// **'Bloque'**
  String get bloque;

  /// No description provided for @grid.
  ///
  /// In es, this message translates to:
  /// **'Grid'**
  String get grid;

  /// No description provided for @hilosLanzados.
  ///
  /// In es, this message translates to:
  /// **'Hilos lanzados'**
  String get hilosLanzados;

  /// No description provided for @tiempoKernel.
  ///
  /// In es, this message translates to:
  /// **'Tiempo kernel'**
  String get tiempoKernel;

  /// No description provided for @transferencias.
  ///
  /// In es, this message translates to:
  /// **'Transferencias CPU↔GPU'**
  String get transferencias;

  /// No description provided for @tiempoGpu.
  ///
  /// In es, this message translates to:
  /// **'Tiempo GPU total'**
  String get tiempoGpu;

  /// No description provided for @esperaCola.
  ///
  /// In es, this message translates to:
  /// **'Espera en cola'**
  String get esperaCola;

  /// No description provided for @tiempoServicio.
  ///
  /// In es, this message translates to:
  /// **'Tiempo total del servicio'**
  String get tiempoServicio;

  /// No description provided for @verPublicacion.
  ///
  /// In es, this message translates to:
  /// **'Ver publicación'**
  String get verPublicacion;

  /// No description provided for @solicitud.
  ///
  /// In es, this message translates to:
  /// **'Solicitud'**
  String get solicitud;

  /// No description provided for @noDisponible.
  ///
  /// In es, this message translates to:
  /// **'no disponible'**
  String get noDisponible;

  /// No description provided for @hoy.
  ///
  /// In es, this message translates to:
  /// **'Hoy'**
  String get hoy;

  /// No description provided for @estaSemana.
  ///
  /// In es, this message translates to:
  /// **'Esta semana'**
  String get estaSemana;

  /// No description provided for @anteriores.
  ///
  /// In es, this message translates to:
  /// **'Anteriores'**
  String get anteriores;

  /// No description provided for @actLike.
  ///
  /// In es, this message translates to:
  /// **'le dio me gusta a tu publicación.'**
  String get actLike;

  /// No description provided for @notifSeguidor.
  ///
  /// In es, this message translates to:
  /// **'empezó a seguirte.'**
  String get notifSeguidor;

  /// No description provided for @actSeguidor.
  ///
  /// In es, this message translates to:
  /// **'empezó a seguirte · hace {tiempo}'**
  String actSeguidor(String tiempo);

  /// No description provided for @actComentario.
  ///
  /// In es, this message translates to:
  /// **'comentó: «{texto}»'**
  String actComentario(String texto);

  /// No description provided for @actListo.
  ///
  /// In es, this message translates to:
  /// **'Tu foto con {filtro} ya está lista.'**
  String actListo(String filtro);

  /// No description provided for @actFallido.
  ///
  /// In es, this message translates to:
  /// **'No pudimos editar tu foto.'**
  String get actFallido;

  /// No description provided for @sinActividadTitulo.
  ///
  /// In es, this message translates to:
  /// **'Aún no hay actividad'**
  String get sinActividadTitulo;

  /// No description provided for @sinActividadTexto.
  ///
  /// In es, this message translates to:
  /// **'Aquí verás quién te sigue, los me gusta, los comentarios y cuándo tus fotos salen de la GPU.'**
  String get sinActividadTexto;

  /// No description provided for @cuenta.
  ///
  /// In es, this message translates to:
  /// **'CUENTA'**
  String get cuenta;

  /// No description provided for @cambiarContrasena.
  ///
  /// In es, this message translates to:
  /// **'Cambiar contraseña'**
  String get cambiarContrasena;

  /// No description provided for @enlaceContrasenaEnviado.
  ///
  /// In es, this message translates to:
  /// **'Te enviamos un enlace a tu correo para cambiarla.'**
  String get enlaceContrasenaEnviado;

  /// No description provided for @nuevaContrasena.
  ///
  /// In es, this message translates to:
  /// **'Nueva contraseña'**
  String get nuevaContrasena;

  /// No description provided for @contrasenaActualizada.
  ///
  /// In es, this message translates to:
  /// **'Listo, tu contraseña cambió.'**
  String get contrasenaActualizada;

  /// No description provided for @preferencias.
  ///
  /// In es, this message translates to:
  /// **'PREFERENCIAS'**
  String get preferencias;

  /// No description provided for @guardarCopiaPublicar.
  ///
  /// In es, this message translates to:
  /// **'Guardar copia al publicar'**
  String get guardarCopiaPublicar;

  /// No description provided for @privacidad.
  ///
  /// In es, this message translates to:
  /// **'PRIVACIDAD Y SEGURIDAD'**
  String get privacidad;

  /// No description provided for @usuariosBloqueados.
  ///
  /// In es, this message translates to:
  /// **'Usuarios bloqueados'**
  String get usuariosBloqueados;

  /// No description provided for @sinBloqueados.
  ///
  /// In es, this message translates to:
  /// **'No has bloqueado a nadie.'**
  String get sinBloqueados;

  /// No description provided for @informacion.
  ///
  /// In es, this message translates to:
  /// **'INFORMACIÓN'**
  String get informacion;

  /// No description provided for @eliminarCuenta.
  ///
  /// In es, this message translates to:
  /// **'Eliminar cuenta'**
  String get eliminarCuenta;

  /// No description provided for @eliminarCuentaTitulo.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar tu cuenta?'**
  String get eliminarCuentaTitulo;

  /// No description provided for @eliminarCuentaTexto.
  ///
  /// In es, this message translates to:
  /// **'Se borrarán tu perfil, tus fotos, publicaciones, comentarios y me gusta. No se puede deshacer.'**
  String get eliminarCuentaTexto;

  /// No description provided for @eliminarDefinitivamente.
  ///
  /// In es, this message translates to:
  /// **'Eliminar definitivamente'**
  String get eliminarDefinitivamente;

  /// No description provided for @opcionesDesarrollador.
  ///
  /// In es, this message translates to:
  /// **'OPCIONES DE DESARROLLADOR'**
  String get opcionesDesarrollador;

  /// No description provided for @mostrarMetricas.
  ///
  /// In es, this message translates to:
  /// **'Mostrar métricas de GPU'**
  String get mostrarMetricas;

  /// No description provided for @haceAhora.
  ///
  /// In es, this message translates to:
  /// **'Ahora'**
  String get haceAhora;

  /// No description provided for @haceMin.
  ///
  /// In es, this message translates to:
  /// **'Hace {n} min'**
  String haceMin(int n);

  /// No description provided for @haceH.
  ///
  /// In es, this message translates to:
  /// **'Hace {n} h'**
  String haceH(int n);

  /// No description provided for @haceD.
  ///
  /// In es, this message translates to:
  /// **'Hace {n} d'**
  String haceD(int n);

  /// No description provided for @cortoAhora.
  ///
  /// In es, this message translates to:
  /// **'ahora'**
  String get cortoAhora;

  /// No description provided for @cortoMin.
  ///
  /// In es, this message translates to:
  /// **'{n} min'**
  String cortoMin(int n);

  /// No description provided for @cortoH.
  ///
  /// In es, this message translates to:
  /// **'{n} h'**
  String cortoH(int n);

  /// No description provided for @cortoD.
  ///
  /// In es, this message translates to:
  /// **'{n} d'**
  String cortoD(int n);

  /// No description provided for @cortoSem.
  ///
  /// In es, this message translates to:
  /// **'{n} sem'**
  String cortoSem(int n);

  /// No description provided for @errNoPermitidoTitulo.
  ///
  /// In es, this message translates to:
  /// **'No puedes hacer eso'**
  String get errNoPermitidoTitulo;

  /// No description provided for @errConflictoTitulo.
  ///
  /// In es, this message translates to:
  /// **'Esa foto ya está publicada'**
  String get errConflictoTitulo;

  /// No description provided for @usuarioNoValido.
  ///
  /// In es, this message translates to:
  /// **'De 3 a 30 caracteres: minúsculas, números, _ y punto'**
  String get usuarioNoValido;

  /// No description provided for @camaraNormal.
  ///
  /// In es, this message translates to:
  /// **'Normal'**
  String get camaraNormal;

  /// No description provided for @camaraCerrar.
  ///
  /// In es, this message translates to:
  /// **'Cerrar cámara'**
  String get camaraCerrar;

  /// No description provided for @camaraGirar.
  ///
  /// In es, this message translates to:
  /// **'Girar cámara'**
  String get camaraGirar;

  /// No description provided for @camaraFlash.
  ///
  /// In es, this message translates to:
  /// **'Flash'**
  String get camaraFlash;

  /// No description provided for @camaraDisparar.
  ///
  /// In es, this message translates to:
  /// **'Tomar foto con {filtro}'**
  String camaraDisparar(String filtro);

  /// No description provided for @camaraSinPermisoTitulo.
  ///
  /// In es, this message translates to:
  /// **'UPSGlam no puede usar la cámara'**
  String get camaraSinPermisoTitulo;

  /// No description provided for @camaraSinPermisoTexto.
  ///
  /// In es, this message translates to:
  /// **'Activa el permiso de cámara en los ajustes del teléfono o elige una foto de la galería.'**
  String get camaraSinPermisoTexto;

  /// No description provided for @camaraImagenPrueba.
  ///
  /// In es, this message translates to:
  /// **'Sin cámara: imagen de prueba'**
  String get camaraImagenPrueba;

  /// No description provided for @camaraGpuEnVivo.
  ///
  /// In es, this message translates to:
  /// **'GPU · {ms} ms'**
  String camaraGpuEnVivo(int ms);

  /// No description provided for @camaraGpuEsperando.
  ///
  /// In es, this message translates to:
  /// **'GPU · cargando'**
  String get camaraGpuEsperando;

  /// No description provided for @camaraGpuNoDisponible.
  ///
  /// In es, this message translates to:
  /// **'Sin GPU · local'**
  String get camaraGpuNoDisponible;

  /// No description provided for @selloGpu.
  ///
  /// In es, this message translates to:
  /// **'⚡ GPU · {ms} ms'**
  String selloGpu(String ms);

  /// No description provided for @selloGpuTitulo.
  ///
  /// In es, this message translates to:
  /// **'Así se procesó tu foto'**
  String get selloGpuTitulo;

  /// No description provided for @selloGpuPasoFoto.
  ///
  /// In es, this message translates to:
  /// **'La foto viaja al servicio GPU'**
  String get selloGpuPasoFoto;

  /// No description provided for @selloGpuPasoKernel.
  ///
  /// In es, this message translates to:
  /// **'Filtro {filtro} en bloques de 16×16 (un hilo por píxel)'**
  String selloGpuPasoKernel(String filtro);

  /// No description provided for @selloGpuPasoMetricas.
  ///
  /// In es, this message translates to:
  /// **'Kernel: {kernel} ms · GPU total: {gpuTotal} ms'**
  String selloGpuPasoMetricas(String kernel, String gpuTotal);

  /// No description provided for @selloGpuPasoTelefono.
  ///
  /// In es, this message translates to:
  /// **'Vuelve al teléfono'**
  String get selloGpuPasoTelefono;

  /// No description provided for @selloGpuDetalleTecnico.
  ///
  /// In es, this message translates to:
  /// **'Ver detalle técnico'**
  String get selloGpuDetalleTecnico;

  /// No description provided for @tuGpu.
  ///
  /// In es, this message translates to:
  /// **'TU GPU'**
  String get tuGpu;

  /// No description provided for @estadisticasResumen.
  ///
  /// In es, this message translates to:
  /// **'Has procesado {procesadas} fotos · {gpu} ms de GPU en total · Tu filtro favorito: {filtro} · {likes} likes recibidos'**
  String estadisticasResumen(
    int procesadas,
    String gpu,
    String filtro,
    int likes,
  );

  /// No description provided for @estadisticasError.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar tus estadísticas.'**
  String get estadisticasError;

  /// No description provided for @sinFiltroFavorito.
  ///
  /// In es, this message translates to:
  /// **'aún sin filtro'**
  String get sinFiltroFavorito;

  /// No description provided for @filtroPredeterminado.
  ///
  /// In es, this message translates to:
  /// **'Filtro predeterminado'**
  String get filtroPredeterminado;

  /// No description provided for @tema.
  ///
  /// In es, this message translates to:
  /// **'Tema'**
  String get tema;

  /// No description provided for @temaClaro.
  ///
  /// In es, this message translates to:
  /// **'Claro'**
  String get temaClaro;

  /// No description provided for @temaOscuro.
  ///
  /// In es, this message translates to:
  /// **'Oscuro'**
  String get temaOscuro;

  /// No description provided for @temaSistema.
  ///
  /// In es, this message translates to:
  /// **'Del sistema'**
  String get temaSistema;

  /// No description provided for @comoFunciona.
  ///
  /// In es, this message translates to:
  /// **'Cómo funciona'**
  String get comoFunciona;

  /// No description provided for @comoFuncionaPasoFoto.
  ///
  /// In es, this message translates to:
  /// **'Tu foto viaja al servidor.'**
  String get comoFuncionaPasoFoto;

  /// No description provided for @comoFuncionaPasoGpu.
  ///
  /// In es, this message translates to:
  /// **'La GPU la divide en bloques de 16×16 y cada hilo calcula un píxel.'**
  String get comoFuncionaPasoGpu;

  /// No description provided for @comoFuncionaPasoRegreso.
  ///
  /// In es, this message translates to:
  /// **'Vuelve a tu teléfono en milisegundos.'**
  String get comoFuncionaPasoRegreso;

  /// No description provided for @comoFuncionaCola.
  ///
  /// In es, this message translates to:
  /// **'Si la cola está llena, el servidor responde «ocupado» para que puedas reintentar; no te hace esperar sin fin.'**
  String get comoFuncionaCola;

  /// No description provided for @historiaActiva.
  ///
  /// In es, this message translates to:
  /// **'Historia'**
  String get historiaActiva;

  /// No description provided for @compartirPerfil.
  ///
  /// In es, this message translates to:
  /// **'Compartir perfil'**
  String get compartirPerfil;

  /// No description provided for @perfilCopiado.
  ///
  /// In es, this message translates to:
  /// **'Perfil copiado: pégalo donde quieras compartirlo'**
  String get perfilCopiado;

  /// No description provided for @textoCompartirPerfil.
  ///
  /// In es, this message translates to:
  /// **'Mira el perfil de @{usuario} en UPSGlam'**
  String textoCompartirPerfil(String usuario);

  /// No description provided for @descubrirPersonas.
  ///
  /// In es, this message translates to:
  /// **'Descubrir personas'**
  String get descubrirPersonas;

  /// No description provided for @nuevaHistoriaCorta.
  ///
  /// In es, this message translates to:
  /// **'Nueva'**
  String get nuevaHistoriaCorta;

  /// No description provided for @buscarAjustes.
  ///
  /// In es, this message translates to:
  /// **'Buscar'**
  String get buscarAjustes;

  /// No description provided for @tuCuenta.
  ///
  /// In es, this message translates to:
  /// **'Tu cuenta'**
  String get tuCuenta;

  /// No description provided for @editarPerfilTexto.
  ///
  /// In es, this message translates to:
  /// **'Foto, nombre, bio, carrera y sede'**
  String get editarPerfilTexto;

  /// No description provided for @contrasenaTexto.
  ///
  /// In es, this message translates to:
  /// **'Cambia la contraseña de tu cuenta UPS'**
  String get contrasenaTexto;

  /// No description provided for @comoUsas.
  ///
  /// In es, this message translates to:
  /// **'Cómo usas UPSGlam'**
  String get comoUsas;

  /// No description provided for @tuActividadGpu.
  ///
  /// In es, this message translates to:
  /// **'Tu actividad en la GPU'**
  String get tuActividadGpu;

  /// No description provided for @notificaciones.
  ///
  /// In es, this message translates to:
  /// **'Notificaciones'**
  String get notificaciones;

  /// No description provided for @notificacionesTexto.
  ///
  /// In es, this message translates to:
  /// **'Likes, comentarios y seguidores nuevos'**
  String get notificacionesTexto;

  /// No description provided for @inicioSesion.
  ///
  /// In es, this message translates to:
  /// **'Inicio de sesión'**
  String get inicioSesion;

  /// No description provided for @sinAjustes.
  ///
  /// In es, this message translates to:
  /// **'No hay ajustes con ese nombre.'**
  String get sinAjustes;

  /// No description provided for @nuevaDestacada.
  ///
  /// In es, this message translates to:
  /// **'Nueva destacada'**
  String get nuevaDestacada;

  /// No description provided for @crear.
  ///
  /// In es, this message translates to:
  /// **'Crear'**
  String get crear;

  /// No description provided for @nombreDestacada.
  ///
  /// In es, this message translates to:
  /// **'Nombre de la destacada'**
  String get nombreDestacada;

  /// No description provided for @nombreDestacadaEjemplo.
  ///
  /// In es, this message translates to:
  /// **'Campus, Viajes, GPU…'**
  String get nombreDestacadaEjemplo;

  /// No description provided for @sinHistoriasArchivo.
  ///
  /// In es, this message translates to:
  /// **'Aún no tienes historias'**
  String get sinHistoriasArchivo;

  /// No description provided for @sinHistoriasArchivoTexto.
  ///
  /// In es, this message translates to:
  /// **'Sube una historia y luego destácala para que quede fija en tu perfil.'**
  String get sinHistoriasArchivoTexto;

  /// No description provided for @subirHistoria.
  ///
  /// In es, this message translates to:
  /// **'Subir una historia'**
  String get subirHistoria;

  /// No description provided for @eliminarDestacada.
  ///
  /// In es, this message translates to:
  /// **'Eliminar destacada'**
  String get eliminarDestacada;

  /// No description provided for @eliminarDestacadaTexto.
  ///
  /// In es, this message translates to:
  /// **'Se quita de tu perfil. Tus historias no se borran.'**
  String get eliminarDestacadaTexto;

  /// No description provided for @eligeHistorias.
  ///
  /// In es, this message translates to:
  /// **'{n, plural, =0{Elige las historias que quieres destacar} =1{1 historia elegida} other{{n} historias elegidas}}'**
  String eligeHistorias(int n);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
