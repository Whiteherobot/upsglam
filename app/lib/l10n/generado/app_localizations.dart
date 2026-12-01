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
  /// **'Entrarás directo a UPSGlam al crear tu cuenta.'**
  String get registroNota;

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
