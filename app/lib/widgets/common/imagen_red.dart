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

  static const _vacio = ColoredBox(color: AppColores.fondoSuave, child: SizedBox.expand());

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uri = Uri.tryParse(url);
    final Widget imagen;
    if (uri != null && uri.scheme == 'file') {
      imagen = Image.file(File.fromUri(uri), fit: fit, errorBuilder: (_, _, _) => _error());
    } else if (url.isEmpty) {
      imagen = _vacio;
    } else {
      imagen = CachedNetworkImage(
        imageUrl: ref.watch(resolverUrlProvider)(url),
        fit: fit,
        placeholder: (_, _) => _vacio,
        errorWidget: (_, _, _) => _error(),
      );
    }
    final f = filtroColor;
    return f == null ? imagen : ColorFiltered(colorFilter: f, child: imagen);
  }

  Widget _error() => const ColoredBox(
        color: AppColores.fondoSuave,
        child: Center(child: Icon(Icons.broken_image_outlined, color: AppColores.textoSecundario)),
      );
}
