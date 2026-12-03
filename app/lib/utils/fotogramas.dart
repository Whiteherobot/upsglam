import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// Lado largo de las vistas previas del carrusel. Igual que el contrato de
/// `POST /vistas-previas` del GPU (lo reduce a 256 px), así viajan pocos KB.
const ladoVistaPrevia = 256;

/// Un plano del fotograma, copiado del `CameraImage` para poder pasarlo a otro isolate.
class PlanoCrudo {
  const PlanoCrudo(this.bytes, this.bytesPorFila, this.bytesPorPixel);
  final Uint8List bytes;
  final int bytesPorFila;
  final int bytesPorPixel;
}

/// Fotograma de la cámara sin procesar: BGRA (iOS) o YUV 420 (Android).
class FotogramaCrudo {
  const FotogramaCrudo({
    required this.ancho,
    required this.alto,
    required this.bgra,
    required this.planos,
    this.rotacion = 0,
    this.espejo = false,
  });

  final int ancho;
  final int alto;
  final bool bgra;
  final List<PlanoCrudo> planos;

  /// Grados que hay que girar para verlo derecho (sensorOrientation de la cámara).
  final int rotacion;

  /// La cámara frontal se muestra en espejo; la miniatura debe coincidir con la vista.
  final bool espejo;
}

/// Convierte el fotograma en un JPEG pequeño. Corre en otro isolate: hacerlo en el
/// hilo de la UI cada 1,5 s haría saltar la vista de la cámara.
Future<Uint8List> fotogramaAJpeg(FotogramaCrudo f) => compute(_aJpeg, f);

/// Solo para fotos ya en JPEG/PNG (imagen de prueba o galería): la deja en 256 px.
Future<Uint8List> miniaturaJpeg(Uint8List bytes) => compute(_miniatura, bytes);

Uint8List _miniatura(Uint8List bytes) {
  final foto = img.decodeImage(bytes);
  if (foto == null) return bytes;
  final o = img.bakeOrientation(foto);
  final r = o.width >= o.height
      ? img.copyResize(o, width: ladoVistaPrevia)
      : img.copyResize(o, height: ladoVistaPrevia);
  return img.encodeJpg(r, quality: 80);
}

Uint8List _aJpeg(FotogramaCrudo f) {
  // Muestreo directo al tamaño final: convertir 1920×1080 entero y luego reducir
  // sería ~30 veces más trabajo para una miniatura de 256 px.
  final largo = f.ancho > f.alto ? f.ancho : f.alto;
  final paso = largo <= ladoVistaPrevia ? 1 : (largo / ladoVistaPrevia).ceil();
  final w = f.ancho ~/ paso;
  final h = f.alto ~/ paso;
  var salida = img.Image(width: w, height: h);
  for (var y = 0; y < h; y++) {
    final sy = y * paso;
    for (var x = 0; x < w; x++) {
      final sx = x * paso;
      if (f.bgra) {
        final p = f.planos[0];
        final i = sy * p.bytesPorFila + sx * 4;
        salida.setPixelRgb(x, y, p.bytes[i + 2], p.bytes[i + 1], p.bytes[i]);
      } else {
        final yp = f.planos[0], up = f.planos[1], vp = f.planos[2];
        final yy = yp.bytes[sy * yp.bytesPorFila + sx];
        final ci = (sy >> 1) * up.bytesPorFila + (sx >> 1) * up.bytesPorPixel;
        final u = up.bytes[ci] - 128;
        final v = vp.bytes[(sy >> 1) * vp.bytesPorFila + (sx >> 1) * vp.bytesPorPixel] - 128;
        salida.setPixelRgb(
          x,
          y,
          (yy + 1.402 * v).round().clamp(0, 255),
          (yy - 0.344136 * u - 0.714136 * v).round().clamp(0, 255),
          (yy + 1.772 * u).round().clamp(0, 255),
        );
      }
    }
  }
  if (f.rotacion != 0) salida = img.copyRotate(salida, angle: f.rotacion);
  if (f.espejo) salida = img.flipHorizontal(salida);
  return img.encodeJpg(salida, quality: 80);
}

/// Paisaje sintético para el simulador de iPhone (no tiene cámara) y las pruebas:
/// así se puede ver la pantalla y el GPU recibe fotogramas igual que con la cámara.
Future<Uint8List> imagenDePrueba() => compute(_prueba, 720);

Uint8List _prueba(int ancho) {
  final alto = ancho * 16 ~/ 9;
  final im = img.Image(width: ancho, height: alto);
  final horizonte = alto * 3 ~/ 5;
  for (var y = 0; y < alto; y++) {
    for (var x = 0; x < ancho; x++) {
      final cielo = y < horizonte;
      im.setPixelRgb(
        x,
        y,
        cielo ? 110 + y * 80 ~/ horizonte : 30 + x * 40 ~/ ancho,
        cielo ? 150 + y * 60 ~/ horizonte : 85 + (y - horizonte) * 30 ~/ (alto - horizonte),
        cielo ? 225 : 55,
      );
    }
  }
  img.fillCircle(
    im,
    x: ancho * 7 ~/ 10,
    y: alto ~/ 4,
    radius: ancho ~/ 9,
    color: img.ColorRgb8(242, 183, 5),
  );
  // Edificio para que Contornos, Bordes y Relieve tengan líneas que mostrar.
  img.fillRect(
    im,
    x1: ancho ~/ 8,
    y1: horizonte - alto ~/ 5,
    x2: ancho * 3 ~/ 8,
    y2: horizonte,
    color: img.ColorRgb8(11, 45, 91),
  );
  for (var f = 0; f < 4; f++) {
    for (var c = 0; c < 3; c++) {
      final x1 = ancho ~/ 8 + 14 + c * (ancho ~/ 13);
      final y1 = horizonte - alto ~/ 5 + 16 + f * (alto ~/ 26);
      img.fillRect(
        im,
        x1: x1,
        y1: y1,
        x2: x1 + ancho ~/ 26,
        y2: y1 + alto ~/ 50,
        color: img.ColorRgb8(253, 185, 19),
      );
    }
  }
  return img.encodeJpg(im, quality: 90);
}
