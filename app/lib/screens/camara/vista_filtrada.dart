import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../utils/constants/app_filtros.dart';

/// Filtros en vivo del visor, como Instagram: corren en la GPU del teléfono con shaders
/// (`app/shaders/`), portados de `servicio_gpu/app/kernels/filtros.cu`.
///
/// Solo son la vista previa. La foto que se procesa, se guarda, se mide y se publica
/// siempre la hace PyCUDA en el servidor; esto nunca se envía ni se publica.
class FiltrosEnVivo {
  const FiltrosEnVivo._();

  /// Filtro → (archivo del shader, parámetro del nivel "medio" de `filtros.py`).
  static const shaders = <String, (String, double)>{
    'media': ('shaders/media.frag', 7),
    'nitidez': ('shaders/nitidez.frag', 1.0),
    'laplaciano': ('shaders/laplaciano.frag', 2.0),
    'ups': ('shaders/ups.frag', 1.0),
    'acuarela': ('shaders/acuarela.frag', 3),
    'pelicula': ('shaders/pelicula.frag', 0.8),
    'glitch': ('shaders/glitch.frag', 1.0),
    'neon': ('shaders/neon.frag', 2.5),
  };

  /// Filtros cuyo shader cambia con el tiempo (confeti que cae, cinta que tiembla, grano).
  static const animados = {'ups', 'glitch', 'pelicula'};
}

/// Programas compilados por filtro. Vacío si el motor no admite shaders (sin Impeller,
/// pruebas de widgets): entonces la vista usa el tinte de [AppFiltros.aproximacion].
final programasEnVivoProvider =
    FutureProvider<Map<String, ui.FragmentProgram>>((ref) async {
  if (!ui.ImageFilter.isShaderFilterSupported) return const {};
  final programas = <String, ui.FragmentProgram>{};
  for (final MapEntry(key: clave, value: (archivo, _))
      in FiltrosEnVivo.shaders.entries) {
    try {
      programas[clave] = await ui.FragmentProgram.fromAsset(archivo);
    } catch (e) {
      debugPrint('Filtro en vivo "$clave" no disponible: $e');
    }
  }
  return programas;
});

/// Aplica el filtro elegido a [child] (la cámara) en cada cuadro.
class VistaFiltrada extends ConsumerStatefulWidget {
  const VistaFiltrada({super.key, required this.filtro, required this.child});

  final String filtro;
  final Widget child;

  @override
  ConsumerState<VistaFiltrada> createState() => _VistaFiltradaState();
}

class _VistaFiltradaState extends ConsumerState<VistaFiltrada>
    with SingleTickerProviderStateMixin {
  late final Ticker _reloj;
  Duration _tiempo = Duration.zero;
  final _shaders = <String, ui.FragmentShader>{};

  @override
  void initState() {
    super.initState();
    _reloj = createTicker((t) => setState(() => _tiempo = t));
    _actualizarReloj();
  }

  @override
  void didUpdateWidget(VistaFiltrada anterior) {
    super.didUpdateWidget(anterior);
    if (anterior.filtro != widget.filtro) _actualizarReloj();
  }

  /// El reloj solo corre con filtros animados, para no redibujar de más.
  void _actualizarReloj() {
    final animado = FiltrosEnVivo.animados.contains(widget.filtro);
    if (animado && !_reloj.isActive) _reloj.start();
    if (!animado && _reloj.isActive) _reloj.stop();
  }

  @override
  void dispose() {
    _reloj.dispose();
    for (final s in _shaders.values) {
      s.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final programas =
        ref.watch(programasEnVivoProvider).valueOrNull ?? const {};
    final programa = programas[widget.filtro];
    if (programa == null) {
      final aprox = AppFiltros.aproximacion(widget.filtro);
      return aprox == null
          ? widget.child
          : ColorFiltered(colorFilter: aprox, child: widget.child);
    }
    final shader = _shaders.putIfAbsent(widget.filtro, programa.fragmentShader);
    // Uniformes: 0-1 = tamaño (lo pone el motor), 2 = parámetro, 3 = tiempo.
    shader
      ..setFloat(2, FiltrosEnVivo.shaders[widget.filtro]!.$2)
      ..setFloat(3, _tiempo.inMicroseconds / 1e6);
    return ImageFiltered(
      imageFilter: ui.ImageFilter.shader(shader),
      child: widget.child,
    );
  }
}
