import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../controllers/feed_controller.dart';
import '../../l10n/generado/app_localizations.dart';
import '../../models/publicacion.dart';
import '../../utils/constants/app_colores.dart';

/// Publicación del feed: cabecera, foto cuadrada (doble toque = like), acciones y texto.
class TarjetaPublicacion extends ConsumerWidget {
  const TarjetaPublicacion({super.key, required this.publicacion});
  final Publicacion publicacion;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final p = publicacion;
    void like() => ref.read(feedControllerProvider.notifier).alternarLike(p).catchError((_) {});
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          leading: CircleAvatar(
            backgroundColor: AppColores.azul,
            foregroundColor: AppColores.oro,
            child: Text(p.autor.iniciales,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          ),
          title: Text(p.autor.usuario, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(p.filtro),
        ),
        GestureDetector(
          onDoubleTap: p.meGusta ? null : like,
          child: AspectRatio(
            aspectRatio: 1,
            child: CachedNetworkImage(
              imageUrl: p.urlImagen,
              fit: BoxFit.cover,
              placeholder: (_, _) => const ColoredBox(color: AppColores.fondoSuave),
              errorWidget: (_, _, _) => const ColoredBox(
                color: AppColores.fondoSuave,
                child: Icon(Icons.broken_image_outlined, color: AppColores.textoSecundario),
              ),
            ),
          ),
        ),
        Row(
          children: [
            IconButton(
              tooltip: 'Me gusta',
              onPressed: like,
              icon: Icon(p.meGusta ? Icons.favorite : Icons.favorite_border,
                  color: p.meGusta ? AppColores.error : AppColores.tinta),
            ),
            IconButton(
              tooltip: 'Comentar',
              onPressed: () {},
              icon: const Icon(Icons.mode_comment_outlined),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(l.meGusta(p.likes), style: const TextStyle(fontWeight: FontWeight.w700)),
              Text.rich(TextSpan(children: [
                TextSpan(
                    text: '${p.autor.usuario} ',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                TextSpan(text: p.descripcion),
              ])),
              Text(l.verComentarios(p.comentarios),
                  style: const TextStyle(color: AppColores.textoSecundario)),
            ],
          ),
        ),
      ],
    );
  }
}
