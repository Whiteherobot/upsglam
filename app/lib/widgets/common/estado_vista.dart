import 'package:flutter/material.dart';

import '../../l10n/generado/app_localizations.dart';
import '../../models/error_api.dart';
import '../../utils/constants/app_colores.dart';
import 'textos_error.dart';

/// Estado común de cada pantalla: cargando, vacío o error (con "sin conexión" aparte).
class EstadoVista extends StatelessWidget {
  const EstadoVista.cargando({super.key})
      : _tipo = _Tipo.cargando,
        titulo = null,
        texto = null,
        error = null,
        alReintentar = null,
        accion = null;

  const EstadoVista.vacio({super.key, required this.titulo, this.texto, this.accion})
      : _tipo = _Tipo.vacio,
        error = null,
        alReintentar = null;

  const EstadoVista.error({super.key, required this.error, this.alReintentar})
      : _tipo = _Tipo.error,
        titulo = null,
        texto = null,
        accion = null;

  final _Tipo _tipo;
  final String? titulo;
  final String? texto;
  final Object? error;
  final VoidCallback? alReintentar;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    if (_tipo == _Tipo.cargando) {
      return const Center(child: CircularProgressIndicator());
    }
    final l = AppLocalizations.of(context);
    final esSinRed = error is ErrorApi && (error as ErrorApi).tipo == TipoError.sinRed;
    final (t, x) = switch (_tipo) {
      _Tipo.error when esSinRed => (l.sinConexionTitulo, l.sinConexionTexto),
      _Tipo.error => textosError(l, error!),
      _ => (titulo!, texto),
    };
    final detalle = error is ErrorApi ? (error as ErrorApi).detalle : null;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _tipo == _Tipo.vacio
                  ? Icons.grid_view_rounded
                  : (esSinRed ? Icons.wifi_off_rounded : Icons.error_outline_rounded),
              size: 64,
              color: _tipo == _Tipo.vacio ? AppColores.borde : AppColores.textoSecundario,
            ),
            const SizedBox(height: 14),
            Text(t,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            if (x != null) ...[
              const SizedBox(height: 8),
              Text(x,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14, color: AppColores.textoSecundario, height: 1.5)),
            ],
            if (detalle != null) ...[
              const SizedBox(height: 10),
              Text(detalle,
                  style: const TextStyle(
                      fontFamily: 'monospace', fontSize: 12, color: AppColores.textoSecundario)),
            ],
            if (alReintentar != null) ...[
              const SizedBox(height: 16),
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(160, 48)),
                onPressed: alReintentar,
                child: Text(l.reintentar),
              ),
            ],
            if (accion != null) ...[const SizedBox(height: 16), accion!],
          ],
        ),
      ),
    );
  }
}

enum _Tipo { cargando, vacio, error }
