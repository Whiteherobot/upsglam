import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../controllers/publicaciones_controller.dart';
import '../../l10n/generado/app_localizations.dart';
import '../../providers/app_providers.dart';
import '../../utils/pantalla.dart';
import '../../widgets/common/estado_vista.dart';
import '../../widgets/publicacion/tarjeta_publicacion.dart';

/// Pantalla 12: una publicación sola (desde el perfil o la actividad). Si es mía, el menú
/// "…" permite editar la descripción, ver el detalle de la edición o eliminarla.
class PublicacionScreen extends ConsumerWidget {
  const PublicacionScreen({super.key, required this.publicacionId});
  final String publicacionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final pub = ref.watch(publicacionProvider(publicacionId));
    return Scaffold(
      appBar: AppBar(title: Text(l.publicacion, style: const TextStyle(fontWeight: FontWeight.w700))),
      body: Centrado(
        child: pub.when(
        loading: () => const EstadoVista.cargando(),
        error: (e, _) => EstadoVista.error(
            error: e, alReintentar: () => ref.invalidate(publicacionProvider(publicacionId))),
        data: (p) => ListView(
          children: [
            TarjetaPublicacion(
              publicacion: p,
              alAlternarLike: (p) async {
                final repo = ref.read(repositorioProvider);
                p.meGusta ? await repo.quitarLike(p.id) : await repo.darLike(p.id);
                // El resto de pantallas (feed, perfil) se entera por Realtime.
                ref.invalidate(publicacionProvider(p.id));
              },
              alEliminar: () => context.pop(),
            ),
          ],
        ),
        ),
      ),
    );
  }
}
