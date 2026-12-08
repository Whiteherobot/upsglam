import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/app_providers.dart';
import '../../utils/constants/app_colores.dart';

/// Imagen de Storage (http), relativa al backend o local (file://, datos falsos).
class ImagenRed extends ConsumerWidget {
  const ImagenRed(this.url, {super.key, this.fit = BoxFit.cover, this.filtroColor});

  final String url;
  final BoxFit fit;

  /// Solo para las vistas previas aproximadas mientras no lleguen las de la GPU.
  final ColorFilter? filtroColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uri = Uri.tryParse(url);
    final Widget imagen;
    if (uri != null && uri.scheme == 'file') {
      imagen =
          Image.file(File.fromUri(uri), fit: fit, errorBuilder: (_, _, _) => _error(context));
    } else if (url.isEmpty) {
      imagen = _vacio(context);
    } else {
      imagen = CachedNetworkImage(
        imageUrl: ref.watch(resolverUrlProvider)(url),
        fit: fit,
        placeholder: (_, _) => _vacio(context),
        errorWidget: (_, _, _) => _error(context),
      );
    }
    final f = filtroColor;
    return f == null ? imagen : ColorFiltered(colorFilter: f, child: imagen);
  }

  Widget _vacio(BuildContext context) =>
      ColoredBox(color: context.fondoSuave, child: const SizedBox.expand());

  Widget _error(BuildContext context) => ColoredBox(
        color: context.fondoSuave,
        child: Center(
            child: Icon(Icons.broken_image_outlined, color: context.textoSecundario)),
      );
}
