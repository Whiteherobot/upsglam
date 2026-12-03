import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/app_providers.dart';
import 'auth_routes.dart';
import 'app_routes.dart';
import 'principal_routes.dart';

/// Sin sesión solo se ven las rutas públicas; con sesión, las públicas llevan al feed.
final routerProvider = Provider<GoRouter>((ref) {
  final aviso = ValueNotifier<int>(0);
  ref.listen(sesionProvider, (_, _) => aviso.value++);
  ref.onDispose(aviso.dispose);

  return GoRouter(
    initialLocation: AppRoutes.feed,
    refreshListenable: aviso,
    redirect: (context, estado) {
      final conSesion = ref.read(authProvider).actual != null;
      final publica = AppRoutes.publicas.contains(estado.matchedLocation);
      if (!conSesion && !publica) return AppRoutes.iniciarSesion;
      if (conSesion && publica) return AppRoutes.feed;
      return null;
    },
    routes: [...authRoutes, ...principalRoutes],
  );
});
