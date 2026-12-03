/// Configuración que llega por `--dart-define-from-file=config/dev.json`.
///
/// Sin claves de Supabase la app corre con datos falsos: así se avanza en las
/// pantallas aunque el backend todavía no exista.
class AppConfig {
  const AppConfig._();

  static const entorno = String.fromEnvironment('ENV', defaultValue: 'dev');
  static bool get isDev => entorno == 'dev';

  static const apiUrlInicial =
      String.fromEnvironment('API_URL', defaultValue: 'http://192.168.1.50:8080');
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get usarDatosFalsos =>
      supabaseUrl.isEmpty || supabaseAnonKey.isEmpty;

  /// Mismo tope que ESPERA_MAX_S del servicio GPU: pasado esto se muestra "tiempo agotado".
  static const tiempoEspera = Duration(seconds: 30);

  /// Procesar = subir la foto + GPU (WebFlux corta a 25 s) + guardar en Storage.
  /// Más largo que tiempoEspera para no cortar una foto que el backend sí terminó.
  static const tiempoProcesar = Duration(seconds: 60);

  /// Límites de las tablas de Supabase (001_modelo.sql).
  static const maxDescripcion = 500;
  static const maxComentario = 300;
  static const maxBio = 200;
  static const tiempoConexion = Duration(seconds: 8);

  /// Límites del servicio GPU (.env.example). La app reduce antes de enviar.
  static const maxLado = 4096;
  static const maxMb = 15;

  static const version = '1.0.0';
}
