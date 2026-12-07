import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../controllers/editor_controller.dart';
import '../../controllers/feed_controller.dart';
import '../../controllers/publicaciones_controller.dart';
import '../../l10n/generado/app_localizations.dart';
import '../../routes/app_routes.dart';
import '../../widgets/common/aviso_datos_falsos.dart';
import '../../widgets/common/estado_vista.dart';
import '../../widgets/common/logo_upsglam.dart';
import '../../widgets/historias/fila_historias.dart';
import '../../widgets/publicacion/tarjeta_publicacion.dart';

class FeedScreen extends ConsumerWidget {
  const FeedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final feed = ref.watch(feedControllerProvider);
    final avisosNuevos = ref.watch(avisosNuevosProvider).valueOrNull ?? 0;
    final alcance = ref.watch(alcanceFeedProvider);
    void nueva() {
      ref.read(editorProvider.notifier).reiniciar();
      context.push(AppRoutes.nueva);
    }

    return Scaffold(
      appBar: AppBar(
        title: const LogoUpsglam(),
        actions: [
          IconButton(
            tooltip: l.navNueva,
            icon: const Icon(Icons.add_box_outlined),
            onPressed: nueva,
          ),
          IconButton(
            tooltip: l.actividad,
            icon: Badge(
              key: const Key('avisos-nuevos-badge'),
              isLabelVisible: avisosNuevos > 0,
              backgroundColor: Colors.red,
              label: Text(avisosNuevos > 9 ? '9+' : '$avisosNuevos'),
              child: const Icon(Icons.favorite_border),
            ),
            onPressed: () => context.push(AppRoutes.actividad),
          ),
        ],
      ),
      // Deslizar hacia la derecha abre la cámara, como en Instagram.
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onHorizontalDragEnd: (d) {
          if ((d.primaryVelocity ?? 0) > 300) context.push(AppRoutes.camara);
        },
        child: Column(
        children: [
          const AvisoDatosFalsos(),
          const FilaHistorias(),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<String>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: 'todos', label: Text(l.feedTodaUps)),
                  ButtonSegment(value: 'sede', label: Text(l.feedMiSede)),
                  ButtonSegment(value: 'carrera', label: Text(l.feedMiCarrera)),
                ],
                selected: {alcance},
                onSelectionChanged: (seleccion) => ref
                    .read(alcanceFeedProvider.notifier)
                    .filtrar(seleccion.first),
              ),
            ),
          ),
          Expanded(
            child: feed.when(
              skipLoadingOnRefresh: true,
              loading: () => const EstadoVista.cargando(),
              error: (e, _) => EstadoVista.error(
                error: e,
                alReintentar: () => ref.invalidate(feedControllerProvider),
              ),
              data: (pubs) => RefreshIndicator(
                onRefresh: () =>
                    ref.read(feedControllerProvider.notifier).recargar(),
                child: pubs.isEmpty
                    // ListView para que el gesto de refrescar funcione también vacío.
                    ? ListView(
                        children: [
                          SizedBox(
                            height: 480,
                            child: EstadoVista.vacio(
                              titulo: l.feedVacioTitulo,
                              texto: l.feedVacioTexto,
                              accion: FilledButton(
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size(200, 48),
                                ),
                                onPressed: nueva,
                                child: Text(l.subirPrimeraFoto),
                              ),
                            ),
                          ),
                        ],
                      )
                    : ListView.builder(
                        itemCount: pubs.length,
                        itemBuilder: (_, i) {
                          // A 3 del final se piden las siguientes 20.
                          if (i == pubs.length - 3 || i == pubs.length - 1) {
                            ref
                                .read(feedControllerProvider.notifier)
                                .cargarMas();
                          }
                          return TarjetaPublicacion(
                            publicacion: pubs[i],
                            alAlternarLike: (p) => ref
                                .read(feedControllerProvider.notifier)
                                .alternarLike(p),
                          );
                        },
                      ),
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }
}
