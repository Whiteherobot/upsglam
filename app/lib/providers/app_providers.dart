import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../config/app_config.dart';
import '../services/auth_servicio.dart';
import '../services/repositorio.dart';
import '../services/repositorio_api.dart';
import '../services/repositorio_falso.dart';
import '../services/tiempo_real.dart';
import '../utils/constants/app_filtros.dart';
import '../services/galeria.dart';

/// Se sobreescribe en main() con la instancia ya cargada (lectura síncrona después).
final preferenciasProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('preferenciasProvider se inicia en main()'),
);

const _claveUrlApi = 'url_api';
const _claveModoDev = 'modo_desarrollador';
const _claveGuardarCopia = 'guardar_copia';
const _claveFiltroPredeterminado = 'filtro_predeterminado';
const _claveTema = 'tema';

/// El filtro elegido se conserva en el teléfono y nunca incluye "Original".
class FiltroPredeterminadoNotifier extends Notifier<String> {
  @override
  String build() {
    final guardado = ref
        .watch(preferenciasProvider)
        .getString(_claveFiltroPredeterminado);
    return AppFiltros.nombres.containsKey(guardado)
        ? guardado!
        : 'ups';
  }

  Future<void> elegir(String filtro) async {
    if (!AppFiltros.nombres.containsKey(filtro)) return;
    await ref
        .read(preferenciasProvider)
        .setString(_claveFiltroPredeterminado, filtro);
    state = filtro;
  }
}

final filtroPredeterminadoProvider =
    NotifierProvider<FiltroPredeterminadoNotifier, String>(
      FiltroPredeterminadoNotifier.new,
    );

/// Tema Material guardado en el teléfono; el sistema es el valor inicial.
class TemaNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() =>
      switch (ref.watch(preferenciasProvider).getString(_claveTema)) {
        'claro' => ThemeMode.light,
        'oscuro' => ThemeMode.dark,
        _ => ThemeMode.system,
      };

  Future<void> elegir(ThemeMode tema) async {
    final valor = switch (tema) {
      ThemeMode.light => 'claro',
      ThemeMode.dark => 'oscuro',
      ThemeMode.system => 'sistema',
    };
    await ref.read(preferenciasProvider).setString(_claveTema, valor);
    state = tema;
  }
}

final temaProvider = NotifierProvider<TemaNotifier, ThemeMode>(
  TemaNotifier.new,
);

/// URL de WebFlux guardada en el teléfono; se cambia desde Configuración sin recompilar.
class UrlApiNotifier extends Notifier<String> {
  @override
  String build() =>
      ref.watch(preferenciasProvider).getString(_claveUrlApi) ??
      AppConfig.apiUrlInicial;

