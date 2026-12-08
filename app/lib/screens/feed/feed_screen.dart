import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../controllers/editor_controller.dart';
import '../../controllers/feed_controller.dart';
import '../../controllers/publicaciones_controller.dart';
import '../../l10n/generado/app_localizations.dart';
import '../../models/publicacion.dart';
import '../../routes/app_routes.dart';
import '../../widgets/common/aviso_datos_falsos.dart';
import '../../widgets/common/estado_vista.dart';
import '../../utils/constants/app_colores.dart';
import '../../utils/pantalla.dart';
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
    final ancha = esAncha(context);
    void nueva() {
      ref.read(editorProvider.notifier).reiniciar();
      context.push(AppRoutes.nueva);
    }

    return Scaffold(
      appBar: AppBar(
        title: const LogoUpsglam(),
        actions: [
          if (!ancha) ...[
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
        ],
      ),
      // Deslizar hacia la derecha abre la cámara, como en Instagram.
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onHorizontalDragEnd: (d) {
          if ((d.primaryVelocity ?? 0) > 300) context.push(AppRoutes.camara);
        },
        child: ancha
            ? Centrado(
                maxAncho: 600,
                child: SizedBox(
                  width: double.infinity,
                  child: _contenido(context, ref, l, feed, alcance, nueva),
                ),
              )
            : _contenido(context, ref, l, feed, alcance, nueva),
      ),
    );
  }

  Widget _contenido(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l,
    AsyncValue<List<Publicacion>> feed,
    String alcance,
    VoidCallback nueva,
  ) {
    return Column(
        children: [
          const AvisoDatosFalsos(),
          const FilaHistorias(),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
            child: _SelectorAlcance(
              opciones: [
                ('todos', l.feedTodaUps),
                ('sede', l.feedMiSede),
                ('carrera', l.feedMiCarrera),
              ],
              elegida: alcance,
              alElegir: (a) => ref.read(alcanceFeedProvider.notifier).filtrar(a),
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
      );
  }
}


/// Selector tipo píldora para el alcance del feed: fondo suave y la opción elegida
/// resaltada (azul UPS en claro, dorado en oscuro) con una transición corta.
class _SelectorAlcance extends StatelessWidget {
  const _SelectorAlcance({required this.opciones, required this.elegida, required this.alElegir});
  final List<(String, String)> opciones;
  final String elegida;
  final ValueChanged<String> alElegir;

  @override
  Widget build(BuildContext context) {
    final oscuro = Theme.of(context).brightness == Brightness.dark;
    final fondoActivo = oscuro ? const Color(0xFFFDB913) : AppColores.azul;
    final textoActivo = oscuro ? AppColores.azul : Colors.white;
    return Container(
      height: 38,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: context.fondoSuave,
        borderRadius: BorderRadius.circular(19),
      ),
      child: Row(
        children: [
          for (final (valor, texto) in opciones)
            Expanded(
              child: Semantics(
                button: true,
                selected: valor == elegida,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => alElegir(valor),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOut,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: valor == elegida ? fondoActivo : Colors.transparent,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 180),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: valor == elegida ? FontWeight.w700 : FontWeight.w500,
                        color: valor == elegida ? textoActivo : context.textoSecundario,
                      ),
                      child: Text(texto, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
