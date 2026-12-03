
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// Reduce la foto para que su lado mayor no pase de `maxLado` y la deja en JPEG.
/// Corre en otro isolate: decodificar 6000×4000 en el hilo de la UI congela la app.
Future<Uint8List> reducirFoto(Uint8List bytes, int maxLado) =>
    compute(_reducir, (bytes, maxLado));

Uint8List _reducir((Uint8List, int) args) {
  final (bytes, maxLado) = args;
  final foto = img.decodeImage(bytes);
  if (foto == null) return bytes;
  final orientada = img.bakeOrientation(foto);
  final lado = orientada.width > orientada.height ? orientada.width : orientada.height;
  final salida = lado <= maxLado
      ? orientada
      : (orientada.width >= orientada.height
          ? img.copyResize(orientada, width: maxLado, interpolation: img.Interpolation.average)
          : img.copyResize(orientada, height: maxLado, interpolation: img.Interpolation.average));
  return img.encodeJpg(salida, quality: 92);
}
