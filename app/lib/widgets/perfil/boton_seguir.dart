import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../controllers/publicaciones_controller.dart';
import '../../l10n/generado/app_localizations.dart';
import '../../models/perfil.dart';
import '../../providers/app_providers.dart';
import '../../utils/constants/app_colores.dart';
import '../common/textos_error.dart';

class BotonSeguir extends ConsumerStatefulWidget {
  const BotonSeguir({
    required this.perfil,
    this.anchoCompleto = false,
    super.key,
  });

  final Perfil perfil;
  final bool anchoCompleto;

  @override
  ConsumerState<BotonSeguir> createState() => _BotonSeguirState();
}

class _BotonSeguirState extends ConsumerState<BotonSeguir> {
  bool? _siguiendo;
  bool _guardando = false;

  @override
  void didUpdateWidget(covariant BotonSeguir oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.perfil.id != widget.perfil.id ||
        oldWidget.perfil.loSigo != widget.perfil.loSigo) {
      _siguiendo = widget.perfil.loSigo;
    }
  }

  Future<void> _alternar() async {
    if (_guardando) return;
    final siguiendo = _siguiendo ?? widget.perfil.loSigo;
    setState(() {
      _siguiendo = !siguiendo;
      _guardando = true;
    });
    try {
      final repo = ref.read(repositorioProvider);
      if (siguiendo) {
        await repo.dejarDeSeguir(widget.perfil.id);
      } else {
        await repo.seguir(widget.perfil.id);
      }
      ref.invalidate(perfilProvider(widget.perfil.id));
      final miId = ref.read(miIdProvider);
      if (miId != null) ref.invalidate(perfilProvider(miId));
    } catch (e) {
      if (mounted) {
        setState(() => _siguiendo = siguiendo);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(textosError(AppLocalizations.of(context), e).$1),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.perfil.id == ref.watch(miIdProvider)) {
      return const SizedBox.shrink();
    }
    final l = AppLocalizations.of(context);
    final siguiendo = _siguiendo ?? widget.perfil.loSigo;
    final boton = siguiendo
        ? OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.primary,
              minimumSize: const Size(96, 36),
            ),
            onPressed: _guardando ? null : _alternar,
            child: Text(l.siguiendo),
          )
        : FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColores.azul,
              foregroundColor: Colors.white,
              minimumSize: const Size(96, 36),
            ),
            onPressed: _guardando ? null : _alternar,
            child: Text(l.seguir),
          );
    return widget.anchoCompleto
        ? SizedBox(width: double.infinity, child: boton)
        : boton;
  }
}