  /// Devuelve la URL limpia o null si no es válida (http/https con host).
  static String? normalizar(String texto) {
    var t = texto.trim();
    while (t.endsWith('/')) {
      t = t.substring(0, t.length - 1);
    }
    final uri = Uri.tryParse(t);
    if (uri == null ||
        !(uri.scheme == 'http' || uri.scheme == 'https') ||
        uri.host.isEmpty) {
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

final urlApiProvider = NotifierProvider<UrlApiNotifier, String>(
  UrlApiNotifier.new,
);

/// Se activa tocando 5 veces "Versión": muestra las métricas GPU en la app.
class ModoDesarrolladorNotifier extends Notifier<bool> {
  @override
  bool build() =>
      ref.watch(preferenciasProvider).getBool(_claveModoDev) ?? false;

  Future<void> alternar() async {
    state = !state;
    await ref.read(preferenciasProvider).setBool(_claveModoDev, state);
  }
}

final modoDesarrolladorProvider =
    NotifierProvider<ModoDesarrolladorNotifier, bool>(
      ModoDesarrolladorNotifier.new,
    );

/// Preferencia "Guardar copia al publicar" (Configuración y Compartir).
class GuardarCopiaNotifier extends Notifier<bool> {
  @override
  bool build() =>
      ref.watch(preferenciasProvider).getBool(_claveGuardarCopia) ?? true;

  Future<void> poner(bool v) async {
    state = v;
    await ref.read(preferenciasProvider).setBool(_claveGuardarCopia, v);
  }
}

final guardarCopiaProvider = NotifierProvider<GuardarCopiaNotifier, bool>(
  GuardarCopiaNotifier.new,
);

/// Notificaciones del sistema (likes, comentarios, seguidores): activadas por defecto.
class NotificacionesNotifier extends Notifier<bool> {
  static const _clave = 'notificaciones_sistema';
  @override
  bool build() => ref.watch(preferenciasProvider).getBool(_clave) ?? true;

  Future<void> poner(bool v) async {
    state = v;
    await ref.read(preferenciasProvider).setBool(_clave, v);
  }
}

final notificacionesActivasProvider = NotifierProvider<NotificacionesNotifier, bool>(
  NotificacionesNotifier.new,
);

final authProvider = Provider<AuthServicio>(
  (ref) => AppConfig.usarDatosFalsos
      ? AuthFalso()
      : AuthSupabase(sb.Supabase.instance.client),
);

/// Emite la sesión actual y cada cambio (login, logout, token renovado).
final sesionProvider = StreamProvider<Sesion?>((ref) async* {
  final auth = ref.watch(authProvider);
  yield auth.actual;
  yield* auth.cambios;
});

Dio crearDio(String urlApi, AuthServicio auth) {
  final dio = Dio(
    BaseOptions(
      baseUrl: '$urlApi/api',
      connectTimeout: AppConfig.tiempoConexion,
      sendTimeout: AppConfig.tiempoEspera,
      receiveTimeout: AppConfig.tiempoEspera,
    ),
  );
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (opciones, handler) {
        // El token se lee en cada petición: Supabase lo renueva solo.
        final token = auth.actual?.token;
        if (token != null) opciones.headers['Authorization'] = 'Bearer $token';
        handler.next(opciones);
      },
    ),
  );
  return dio;
}

final dioProvider = Provider<Dio>(
  (ref) => crearDio(ref.watch(urlApiProvider), ref.watch(authProvider)),
);

final repositorioProvider = Provider<Repositorio>(
  (ref) => AppConfig.usarDatosFalsos
      ? RepositorioFalso()
      : RepositorioApi(ref.watch(dioProvider)),
);

final estadisticasProvider = FutureProvider.autoDispose(
  (ref) => ref.watch(repositorioProvider).estadisticas(),
);

/// Galería del dispositivo para "Nueva publicación" (solo Android/iOS; en web y pruebas no hay).
final galeriaProvider = Provider<Galeria>((ref) => galeriaDelSistemaDisponible
    ? GaleriaDispositivo(ladoMax: AppConfig.maxLado < 2048 ? AppConfig.maxLado : 2048)
    : const GaleriaNoDisponible());

/// Con datos falsos los avisos salen del mismo repositorio; si no, de Supabase Realtime.
final tiempoRealProvider = Provider<TiempoReal>((ref) {
  final repo = ref.watch(repositorioProvider);
  if (repo is RepositorioFalso) return TiempoRealFalso(repo);
  if (AppConfig.usarDatosFalsos) return _SinTiempoReal();
  return TiempoRealSupabase(sb.Supabase.instance.client);
});

class _SinTiempoReal implements TiempoReal {
  @override
  Stream<void> comentarios(String publicacionId) => const Stream.empty();
  @override
  Stream<void> todosLosComentarios() => const Stream.empty();
  @override
  Stream<void> likes() => const Stream.empty();
  @override
  Stream<void> publicaciones() => const Stream.empty();
  @override
  Stream<void> historias() => const Stream.empty();
  @override
  Stream<void> historiasVistas() => const Stream.empty();
  @override
  Stream<void> seguidores() => const Stream.empty();
  @override
  Stream<void> perfiles() => const Stream.empty();
  @override
  Stream<void> destacadas() => const Stream.empty();
}

/// Id del usuario con sesión (para saber si una publicación o perfil es mío).
final miIdProvider = Provider<String?>((ref) {
  ref.watch(sesionProvider);
  return ref.watch(authProvider).actual?.usuarioId;
});

class EstadoPerfilComunidad {
  const EstadoPerfilComunidad(this.usuarioId, this.incompleto);

  final String usuarioId;
  final bool incompleto;
}

class PerfilComunidadNotifier extends Notifier<EstadoPerfilComunidad?> {
  @override
  EstadoPerfilComunidad? build() => null;

  void actualizar(String usuarioId, bool incompleto) {
    state = EstadoPerfilComunidad(usuarioId, incompleto);
  }

  void limpiar() => state = null;
}

final perfilComunidadProvider =
    NotifierProvider<PerfilComunidadNotifier, EstadoPerfilComunidad?>(
      PerfilComunidadNotifier.new,
    );

/// Para resolver URL relativas que devuelva el backend (Storage suele dar absolutas).
final resolverUrlProvider = Provider<String Function(String)>((ref) {
  final base = ref.watch(urlApiProvider);
  return (url) => url.startsWith('/') ? '$base$url' : url;
});
