import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/error_api.dart';
import '../providers/app_providers.dart';
import 'auth_routes.dart';
import 'app_routes.dart';
import 'principal_routes.dart';

/// Sin sesión solo se ven las rutas públicas; con sesión, las públicas llevan al feed.
final routerProvider = Provider<GoRouter>((ref) {
  final aviso = ValueNotifier<int>(0);
  ref.listen(sesionProvider, (_, siguiente) {
    if (siguiente.valueOrNull == null) {
      ref.read(perfilComunidadProvider.notifier).limpiar();
    }
    aviso.value++;
  });
  ref.listen(perfilComunidadProvider, (_, _) => aviso.value++);
  ref.onDispose(aviso.dispose);

  return GoRouter(
    initialLocation: AppRoutes.feed,
    refreshListenable: aviso,
    redirect: (context, estado) async {
      final sesion = ref.read(authProvider).actual;
      final publica = AppRoutes.publicas.contains(estado.matchedLocation);
      if (sesion == null) return publica ? null : AppRoutes.iniciarSesion;

      final editarComunidad =
          estado.matchedLocation == AppRoutes.carreraSede &&
          estado.uri.queryParameters['editar'] == '1';
      final inicioComunidad =
          estado.matchedLocation == AppRoutes.carreraSede &&
          estado.uri.queryParameters['inicio'] == '1';
      var gate = ref.read(perfilComunidadProvider);
      if (gate?.usuarioId != sesion.usuarioId) {
        try {
          final perfil = await ref.read(repositorioProvider).perfil(sesion.usuarioId);
          final incompleto = perfil.carrera == null || perfil.sede == null;
          ref.read(perfilComunidadProvider.notifier).actualizar(sesion.usuarioId, incompleto);
          gate = EstadoPerfilComunidad(sesion.usuarioId, incompleto);
        } on ErrorApi {
          // Sin servidor se deja entrar: las pantallas muestran el error y Configuración
          // permite corregir la dirección. Se vuelve a comprobar en la próxima navegación.
          return publica ? AppRoutes.feed : null;
        }
      }
      if (gate!.incompleto && !editarComunidad) {
        if (estado.matchedLocation != AppRoutes.carreraSede) return AppRoutes.carreraSedeInicio;
      } else if (estado.matchedLocation == AppRoutes.carreraSede &&
          !editarComunidad &&
          !inicioComunidad) {
        return AppRoutes.feed;
      }
      if (publica) return AppRoutes.feed;
      return null;
    },
    routes: [...authRoutes, ...principalRoutes],
  );
});
