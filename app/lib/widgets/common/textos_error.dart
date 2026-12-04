import '../../l10n/generado/app_localizations.dart';
import '../../models/error_api.dart';

/// Título y texto que ve el usuario para cada error (tableros 15 y 15b de la maqueta).
(String, String?) textosError(AppLocalizations l, Object error) {
  if (error is! ErrorApi) return (l.errDesconocidoTitulo, error.toString());
  return switch (error.tipo) {
    TipoError.sesionExpirada => (l.errSesionExpiradaTitulo, l.errSesionExpiradaTexto),
    TipoError.sinRed => (l.errSinRedTitulo, l.errSinRedTexto),
    TipoError.tiempoAgotado => (l.errTiempoTitulo, l.errTiempoTexto),
    TipoError.imagenMuyGrande => (l.errImagenGrandeTitulo, l.errImagenGrandeTexto(error.maxLado ?? 4096)),
    TipoError.archivoMuyGrande => (l.errArchivoGrandeTitulo, error.mensaje),
    TipoError.formatoNoSoportado => (l.errFormatoTitulo, l.errFormatoTexto),
    TipoError.parametroNoPermitido => (l.errParametroTitulo, error.mensaje),
    TipoError.colaLlena => (l.errColaLlenaTitulo, l.errColaLlenaTexto),
    TipoError.sinGpu => (l.errSinGpuTitulo, l.errSinGpuTexto),
    TipoError.noEncontrado => (l.errNoEncontradoTitulo, error.mensaje),
    TipoError.noPermitido => (l.errNoPermitidoTitulo, error.mensaje),
    TipoError.conflicto => (l.errConflictoTitulo, error.mensaje),
    TipoError.desconocido => (l.errDesconocidoTitulo, error.mensaje),
  };
}
