import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/historia.dart';
import '../screens/actividad/actividad_screen.dart';
import '../screens/buscar/buscar_screen.dart';
import '../screens/camara/camara_screen.dart';
import '../screens/comentarios/comentarios_screen.dart';
import '../screens/configuracion/bloqueados_screen.dart';
import '../screens/configuracion/como_funciona_screen.dart';
import '../screens/configuracion/configuracion_screen.dart';
import '../screens/feed/feed_screen.dart';
import '../screens/historias/visor_historias_screen.dart';
import '../screens/inicio/shell_screen.dart';
import '../screens/nueva/compartir_screen.dart';
import '../screens/nueva/filtros_screen.dart';
import '../screens/nueva/nueva_publicacion_screen.dart';
import '../screens/perfil/nueva_destacada_screen.dart';
import '../screens/perfil/carrera_sede_screen.dart';
import '../screens/perfil/editar_perfil_screen.dart';
import '../screens/perfil/perfil_screen.dart';
import '../screens/perfil/seguidores_screen.dart';
import '../screens/procesamiento/detalle_procesamiento_screen.dart';
import '../screens/publicacion/publicacion_screen.dart';
import 'app_routes.dart';

final principalRoutes = <RouteBase>[
  // Inicio y Perfil conservan su scroll al cambiar de pestaña, como Instagram.
  StatefulShellRoute.indexedStack(
    builder: (_, _, shell) => ShellScreen(shell: shell),
    branches: [
      StatefulShellBranch(
        routes: [GoRoute(path: AppRoutes.feed, builder: (_, _) => const FeedScreen())],
      ),
      StatefulShellBranch(
        routes: [GoRoute(path: AppRoutes.buscar, builder: (_, _) => const BuscarScreen())],
      ),
      StatefulShellBranch(
        routes: [GoRoute(path: AppRoutes.perfil, builder: (_, _) => const PerfilScreen())],
      ),
    ],
  ),
  GoRoute(
    path: AppRoutes.nueva,
    pageBuilder: (_, estado) => MaterialPage(
      key: estado.pageKey,
      fullscreenDialog: true,
      child: const NuevaPublicacionScreen(),
    ),
  ),
  // Entra desde la izquierda, como la cámara de Instagram al deslizar el feed.
  GoRoute(
    path: AppRoutes.camara,
    pageBuilder: (_, estado) => CustomTransitionPage(
      key: estado.pageKey,
      transitionDuration: const Duration(milliseconds: 280),
      child: const CamaraScreen(),
      transitionsBuilder: (_, animacion, _, hijo) => SlideTransition(
        position: Tween(
          begin: const Offset(-1, 0),
          end: Offset.zero,
        ).chain(CurveTween(curve: Curves.easeOutCubic)).animate(animacion),
        child: hijo,
      ),
    ),
  ),
  GoRoute(path: AppRoutes.filtros, builder: (_, _) => const FiltrosScreen()),
  GoRoute(path: AppRoutes.nuevaDestacada, builder: (_, _) => const NuevaDestacadaScreen()),
  GoRoute(path: AppRoutes.compartir, builder: (_, _) => const CompartirScreen()),
  GoRoute(
    path: AppRoutes.comentarios,
    builder: (_, e) => ComentariosScreen(publicacionId: e.pathParameters['id']!),
  ),
  GoRoute(
    path: AppRoutes.publicacion,
    builder: (_, e) => PublicacionScreen(publicacionId: e.pathParameters['id']!),
  ),
  GoRoute(
    path: AppRoutes.seguidores,
    builder: (_, e) => SeguidoresScreen(usuarioId: e.pathParameters['id']!, mostrarSeguidores: true),
  ),
  GoRoute(
    path: AppRoutes.seguidos,
    builder: (_, e) => SeguidoresScreen(usuarioId: e.pathParameters['id']!, mostrarSeguidores: false),
  ),
  GoRoute(
    path: AppRoutes.perfilOtro,
    builder: (_, e) => PerfilScreen(usuarioId: e.pathParameters['id']!),
  ),
  GoRoute(
    path: AppRoutes.procesamiento,
    builder: (_, e) => DetalleProcesamientoScreen(procesamientoId: e.pathParameters['id']!),
  ),
  GoRoute(path: AppRoutes.configuracion, builder: (_, _) => const ConfiguracionScreen()),
  GoRoute(path: AppRoutes.bloqueados, builder: (_, _) => const BloqueadosScreen()),
  GoRoute(path: AppRoutes.comoFunciona, builder: (_, _) => const ComoFuncionaScreen()),
  GoRoute(path: AppRoutes.editarPerfil, builder: (_, _) => const EditarPerfilScreen()),
  GoRoute(
    path: AppRoutes.carreraSede,
    builder: (_, estado) =>
        CarreraSedeScreen(onboarding: estado.uri.queryParameters['inicio'] == '1'),
  ),
  GoRoute(path: AppRoutes.actividad, builder: (_, _) => const ActividadScreen()),
  GoRoute(
    path: AppRoutes.historias,
    builder: (_, estado) {
      final extra = estado.extra;
      // Destacada: (título, grupos).
      final (titulo, grupos) = switch (extra) {
        (String t, List<GrupoHistorias> g) => (t, g),
        List<GrupoHistorias> g => (null, g),
        _ => (null, const <GrupoHistorias>[]),
      };
      return VisorHistoriasScreen(
        grupos: grupos,
        autorIndex: int.parse(estado.pathParameters['autorIndex']!),
        destacada: titulo,
      );
    },
  ),
];
