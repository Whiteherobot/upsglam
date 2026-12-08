import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../controllers/publicaciones_controller.dart';
import '../../l10n/generado/app_localizations.dart';
import '../../models/carrera.dart';
import '../../models/perfil.dart';
import '../../providers/app_providers.dart';
import '../../routes/app_routes.dart';
import '../../utils/constants/comunidad_ups.dart';
import '../../widgets/common/estado_vista.dart';
import '../../widgets/common/hoja_opciones.dart';
import '../../widgets/common/textos_error.dart';
import '../../utils/pantalla.dart';

class CarreraSedeScreen extends ConsumerWidget {
  const CarreraSedeScreen({super.key, this.onboarding = false});

  final bool onboarding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = ref.watch(miIdProvider);
    if (id == null) return const Scaffold(body: Centrado(child: EstadoVista.cargando()));
    return ref.watch(perfilProvider(id)).when(
          loading: () => const Scaffold(body: Centrado(child: EstadoVista.cargando())),
          error: (e, _) => Scaffold(
            appBar: AppBar(),
            body: Centrado(child: EstadoVista.error(
                error: e, alReintentar: () => ref.invalidate(perfilProvider(id)))),
          ),
          data: (perfil) => ref.watch(carrerasProvider).when(
                loading: () => const Scaffold(body: Centrado(child: EstadoVista.cargando())),
                error: (e, _) => Scaffold(
                  appBar: AppBar(),
                  body: Centrado(child: EstadoVista.error(
                      error: e, alReintentar: () => ref.invalidate(carrerasProvider))),
                ),
                data: (carreras) => _FormularioCarreraSede(
                    perfil: perfil, carreras: carreras, onboarding: onboarding),
              ),
        );
  }
}

class _FormularioCarreraSede extends ConsumerStatefulWidget {
  const _FormularioCarreraSede({
    required this.perfil,
    required this.carreras,
    required this.onboarding,
  });

  final Perfil perfil;
  final List<Carrera> carreras;
  final bool onboarding;

  @override
  ConsumerState<_FormularioCarreraSede> createState() => _FormularioCarreraSedeState();
}

class _FormularioCarreraSedeState extends ConsumerState<_FormularioCarreraSede> {
  final _busqueda = TextEditingController();
  late String? _carrera = widget.perfil.carrera;
  late String? _sede = widget.perfil.sede;
  bool _guardando = false;

  @override
  void dispose() {
    _busqueda.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (_guardando || _carrera == null || _sede == null) return;
    final l = AppLocalizations.of(context);
    setState(() => _guardando = true);
    try {
      await ref.read(accionesProvider).editarPerfil(
            nombre: widget.perfil.nombre,
            usuario: widget.perfil.usuario,
            bio: widget.perfil.bio,
            carrera: _carrera,
            sede: _sede,
          );
      if (!mounted) return;
      ref.read(perfilComunidadProvider.notifier).actualizar(widget.perfil.id, false);
      ref.invalidate(perfilProvider(widget.perfil.id));
      if (widget.onboarding) {
        context.go(AppRoutes.feed);
      } else {
        context.pop();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _guardando = false);
      avisar(context, textosError(l, e).$1);
    }
  }

  void _masTarde() {
    ref.read(perfilComunidadProvider.notifier).actualizar(widget.perfil.id, false);
    if (widget.onboarding) {
      context.go(AppRoutes.feed);
    } else {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final carreras = widget.carreras
        .where((c) => c.nombre.toLowerCase().contains(_busqueda.text.trim().toLowerCase()))
        .toList();
    return Scaffold(
      appBar: AppBar(title: Text(l.tuCarreraSede)),
      body: Centrado(child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.eligeCarrera, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              TextField(
                controller: _busqueda,
                decoration: InputDecoration(
                  labelText: l.buscarCarrera,
                  prefixIcon: const Icon(Icons.search),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 4),
              Expanded(
                child: ListView.builder(
                  itemCount: carreras.length,
                  itemBuilder: (_, indice) {
                    final carrera = carreras[indice];
                    return RadioListTile<String>(
                      dense: true,
                      title: Text(carrera.nombre),
                      value: carrera.clave,
                      groupValue: _carrera,
                      onChanged: (valor) => setState(() => _carrera = valor),
                    );
                  },
                ),
              ),
              DropdownButtonFormField<String>(
                value: _sede,
                decoration: InputDecoration(labelText: l.sede),
                hint: Text(l.seleccionaSede),
                items: [
                  for (final sede in sedesUps)
                    DropdownMenuItem(value: sede, child: Text(nombreSede(l, sede))),
                ],
                onChanged: (valor) => setState(() => _sede = valor),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _guardando || _carrera == null || _sede == null ? null : _guardar,
                child: Text(_guardando ? l.guardando : l.guardar),
              ),
              if (widget.onboarding)
                TextButton(
                  onPressed: _guardando ? null : _masTarde,
                  child: Text(l.masTarde),
                ),
            ],
          ),
        ),
      )),
    );
  }
}
