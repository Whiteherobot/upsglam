import 'package:flutter/material.dart';

import '../../l10n/generado/app_localizations.dart';
import '../../models/procesamiento.dart';
import '../../utils/constants/app_colores.dart';
import '../../utils/tiempo.dart';

/// Métricas por solicitud que pide la guía: imagen, bloque, grid, hilos y tiempos GPU con unidades.
class TablaMetricas extends StatelessWidget {
  const TablaMetricas(this.proc, {super.key});
  final Procesamiento proc;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final m = proc.metricas;
    String dims(List<int> v) => '${v[0]}×${v[1]}';
    final transfer = (m?.h2dMs == null || m?.d2hMs == null) ? null : m!.h2dMs! + m.d2hMs!;
    final filas = <(String, String)>[
      (l.solicitud, '#${proc.id.length > 8 ? proc.id.substring(0, 8) : proc.id}'),
      if (proc.ancho != null) (l.imagen, '${proc.ancho}×${proc.alto}'),
      (l.bloque, m == null ? l.noDisponible : dims(m.bloque)),
      (l.grid, m == null ? l.noDisponible : dims(m.grid)),
      (l.hilosLanzados, m == null ? l.noDisponible : conEspacios(m.hilosTotales)),
      (l.tiempoKernel, ms(l, m?.kernelMs)),
      (l.transferencias, ms(l, transfer)),
      (l.tiempoGpu, ms(l, m?.gpuTotalMs)),
      if (proc.tiemposMs['espera_cola'] != null) (l.esperaCola, ms(l, proc.tiemposMs['espera_cola'])),
      if ((proc.tiemposMs['servicio'] ?? m?.servicioMs) != null)
        (l.tiempoServicio, ms(l, proc.tiemposMs['servicio'] ?? m?.servicioMs)),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Column(
        children: [
          for (final (k, v) in filas)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Expanded(
                      child: Text(k, style: const TextStyle(color: AppColores.textoSecundario))),
                  Text(v,
                      style: const TextStyle(
                          fontFamily: 'monospace', fontWeight: FontWeight.w600, fontSize: 13)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
