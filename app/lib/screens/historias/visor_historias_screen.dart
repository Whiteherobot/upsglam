import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../controllers/historias_controller.dart';
import '../../l10n/generado/app_localizations.dart';
import '../../models/historia.dart';
import '../../models/perfil.dart';
import '../../providers/app_providers.dart';
import '../../routes/app_routes.dart';
import '../../utils/constants/app_filtros.dart';
import '../../widgets/common/avatar_usuario.dart';
import '../../widgets/common/imagen_red.dart';
import '../../widgets/common/sello_gpu.dart';
import '../../widgets/common/textos_error.dart';

class VisorHistoriasScreen extends ConsumerStatefulWidget {
  const VisorHistoriasScreen(
      {super.key, required this.grupos, required this.autorIndex, this.destacada});

  final List<GrupoHistorias> grupos;
  final int autorIndex;

  /// Título de la destacada si se abrió desde el perfil (se muestra en vez de "hace X").
  final String? destacada;

  @override
  ConsumerState<VisorHistoriasScreen> createState() => _VisorHistoriasScreenState();
}

class _VisorHistoriasScreenState extends ConsumerState<VisorHistoriasScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progreso;
  late final ValueNotifier<Future<List<Perfil>>> _futurasVistas;
  late final StreamSubscription<void> _suscripcionVistas;
  Timer? _timerVistas;
  late int _autorIndex;
  int _historiaIndex = 0;
  bool _pausada = false;
  bool _hojaVistasAbierta = false;
  String? _historiaVistasId;

  GrupoHistorias get _grupo => widget.grupos[_autorIndex];
  Historia get _historia => _grupo.historias[_historiaIndex];

  @override
  void initState() {
    super.initState();
    _autorIndex = widget.autorIndex < 0 ? 0 : widget.autorIndex;
    _futurasVistas = ValueNotifier(Future.value(const <Perfil>[]));
    _suscripcionVistas = ref.read(tiempoRealProvider).historiasVistas().listen((_) {
      _timerVistas?.cancel();
      _timerVistas = Timer(const Duration(milliseconds: 250), _actualizarVistas);
    });
    _progreso = AnimationController(vsync: this, duration: const Duration(seconds: 5))
      ..addStatusListener((estado) {
        if (estado == AnimationStatus.completed) _siguiente();
      });
    WidgetsBinding.instance.addPostFrameCallback((_) => _iniciar());
  }

  @override
  void dispose() {
    _timerVistas?.cancel();
    unawaited(_suscripcionVistas.cancel());
    _futurasVistas.dispose();
    _progreso.dispose();
    super.dispose();
  }

  void _actualizarVistas() {
    _timerVistas = null;
    final historiaId = _historiaVistasId;
    if (!mounted ||
        !_hojaVistasAbierta ||
        historiaId == null ||
        _grupo.autor.id != ref.read(miIdProvider)) {
      return;
    }
    _futurasVistas.value = ref.read(repositorioProvider).vistasDe(historiaId);
  }

  void _iniciar() {
    if (!mounted || widget.grupos.isEmpty || _autorIndex >= widget.grupos.length) return;
    if (widget.grupos[_autorIndex].historias.isEmpty) {
      _siguienteAutor();
      return;
    }
    _progreso.forward(from: 0);
    _marcarVista();
  }

  Future<void> _marcarVista() async {
    final yo = ref.read(miIdProvider);
    if (_grupo.autor.id == yo || _historia.vista) return;
    try {
      await ref.read(repositorioProvider).marcarVista(_historia.id);
      ref.invalidate(historiasProvider);
    } catch (e) {
      if (mounted) {
        final l = AppLocalizations.of(context);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(textosError(l, e).$1)));
      }
    }
  }

  void _siguiente() {
    if (_historiaIndex + 1 < _grupo.historias.length) {
      setState(() => _historiaIndex++);
      _mostrarActual();
    } else {
      _siguienteAutor();
    }
  }

  void _siguienteAutor() {
    var siguiente = _autorIndex + 1;
    while (siguiente < widget.grupos.length && widget.grupos[siguiente].historias.isEmpty) {
      siguiente++;
    }
    if (siguiente >= widget.grupos.length) {
      if (mounted) context.pop();
      return;
    }
    setState(() {
      _autorIndex = siguiente;
      _historiaIndex = 0;
    });
    _mostrarActual();
  }

  void _anterior() {
    if (_historiaIndex > 0) {
      setState(() => _historiaIndex--);
    } else {
      var anterior = _autorIndex - 1;
      while (anterior >= 0 && widget.grupos[anterior].historias.isEmpty) {
        anterior--;
      }
      if (anterior < 0) return;
      setState(() {
        _autorIndex = anterior;
        _historiaIndex = widget.grupos[anterior].historias.length - 1;
      });
    }
    _mostrarActual();
  }

  void _mostrarActual() {
    _progreso.forward(from: 0);
    _marcarVista();
  }

  void _pausar() {
    _pausada = true;
    _progreso.stop();
  }

  void _reanudar() {
    if (!_pausada) return;
    _pausada = false;
    _progreso.forward();
  }

  /// Mientras haya un diálogo u hoja encima, la historia no avanza.
  Future<void> _conPausa(Future<void> Function() accion) async {
    _pausar();
    await accion();
    if (mounted) _reanudar();
  }

  Future<void> _mostrarVistas() async {
    final l = AppLocalizations.of(context);
    _historiaVistasId = _historia.id;
    _hojaVistasAbierta = true;
    _futurasVistas.value = ref.read(repositorioProvider).vistasDe(_historia.id);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ValueListenableBuilder<Future<List<Perfil>>>(
          valueListenable: _futurasVistas,
          builder: (context, futuras, _) => FutureBuilder<List<Perfil>>(
            future: futuras,
            builder: (context, estado) {
              if (estado.hasError) {
                return Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(textosError(l, estado.error!).$1),
                );
              }
              if (!estado.hasData) {
                return const SizedBox(
                  height: 140,
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final perfiles = estado.requireData;
              if (perfiles.isEmpty) {
                return SizedBox(
                  height: 140,
                  child: Center(child: Text(l.historiaSinVistas)),
                );
              }
              return ListView(
                shrinkWrap: true,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                    child: Text(l.historiaVistoPor(perfiles.length),
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
                  ),
                  for (final perfil in perfiles)
                    ListTile(
                      leading: AvatarUsuario(perfil),
                      title: Text(perfil.nombre),
                      subtitle: Text('@${perfil.usuario}'),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
    _hojaVistasAbierta = false;
    _historiaVistasId = null;
  }

  Future<void> _borrar() async {
    final l = AppLocalizations.of(context);
    final id = _historia.id;
    _pausar();
    final borrar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.historiaEliminarTitulo),
        content: Text(l.historiaEliminarTexto),
        actions: [
          TextButton(onPressed: () => context.pop(false), child: Text(l.cancelar)),
          FilledButton(onPressed: () => context.pop(true), child: Text(l.historiaEliminar)),
        ],
      ),
    );
    if (!mounted) return;
    if (borrar != true) {
      _reanudar();
      return;
    }
    try {
      await ref.read(repositorioProvider).borrarHistoria(id);
      ref.invalidate(historiasProvider);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.historiaEliminada)));
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(textosError(l, e).$1)),
        );
        _reanudar();
      }
    }
  }

  String _hace(DateTime fecha, AppLocalizations l) {
    final diferencia = DateTime.now().difference(fecha);
    if (diferencia.inMinutes < 1) return l.haceAhora;
    if (diferencia.inHours < 1) return l.haceMin(diferencia.inMinutes);
    if (diferencia.inDays < 1) return l.haceH(diferencia.inHours);
    return l.haceD(diferencia.inDays);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (widget.grupos.isEmpty ||
        _autorIndex >= widget.grupos.length ||
        _grupo.historias.isEmpty) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: IconButton(
            tooltip: l.historiaCerrar,
            onPressed: () => context.pop(),
            icon: const Icon(Icons.close, color: Colors.white),
          ),
        ),
      );
    }

    final historia = _historia;
    final esMia = ref.watch(miIdProvider) == _grupo.autor.id;
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (evento) {
          if (evento.localPosition.dx > MediaQuery.sizeOf(context).width / 2) {
            _siguiente();
          } else {
            _anterior();
          }
        },
        onLongPressStart: (_) => _pausar(),
        onLongPressEnd: (_) => _reanudar(),
        onVerticalDragEnd: (evento) {
          if ((evento.primaryVelocity ?? 0) > 250) context.pop();
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            KeyedSubtree(
              key: ValueKey('visor-${historia.id}'),
              child: ImagenRed(historia.urlImagen),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.center,
                  colors: [Color(0xB8000000), Colors.transparent],
                ),
              ),
            ),
            const Align(
              alignment: Alignment.bottomCenter,
              child: SizedBox(
                height: 210,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [Color(0xCC000000), Colors.transparent],
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: Column(
                  children: [
                    AnimatedBuilder(
                      animation: _progreso,
                      builder: (_, _) => Row(
                        children: List.generate(_grupo.historias.length, (index) {
                          final progreso = index < _historiaIndex
                              ? 1.0
                              : index > _historiaIndex
                                  ? 0.0
                                  : _progreso.value;
                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 2),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: progreso,
                                  minHeight: 3,
                                  backgroundColor: Colors.white.withValues(alpha: 0.4),
                                  valueColor: const AlwaysStoppedAnimation(Colors.white),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        // Tocar el autor abre su perfil (antes el toque caía en "anterior").
                        GestureDetector(
                          key: const Key('visor-autor'),
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _conPausa(
                              () => context.push(AppRoutes.perfilDe(_grupo.autor.id))),
                          child: Row(
                            children: [
                              AvatarUsuario(_grupo.autor, radio: 17),
                              const SizedBox(width: 8),
                              Text(
                                _grupo.autor.usuario,
                                style: const TextStyle(
                                    color: Colors.white, fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(widget.destacada ?? _hace(historia.creada, l),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white70)),
                        ),
                        const Spacer(),
                        if (esMia)
                          PopupMenuButton<String>(
                            onOpened: _pausar,
                            onCanceled: _reanudar,
                            onSelected: (_) => _borrar(),
                            itemBuilder: (_) => [
                              PopupMenuItem(
                                value: 'borrar',
                                child: Text(l.historiaEliminar),
                              ),
                            ],
                            icon: const Icon(Icons.more_vert, color: Colors.white),
                          ),
                        IconButton(
                          tooltip: l.historiaCerrar,
                          onPressed: () => context.pop(),
                          icon: const Icon(Icons.close, color: Colors.white),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${l.filtro}: ${AppFiltros.nombre(historia.filtro)}',
                            style: const TextStyle(
                                color: Colors.white, fontWeight: FontWeight.w600),
                          ),
                        ),
                        SelloGpu.historia(
                          kernelMs: historia.kernelMs,
                          filtro: historia.filtro,
                          procesamientoId: historia.procesamientoId,
                          esMia: esMia,
                          envolver: _conPausa,
                        ),
                      ],
                    ),
                    if (esMia)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () => _conPausa(_mostrarVistas),
                          icon: const Icon(Icons.visibility_outlined, color: Colors.white),
                          label: Text(
                            l.historiaVistoPor(historia.vistas),
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
