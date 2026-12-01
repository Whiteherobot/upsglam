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
  String get registroNota => 'Entrarás directo a UPSGlam al crear tu cuenta.';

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
}
