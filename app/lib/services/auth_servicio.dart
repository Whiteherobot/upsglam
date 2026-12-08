import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart' as sb;

/// Usuario con sesión iniciada. El token es el JWT que se manda a WebFlux.
class Sesion {
  const Sesion({required this.usuarioId, required this.correo, required this.token});

  final String usuarioId;
  final String correo;
  final String token;
}

class ErrorAuth implements Exception {
  const ErrorAuth(this.mensaje);
  final String mensaje;
  @override
  String toString() => mensaje;
}

/// Login y registro van directo a Supabase Auth (contrato del REPARTO);
/// el resto de llamadas pasa por WebFlux con el JWT.
abstract class AuthServicio {
  Sesion? get actual;
  Stream<Sesion?> get cambios;
  Future<void> iniciarSesion(String correo, String contrasena);
  Future<void> registrar({
    required String nombre,
    required String usuario,
    required String correo,
    required String contrasena,
  });
  Future<void> recuperarContrasena(String correo);
  /// Cambia la contraseña de la sesión actual sin salir de la app.
  Future<void> cambiarContrasena(String nueva);
  Future<void> cerrarSesion();
}

class AuthSupabase implements AuthServicio {
  AuthSupabase(this._cliente);
  final sb.SupabaseClient _cliente;

  Sesion? _desde(sb.Session? s) => s == null
      ? null
      : Sesion(usuarioId: s.user.id, correo: s.user.email ?? '', token: s.accessToken);

  @override
  Sesion? get actual => _desde(_cliente.auth.currentSession);

  @override
  Stream<Sesion?> get cambios => _cliente.auth.onAuthStateChange.map((e) => _desde(e.session));

  Future<void> _envolver(Future<void> Function() f) async {
    try {
      await f();
    } on sb.AuthException catch (e) {
      throw ErrorAuth(_traducir(e));
    }
  }

  String _traducir(sb.AuthException e) {
    final m = e.message.toLowerCase();
    if (m.contains('correo_no_institucional')) return 'correo_no_institucional';
    if (m.contains('invalid login')) return 'Correo o contraseña incorrectos.';
    if (m.contains('already registered')) return 'Ese correo ya tiene una cuenta.';
    if (m.contains('password')) return 'La contraseña no cumple los requisitos.';
    return e.message;
  }

  @override
  Future<void> iniciarSesion(String correo, String contrasena) => _envolver(
      () => _cliente.auth.signInWithPassword(email: correo, password: contrasena));

  @override
  Future<void> registrar({
    required String nombre,
    required String usuario,
    required String correo,
    required String contrasena,
  }) =>
      // Jordy desactiva la confirmación por correo, así que signUp ya deja la sesión abierta.
      _envolver(() => _cliente.auth.signUp(
          email: correo, password: contrasena, data: {'nombre': nombre, 'usuario': usuario}));

  @override
  Future<void> recuperarContrasena(String correo) =>
      _envolver(() => _cliente.auth.resetPasswordForEmail(correo));

  @override
  Future<void> cambiarContrasena(String nueva) =>
      _envolver(() => _cliente.auth.updateUser(sb.UserAttributes(password: nueva)));

  @override
  Future<void> cerrarSesion() => _envolver(() => _cliente.auth.signOut());
}

/// Sesión en memoria para trabajar sin Supabase. Cualquier correo con contraseña de 8+ entra.
class AuthFalso implements AuthServicio {
  final _controlador = StreamController<Sesion?>.broadcast();
  Sesion? _actual;

  @override
  Sesion? get actual => _actual;

  @override
  Stream<Sesion?> get cambios => _controlador.stream;

  void _poner(Sesion? s) {
    _actual = s;
    _controlador.add(s);
  }

  @override
  Future<void> iniciarSesion(String correo, String contrasena) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    if (contrasena.length < 8) throw const ErrorAuth('Correo o contraseña incorrectos.');
    _poner(Sesion(usuarioId: 'yo', correo: correo, token: 'token-falso'));
  }

  @override
  Future<void> registrar({
    required String nombre,
    required String usuario,
    required String correo,
    required String contrasena,
  }) =>
      iniciarSesion(correo, contrasena);

  @override
  Future<void> recuperarContrasena(String correo) =>
      Future<void>.delayed(const Duration(milliseconds: 400));

  @override
  Future<void> cambiarContrasena(String nueva) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (nueva.length < 8) throw const ErrorAuth('La contraseña no cumple los requisitos.');
  }

  @override
  Future<void> cerrarSesion() async => _poner(null);
}
