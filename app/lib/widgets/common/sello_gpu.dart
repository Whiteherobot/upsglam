import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/generado/app_localizations.dart';
import '../../models/publicacion.dart';
import '../../providers/app_providers.dart';
import '../../routes/app_routes.dart';
import '../../utils/constants/app_colores.dart';
import '../../utils/constants/app_filtros.dart';

class SelloGpu extends ConsumerWidget {
  const SelloGpu({super.key, required Publicacion publicacion})
      : publicacion = publicacion,
        _kernelMs = null,
        _filtro = null,
        _procesamientoId = null,
        esMia = false,
        envolver = null;

  const SelloGpu.historia({
    super.key,
    required double? kernelMs,
    required String filtro,
    required String procesamientoId,
    required this.esMia,
    this.envolver,
  })  : publicacion = null,
        _kernelMs = kernelMs,
        _filtro = filtro,
        _procesamientoId = procesamientoId;

  final Publicacion? publicacion;
  final double? _kernelMs;
  final String? _filtro;
  final String? _procesamientoId;
  final bool esMia;

  /// Deja que quien muestra el sello haga algo antes y después de abrir la hoja.
  final Future<void> Function(Future<void> Function())? envolver;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kernelMs = _kernelMs ?? publicacion?.kernelMs;
    if (kernelMs == null) return const SizedBox.shrink();

    final l = AppLocalizations.of(context);
    final kernel = _ms(kernelMs);
    final gpuTotalMs = publicacion?.gpuTotalMs;
    final gpuTotal = gpuTotalMs == null ? '—' : _ms(gpuTotalMs);
    final filtro = _filtro ?? publicacion?.filtro ?? '';
    return Material(
      color: AppColores.azul.withValues(alpha: 0.86),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: const Key('sello-gpu'),
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          final autor = publicacion?.autor.id;
          final propio = esMia || (autor != null && autor == ref.read(miIdProvider));
          Future<void> abrir() => _mostrarRecorrido(context, l, kernel, gpuTotal, filtro, propio);
          envolver == null ? abrir() : envolver!(abrir);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Text(
            l.selloGpu(kernel),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _mostrarRecorrido(
      BuildContext context, AppLocalizations l, String kernel, String gpuTotal, String filtro,
      bool propio) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColores.borde,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(l.selloGpuTitulo,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              _PasoGpu(numero: '1', texto: l.selloGpuPasoFoto),
              _PasoGpu(
                numero: '2',
                texto: l.selloGpuPasoKernel(AppFiltros.nombre(filtro)),
              ),
              _PasoGpu(numero: '3', texto: l.selloGpuPasoMetricas(kernel, gpuTotal)),
              _PasoGpu(numero: '4', texto: l.selloGpuPasoTelefono),
              // El detalle técnico solo existe para mis propios procesamientos.
              if (propio) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => context.push(AppRoutes.procesamientoDe(
                        _procesamientoId ?? publicacion?.procesamientoId ?? '')),
                    child: Text(l.selloGpuDetalleTecnico),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static String _ms(double valor) => valor.toStringAsFixed(2).replaceAll('.', ',');
}

class _PasoGpu extends StatelessWidget {
  const _PasoGpu({required this.numero, required this.texto});

  final String numero;
  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 13,
              backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.15),
              child: Text(numero,
                  style: TextStyle(color: Theme.of(context).colorScheme.primary)),
            ),
            const SizedBox(width: 12),
            Expanded(child: Padding(padding: const EdgeInsets.only(top: 3), child: Text(texto))),
          ],
        ),
      );
}
