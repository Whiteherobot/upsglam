import 'package:go_router/go_router.dart';

import '../screens/auth/inicio_sesion_screen.dart';
import '../screens/auth/recuperar_screen.dart';
import '../screens/auth/registro_screen.dart';
import 'app_routes.dart';

final authRoutes = <RouteBase>[
  GoRoute(path: AppRoutes.iniciarSesion, builder: (_, _) => const InicioSesionScreen()),
  GoRoute(path: AppRoutes.registro, builder: (_, _) => const RegistroScreen()),
  GoRoute(path: AppRoutes.recuperar, builder: (_, _) => const RecuperarScreen()),
];
