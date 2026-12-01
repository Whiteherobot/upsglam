import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../config/app_config.dart';
import '../services/auth_servicio.dart';
import '../services/repositorio.dart';
import '../services/repositorio_api.dart';
import '../services/repositorio_falso.dart';

/// Se sobreescribe en main() con la instancia ya cargada (lectura síncrona después).
final preferenciasProvider = Provider<SharedPreferences>(
    (ref) => throw UnimplementedError('preferenciasProvider se inicia en main()'));

const _claveUrlApi = 'url_api';
const _claveModoDev = 'modo_desarrollador';

/// URL de WebFlux guardada en el teléfono; se cambia desde Configuración sin recompilar.
class UrlApiNotifier extends Notifier<String> {
  @override
  String build() =>
      ref.watch(preferenciasProvider).getString(_claveUrlApi) ?? AppConfig.apiUrlInicial;

  /// Devuelve la URL limpia o null si no es válida (http/https con host).
  static String? normalizar(String texto) {
    var t = texto.trim();
    while (t.endsWith('/')) {
      t = t.substring(0, t.length - 1);
    }
    final uri = Uri.tryParse(t);
    if (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https') || uri.host.isEmpty) {
      return null;
    }
    return t;
  }

  Future<bool> guardar(String texto) async {
    final url = normalizar(texto);
    if (url == null) return false;
    await ref.read(preferenciasProvider).setString(_claveUrlApi, url);
    state = url;
    return true;
  }
}

final urlApiProvider = NotifierProvider<UrlApiNotifier, String>(UrlApiNotifier.new);

/// Se activa tocando 5 veces "Versión": muestra las métricas GPU en la app.
class ModoDesarrolladorNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(preferenciasProvider).getBool(_claveModoDev) ?? false;

  Future<void> alternar() async {
    state = !state;
    await ref.read(preferenciasProvider).setBool(_claveModoDev, state);
  }
}

final modoDesarrolladorProvider =
    NotifierProvider<ModoDesarrolladorNotifier, bool>(ModoDesarrolladorNotifier.new);

final authProvider = Provider<AuthServicio>((ref) => AppConfig.usarDatosFalsos
    ? AuthFalso()
    : AuthSupabase(sb.Supabase.instance.client));

/// Emite la sesión actual y cada cambio (login, logout, token renovado).
final sesionProvider = StreamProvider<Sesion?>((ref) async* {
  final auth = ref.watch(authProvider);
  yield auth.actual;
  yield* auth.cambios;
});

Dio crearDio(String urlApi, AuthServicio auth) {
  final dio = Dio(BaseOptions(
    baseUrl: '$urlApi/api',
    connectTimeout: AppConfig.tiempoConexion,
    sendTimeout: AppConfig.tiempoEspera,
    receiveTimeout: AppConfig.tiempoEspera,
  ));
  dio.interceptors.add(InterceptorsWrapper(onRequest: (opciones, handler) {
    // El token se lee en cada petición: Supabase lo renueva solo.
    final token = auth.actual?.token;
    if (token != null) opciones.headers['Authorization'] = 'Bearer $token';
    handler.next(opciones);
  }));
  return dio;
}

final dioProvider = Provider<Dio>((ref) => crearDio(ref.watch(urlApiProvider), ref.watch(authProvider)));

final repositorioProvider = Provider<Repositorio>((ref) => AppConfig.usarDatosFalsos
    ? RepositorioFalso()
    : RepositorioApi(ref.watch(dioProvider)));
