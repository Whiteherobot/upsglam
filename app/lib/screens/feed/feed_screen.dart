import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../controllers/feed_controller.dart';
import '../../l10n/generado/app_localizations.dart';
import '../../routes/app_routes.dart';
import '../../widgets/common/aviso_datos_falsos.dart';
import '../../widgets/common/estado_vista.dart';
import '../../widgets/common/logo_upsglam.dart';
import 'tarjeta_publicacion.dart';

class FeedScreen extends ConsumerWidget {
  const FeedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final feed = ref.watch(feedControllerProvider);
    return Scaffold(
      appBar: AppBar(
        title: const LogoUpsglam(),
        actions: [
          IconButton(
            tooltip: l.configuracion,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push(AppRoutes.configuracion),
          ),
        ],
      ),
      body: Column(
        children: [
          const AvisoDatosFalsos(),
          Expanded(
            child: feed.when(
              skipLoadingOnRefresh: true,
              loading: () => const EstadoVista.cargando(),
              error: (e, _) => EstadoVista.error(
                error: e,
                alReintentar: () => ref.invalidate(feedControllerProvider),
              ),
              data: (pubs) => pubs.isEmpty
                  ? EstadoVista.vacio(titulo: l.feedVacioTitulo, texto: l.feedVacioTexto)
                  : RefreshIndicator(
                      onRefresh: () => ref.read(feedControllerProvider.notifier).recargar(),
                      child: ListView.builder(
                        itemCount: pubs.length,
                        itemBuilder: (_, i) => TarjetaPublicacion(publicacion: pubs[i]),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
