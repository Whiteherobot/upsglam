import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../controllers/editor_controller.dart';
import '../../controllers/feed_controller.dart';
import '../../controllers/historias_controller.dart';
import '../../controllers/publicaciones_controller.dart';
import '../../controllers/notificaciones_controller.dart';
import '../../l10n/generado/app_localizations.dart';
import '../../providers/app_providers.dart';
import '../../routes/app_routes.dart';
import '../../widgets/common/avatar_usuario.dart';
import '../../utils/constants/app_colores.dart';
import '../../utils/pantalla.dart';
import '../../routes/router.dart';

/// Barra inferior como la de Instagram: solo íconos (Inicio, Buscar, Nueva, Perfil).
/// "Nueva" no es una pestaña: abre el flujo de publicar encima.
class ShellScreen extends ConsumerStatefulWidget {
  const ShellScreen({super.key, required this.shell});
  final StatefulNavigationShell shell;

  @override
  ConsumerState<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends ConsumerState<ShellScreen> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Notificaciones del sistema: permiso + al tocar una, ir a lo que avisaba.
    ref.read(notificadorProvider).iniciar((ruta) => ref.read(routerProvider).push(ruta));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState estado) {
    if (estado == AppLifecycleState.resumed) {
      ref.invalidate(historiasProvider);
      ref.read(feedControllerProvider.notifier).recargar();
      // Lo que llegó mientras Android tenía el socket cerrado.
      ref.invalidate(avisosSistemaProvider);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    ref.watch(avisosSistemaProvider);
    final miId = ref.watch(miIdProvider);
    final yo = miId == null ? null : ref.watch(perfilProvider(miId)).valueOrNull;
    final shell = widget.shell;
    final enBuscar = shell.currentIndex == 1;
    final enPerfil = shell.currentIndex == 2;
    final ancha = esAncha(context);

    void ir(int rama) => shell.goBranch(rama, initialLocation: rama == shell.currentIndex);

    return Scaffold(
      body: ancha
          ? Row(
              children: [
                SizedBox(
                  key: const Key('barra-lateral'),
                  width: 76,
                  child: SafeArea(
                    child: Column(
                      // Como Instagram en tablet: íconos agrupados arriba, no repartidos a lo alto.
                      spacing: 14,
                      children: [
                        const SizedBox(height: 10),
                        IconButton(
                          tooltip: l.navInicio,
                          icon: Icon(enPerfil ? Icons.home_outlined : Icons.home_rounded, size: 28),
                          onPressed: () => ir(0),
                        ),
                        IconButton(
                          tooltip: l.navBuscar,
                          icon: Icon(enBuscar ? Icons.search_rounded : Icons.search, size: 28),
                          onPressed: () => ir(1),
                        ),
                        IconButton(
                          tooltip: l.navNueva,
                          icon: const Icon(Icons.add_box_outlined, size: 28),
                          onPressed: () {
                            ref.read(editorProvider.notifier).reiniciar();
                            context.push(AppRoutes.nueva);
                          },
                        ),
                        IconButton(
                          tooltip: l.actividad,
                          onPressed: () => context.push(AppRoutes.actividad),
                          icon: Badge(
                            key: const Key('avisos-nuevos-badge'),
                            isLabelVisible: (ref.watch(avisosNuevosProvider).valueOrNull ?? 0) > 0,
                            backgroundColor: Colors.red,
                            child: const Icon(Icons.favorite_border, size: 27),
                          ),
                        ),
                        IconButton(
                          tooltip: l.navPerfil,
                          onPressed: () => ir(2),
                          icon: Container(
                            padding: const EdgeInsets.all(1.5),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: enPerfil
                                    ? Theme.of(context).colorScheme.onSurface
                                    : Colors.transparent,
                                width: 1.5,
                              ),
                            ),
                            child: yo == null
                                ? const Icon(Icons.person_outline, size: 26)
                                : AvatarUsuario(yo, radio: 14),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                VerticalDivider(width: 1, thickness: 0.5, color: context.borde),
                Expanded(child: shell),
              ],
            )
          : shell,
      bottomNavigationBar: ancha
          ? null
          : DecoratedBox(
              key: const Key('barra-inferior'),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                border: Border(
                  top: BorderSide(color: Theme.of(context).colorScheme.outlineVariant, width: 0.5),
                ),
              ),
              child: SafeArea(
                top: false,
                child: SizedBox(
                  height: 52,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      IconButton(
                        tooltip: l.navInicio,
                        icon: Icon(enPerfil ? Icons.home_outlined : Icons.home_rounded, size: 28),
                        onPressed: () => ir(0),
                      ),
                      IconButton(
                        tooltip: l.navBuscar,
                        icon: Icon(enBuscar ? Icons.search_rounded : Icons.search, size: 28),
                        onPressed: () => ir(1),
                      ),
                      IconButton(
                        tooltip: l.navNueva,
                        icon: const Icon(Icons.add_box_outlined, size: 28),
                        onPressed: () {
                          ref.read(editorProvider.notifier).reiniciar();
                          context.push(AppRoutes.nueva);
                        },
                      ),
                      IconButton(
                        tooltip: l.navPerfil,
                        onPressed: () => ir(2),
                        icon: Container(
                          padding: const EdgeInsets.all(1.5),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: enPerfil
                                  ? Theme.of(context).colorScheme.onSurface
                                  : Colors.transparent,
                              width: 1.5,
                            ),
                          ),
                          child: yo == null
                              ? const Icon(Icons.person_outline, size: 26)
                              : AvatarUsuario(yo, radio: 14),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
