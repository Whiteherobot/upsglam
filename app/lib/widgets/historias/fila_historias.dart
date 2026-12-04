import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../controllers/historias_controller.dart';
import '../../l10n/generado/app_localizations.dart';
import '../../models/historia.dart';
import '../../routes/app_routes.dart';
import '../../utils/constants/app_colores.dart';
import '../common/avatar_usuario.dart';

class FilaHistorias extends ConsumerWidget {
  const FilaHistorias({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final historias = ref.watch(historiasProvider);
    final perfil = ref.watch(miPerfilHistoriasProvider);

    if (historias.isLoading || perfil.isLoading) {
      return const SizedBox(height: 116, child: Center(child: CircularProgressIndicator()));
    }
    if (historias.hasError || perfil.hasError) {
      return SizedBox(
        height: 116,
        child: Center(
          child: TextButton.icon(
            onPressed: () {
              ref.invalidate(historiasProvider);
              ref.invalidate(miPerfilHistoriasProvider);
            },
            icon: const Icon(Icons.refresh),
            label: Text(l.historiasError),
          ),
        ),
      );
    }

    final yo = perfil.requireValue;
    final grupos = historias.requireValue;
    final propios = grupos.where((g) => g.autor.id == yo.id);
    final propio = propios.isEmpty
        ? GrupoHistorias(autor: yo, todasVistas: true, historias: const [])
        : propios.first;
    final ordenados = [propio, ...grupos.where((g) => g.autor.id != yo.id)];

    return SizedBox(
      height: 116,
      child: ListView.separated(
        key: const Key('fila-historias'),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        scrollDirection: Axis.horizontal,
        itemCount: ordenados.length,
        separatorBuilder: (_, _) => const SizedBox(width: 14),
        itemBuilder: (context, index) {
          final grupo = ordenados[index];
          final esMia = grupo.autor.id == yo.id;
          final tieneHistorias = grupo.historias.isNotEmpty;
          return SizedBox(
            width: 68,
            child: InkWell(
              key: ValueKey('historia-autor-${grupo.autor.id}'),
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                if (!tieneHistorias && esMia) {
                  context.push(AppRoutes.camara);
                } else if (tieneHistorias) {
                  context.push(AppRoutes.historiasDe(index), extra: ordenados);
                }
              },
              child: Column(
                children: [
                  _AvatarHistoria(
                    grupo: grupo,
                    agregar: esMia && !tieneHistorias,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    esMia ? l.tuHistoria : grupo.autor.usuario,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _AvatarHistoria extends StatelessWidget {
  const _AvatarHistoria({
    required this.grupo,
    required this.agregar,
  });

  final GrupoHistorias grupo;
  final bool agregar;

  @override
  Widget build(BuildContext context) {
    final Widget avatar = AvatarUsuario(grupo.autor, radio: 27);
    final contenido = grupo.todasVistas
        ? Container(
            padding: const EdgeInsets.all(3),
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              border: Border.fromBorderSide(BorderSide(color: AppColores.borde, width: 2)),
            ),
            child: avatar,
          )
        : Container(
            padding: const EdgeInsets.all(3),
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: [AppColores.oro, Color(0xFFD98B00)]),
            ),
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: avatar,
            ),
          );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        contenido,
        if (agregar)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: 22,
              height: 22,
              decoration: const BoxDecoration(
                color: AppColores.azul,
                shape: BoxShape.circle,
                border: Border.fromBorderSide(BorderSide(color: Colors.white, width: 2)),
              ),
              child: const Icon(Icons.add, size: 15, color: Colors.white),
            ),
          ),
      ],
    );
  }
}
