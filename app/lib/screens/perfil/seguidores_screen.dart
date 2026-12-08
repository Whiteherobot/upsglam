import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../controllers/publicaciones_controller.dart';
import '../../l10n/generado/app_localizations.dart';
import '../../models/perfil.dart';
import '../../routes/app_routes.dart';
import '../../utils/pantalla.dart';
import '../../widgets/common/avatar_usuario.dart';
import '../../widgets/common/estado_vista.dart';
import '../../widgets/perfil/boton_seguir.dart';

class SeguidoresScreen extends ConsumerWidget {
  const SeguidoresScreen({
    required this.usuarioId,
    required this.mostrarSeguidores,
    super.key,
  });

  final String usuarioId;
  final bool mostrarSeguidores;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final perfiles = mostrarSeguidores
        ? ref.watch(seguidoresProvider(usuarioId))
        : ref.watch(seguidosProvider(usuarioId));
    return Scaffold(
      appBar: AppBar(
        title: Text(mostrarSeguidores ? l.seguidores : l.seguidos),
      ),
      body: Centrado(
        child: perfiles.when(
          loading: () => const EstadoVista.cargando(),
          error: (e, _) => EstadoVista.error(
            error: e,
            alReintentar: () => ref.invalidate(
              mostrarSeguidores ? seguidoresProvider(usuarioId) : seguidosProvider(usuarioId),
            ),
          ),
          data: (lista) => lista.isEmpty
              ? EstadoVista.vacio(
                  titulo: mostrarSeguidores ? l.seguidores : l.seguidos,
                  texto: mostrarSeguidores ? l.sinSeguidores : l.sinSeguidos,
                )
              : ListView.builder(
                  itemCount: lista.length,
                  itemBuilder: (context, index) => _FilaPerfil(perfil: lista[index]),
                ),
        ),
      ),
    );
  }
}

class _FilaPerfil extends StatelessWidget {
  const _FilaPerfil({required this.perfil});
  final Perfil perfil;

  @override
  Widget build(BuildContext context) => ListTile(
        leading: AvatarUsuario(perfil, radio: 22),
        title: Text(perfil.usuario, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(perfil.nombre),
        trailing: BotonSeguir(perfil: perfil),
        onTap: () => context.push(AppRoutes.perfilDe(perfil.id)),
      );
}
