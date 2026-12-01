import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_providers.dart';

/// Envío de los formularios de sesión. El estado guarda si está cargando o el error;
/// la navegación la hace el router cuando cambia la sesión.
class AuthController extends AutoDisposeAsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<bool> _correr(Future<void> Function() f) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(f);
    return !state.hasError;
  }

  Future<bool> iniciarSesion(String correo, String contrasena) =>
      _correr(() => ref.read(authProvider).iniciarSesion(correo.trim(), contrasena));

  Future<bool> registrar({
    required String nombre,
    required String usuario,
    required String correo,
    required String contrasena,
  }) =>
      _correr(() => ref.read(authProvider).registrar(
          nombre: nombre.trim(), usuario: usuario.trim(), correo: correo.trim(), contrasena: contrasena));

  Future<bool> recuperar(String correo) =>
      _correr(() => ref.read(authProvider).recuperarContrasena(correo.trim()));
}

final authControllerProvider =
    AsyncNotifierProvider.autoDispose<AuthController, void>(AuthController.new);
