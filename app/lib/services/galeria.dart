import 'dart:io' show Platform;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:photo_manager/photo_manager.dart';

/// Una foto de la galería del dispositivo.
class FotoGaleria {
  const FotoGaleria({required this.id, required this.nombre, required this.miniatura, required this.completa});
  final String id;
  final String nombre;
  final Future<Uint8List?> Function() miniatura;

  /// La foto lista para el editor (lado mayor acotado, orientación ya aplicada).
  final Future<Uint8List?> Function() completa;
}

enum PermisoGaleria { concedido, denegado, noDisponible }

/// Galería tipo Instagram dentro de la app. En web, escritorio y pruebas no hay galería
/// del sistema: [noDisponible] y la pantalla cae al selector de image_picker.
abstract class Galeria {
  Future<PermisoGaleria> pedirPermiso();
  Future<List<FotoGaleria>> fotos({required int pagina, int porPagina = 60});
  Future<void> abrirAjustes();
}

class GaleriaDispositivo implements Galeria {
  GaleriaDispositivo({this.ladoMax = 2048});
  final int ladoMax;
  AssetPathEntity? _recientes;

  static const _opciones = PermissionRequestOption(
    androidPermission: AndroidPermission(type: RequestType.image, mediaLocation: false),
  );

  @override
  Future<PermisoGaleria> pedirPermiso() async {
    final estado = await PhotoManager.requestPermissionExtend(requestOption: _opciones);
    return estado.hasAccess ? PermisoGaleria.concedido : PermisoGaleria.denegado;
  }

  @override
  Future<List<FotoGaleria>> fotos({required int pagina, int porPagina = 60}) async {
    _recientes ??= (await PhotoManager.getAssetPathList(type: RequestType.image, onlyAll: true))
        .firstOrNull;
    final album = _recientes;
    if (album == null) return const [];
    final lista = await album.getAssetListPaged(page: pagina, size: porPagina);
    return [
      for (final a in lista)
        FotoGaleria(
          id: a.id,
          nombre: a.title ?? 'foto_${a.id}.jpg',
          miniatura: () => a.thumbnailDataWithSize(const ThumbnailSize.square(240), quality: 80),
          completa: () => a.thumbnailDataWithSize(ThumbnailSize(ladoMax, ladoMax), quality: 92),
        ),
    ];
  }

  @override
  Future<void> abrirAjustes() => PhotoManager.openSetting();
}

class GaleriaNoDisponible implements Galeria {
  const GaleriaNoDisponible();
  @override
  Future<PermisoGaleria> pedirPermiso() async => PermisoGaleria.noDisponible;
  @override
  Future<List<FotoGaleria>> fotos({required int pagina, int porPagina = 60}) async => const [];
  @override
  Future<void> abrirAjustes() async {}
}

bool get galeriaDelSistemaDisponible => !kIsWeb && (Platform.isAndroid || Platform.isIOS);
