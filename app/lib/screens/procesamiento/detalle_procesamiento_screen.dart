import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../controllers/publicaciones_controller.dart';
import '../../l10n/generado/app_localizations.dart';
import '../../models/procesamiento.dart';
import '../../providers/app_providers.dart';
import '../../routes/app_routes.dart';
import '../../utils/constants/app_colores.dart';
import '../../utils/constants/app_filtros.dart';
import '../../widgets/common/estado_vista.dart';
import '../../widgets/common/hoja_opciones.dart';
import '../../widgets/common/imagen_red.dart';
import '../../widgets/publicacion/tabla_metricas.dart';

/// Pantalla 13: Antes / Después, datos de la edición y, en modo desarrollador, las métricas GPU.
class DetalleProcesamientoScreen extends ConsumerStatefulWidget {
  const DetalleProcesamientoScreen({super.key, required this.procesamientoId});
  final String procesamientoId;

  @override
  ConsumerState<DetalleProcesamientoScreen> createState() => _DetalleState();
}

class _DetalleState extends ConsumerState<DetalleProcesamientoScreen> {
  bool _antes = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final proc = ref.watch(procesamientoProvider(widget.procesamientoId));
    return Scaffold(
      appBar: AppBar(
          title: Text(l.detallesEdicion, style: const TextStyle(fontWeight: FontWeight.w700))),
      body: proc.when(
        loading: () => const EstadoVista.cargando(),
        error: (e, _) => EstadoVista.error(
            error: e,
            alReintentar: () => ref.invalidate(procesamientoProvider(widget.procesamientoId))),
        data: (p) => _contenido(l, p),
      ),
    );
  }

  Widget _contenido(AppLocalizations l, Procesamiento p) {
    final modoDev = ref.watch(modoDesarrolladorProvider);
    final nivel = switch (p.nivel) {
      'bajo' => l.nivelBajo,
      'alto' => l.nivelAlto,
      _ => l.nivelMedio,
    };
    final estado = switch (p.estado) {
      EstadoProcesamiento.fallida => l.estadoFallida,
      EstadoProcesamiento.enCola || EstadoProcesamiento.procesando => l.estadoEnCurso,
      _ => p.publicado ? l.estadoPublicada : l.estadoSinPublicar,
    };
    final url = _antes ? (p.urlOriginal ?? p.urlResultado) : p.urlResultado;
    return ListView(
      children: [
        AspectRatio(aspectRatio: 1, child: ImagenRed(url ?? '')),
        Padding(
          padding: const EdgeInsets.all(12),
          child: SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: true, label: Text(l.antes)),
              ButtonSegment(value: false, label: Text(l.despues)),
            ],
            selected: {_antes},
            onSelectionChanged: (s) => setState(() => _antes = s.first),
          ),
        ),
        for (final (k, v) in [
          (l.filtro, AppFiltros.nombre(p.filtro)),
          (l.nivel, nivel),
          (l.fecha, DateFormat('d MMM yyyy, HH:mm', 'es').format(p.creado)),
          (l.estado, estado),
        ])
          ListTile(
            dense: true,
            title: Text(k, style: const TextStyle(color: AppColores.textoSecundario, fontSize: 14)),
            trailing: Text(v, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
          ),
        if (p.error != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(p.error!, style: const TextStyle(color: AppColores.error)),
          ),
        if (modoDev) ...[
          const Divider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Text(l.modoDesarrollador,
                style: const TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.7,
                    color: AppColores.oroTexto)),
          ),
          TablaMetricas(p),
        ],
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            spacing: 12,
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                  onPressed: p.urlResultado == null ? null : () => _descargar(p.urlResultado!),
                  icon: const Icon(Icons.download_outlined),
                  label: Text(l.descargar),
                ),
              ),
              if (p.publicado)
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                    onPressed: () => context.push(AppRoutes.publicacionDe(p.publicacionId!)),
                    child: Text(l.verPublicacion),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _descargar(String url) async {
    final l = AppLocalizations.of(context);
    try {
      await ref.read(accionesProvider).guardarEnGaleria(url);
      if (mounted) avisar(context, l.guardadaEnGaleria);
    } catch (_) {
      if (mounted) avisar(context, l.noSePudoGuardar);
    }
  }
}
