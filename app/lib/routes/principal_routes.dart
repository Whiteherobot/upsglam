import 'package:go_router/go_router.dart';

import '../screens/configuracion/configuracion_screen.dart';
import '../screens/feed/feed_screen.dart';
import 'app_routes.dart';

final principalRoutes = <RouteBase>[
  GoRoute(path: AppRoutes.feed, builder: (_, _) => const FeedScreen()),
  GoRoute(path: AppRoutes.configuracion, builder: (_, _) => const ConfiguracionScreen()),
];
