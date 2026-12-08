import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/generado/app_localizations.dart';
import '../../controllers/publicaciones_controller.dart';
import '../../models/perfil.dart';
import '../../providers/app_providers.dart';
import '../../routes/app_routes.dart';
import '../../widgets/common/avatar_usuario.dart';
import '../../widgets/common/estado_vista.dart';
import '../../widgets/common/imagen_red.dart';
import '../../widgets/perfil/boton_seguir.dart';
import '../../utils/pantalla.dart';

class BuscarScreen extends ConsumerStatefulWidget {
  const BuscarScreen({super.key});

  @override
  ConsumerState<BuscarScreen> createState() => _BuscarScreenState();
}

class _BuscarScreenState extends ConsumerState<BuscarScreen> {
  final _campo = TextEditingController();
  Timer? _debounce;
  int _secuencia = 0;
  String _consulta = '';
  AsyncValue<List<Perfil>> _resultados = const AsyncData([]);

  @override
  void dispose() {
    _debounce?.cancel();
    _campo.dispose();
    super.dispose();
  }

  void _cambiarConsulta(String valor) {
    _debounce?.cancel();
    _secuencia++;
    final consulta = valor.trim();
    setState(() {
      _consulta = consulta;
      _resultados = consulta.isEmpty
          ? const AsyncData([])
          : const AsyncLoading();
    });
    if (consulta.isNotEmpty) {
      _debounce = Timer(
        const Duration(milliseconds: 300),
        () => _buscar(consulta),
      );
    }
  }

  Future<void> _buscar(String consulta) async {
    final secuencia = ++_secuencia;
    setState(() => _resultados = const AsyncLoading());
    final resultado = await AsyncValue.guard(
      () => ref.read(repositorioProvider).buscarPerfiles(consulta),
    );
    if (!mounted || secuencia != _secuencia || consulta != _consulta) return;
    setState(() => _resultados = resultado);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final miId = ref.watch(miIdProvider);
    final ancha = esAncha(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.navBuscar)),
      body: Column(
        children: [
          Centrado(
            maxAncho: 600,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: TextField(
                controller: _campo,
                autofocus: true,
                textInputAction: TextInputAction.search,
                onChanged: _cambiarConsulta,
                decoration: InputDecoration(
                  hintText: l.buscarHint,
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _consulta.isEmpty
                      ? null
                      : IconButton(
                          tooltip: l.cancelar,
                          onPressed: () {
                            _campo.clear();
                            _cambiarConsulta('');
                          },
                          icon: const Icon(Icons.close),
                        ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: _consulta.isEmpty
                ? _Explorar(ancha: ancha)
                : Centrado(
                    maxAncho: 600,
                    child: _resultados.when(
                    loading: () => const EstadoVista.cargando(),
                    error: (error, _) => EstadoVista.error(
                      error: error,
                      alReintentar: () => _buscar(_consulta),
                    ),
                    data: (perfiles) => perfiles.isEmpty
                        ? EstadoVista.vacio(titulo: l.buscarSinResultados)
                        : ListView.builder(
                            itemCount: perfiles.length,
                            itemBuilder: (context, index) {
                              final perfil = perfiles[index];
                              final carrera = perfil.carreraNombre;
                              return ListTile(
                                key: ValueKey(perfil.id),
                                leading: AvatarUsuario(perfil, radio: 24),
                                title: Text(
                                  perfil.usuario,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  carrera == null || carrera.isEmpty
                                      ? perfil.nombre
                                      : '${perfil.nombre} · $carrera',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: perfil.id == miId
                                    ? null
                                    : BotonSeguir(perfil: perfil),
                                onTap: () =>
                                    context.push(AppRoutes.perfilDe(perfil.id)),
                              );
                            },
                          ),
                  ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _Explorar extends ConsumerWidget {
  const _Explorar({required this.ancha});

  final bool ancha;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return ref.watch(explorarProvider).when(
          loading: () => const EstadoVista.cargando(),
          error: (error, _) => EstadoVista.error(
            error: error,
            alReintentar: () => ref.invalidate(explorarProvider),
          ),
          data: (publicaciones) => publicaciones.isEmpty
              ? EstadoVista.vacio(titulo: l.buscarInicial)
              : Centrado(
                  maxAncho: 935,
                  child: RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(explorarProvider);
                      await ref.read(explorarProvider.future);
                    },
                    child: GridView.builder(
                      key: const Key('grilla-explorar'),
                      padding: EdgeInsets.zero,
                      physics: const AlwaysScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: ancha ? 4 : 3,
                        crossAxisSpacing: 2,
                        mainAxisSpacing: 2,
                      ),
                      itemCount: publicaciones.length,
                      itemBuilder: (context, index) {
                        final publicacion = publicaciones[index];
                        return GestureDetector(
                          onTap: () => context.push(
                            AppRoutes.publicacionDe(publicacion.id),
                          ),
                          child: ImagenRed(publicacion.urlImagen, fit: BoxFit.cover),
                        );
                      },
                    ),
                  ),
                ),
        );
  }
}
