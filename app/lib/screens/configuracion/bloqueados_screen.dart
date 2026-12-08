import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../controllers/publicaciones_controller.dart';
import '../../l10n/generado/app_localizations.dart';
import '../../widgets/common/avatar_usuario.dart';
import '../../widgets/common/estado_vista.dart';
import '../../utils/pantalla.dart';

class BloqueadosScreen extends ConsumerWidget {
  const BloqueadosScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.usuariosBloqueados)),
      body: Centrado(
        child: ref.watch(bloqueadosProvider).when(
            loading: () => const EstadoVista.cargando(),
            error: (e, _) => EstadoVista.error(
                error: e, alReintentar: () => ref.invalidate(bloqueadosProvider)),
            data: (lista) => lista.isEmpty
                ? EstadoVista.vacio(titulo: l.sinBloqueados)
                : ListView(
                    children: [
                      for (final p in lista)
                        ListTile(
                          leading: AvatarUsuario(p, radio: 20),
                          title: Text(p.usuario,
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text(p.nombre),
                          trailing: OutlinedButton(
                            onPressed: () => ref.read(accionesProvider).desbloquear(p.id),
                            child: Text(l.desbloquear),
                          ),
                        ),
                    ],
                  ),
          ),
        ),
    );
  }
}
