import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../config/app_config.dart';
import '../../controllers/publicaciones_controller.dart';
import '../../l10n/generado/app_localizations.dart';
import '../../models/estado_servidor.dart';
import '../../providers/app_providers.dart';
import '../../routes/app_routes.dart';
import '../../utils/constants/app_colores.dart';
import '../../utils/constants/app_filtros.dart';
import '../../utils/pantalla.dart';
import '../../widgets/common/hoja_opciones.dart';
import '../../widgets/common/textos_error.dart';

/// Pantalla 10: cuenta, preferencias, privacidad, servidor y sesión.
class ConfiguracionScreen extends ConsumerStatefulWidget {
  const ConfiguracionScreen({super.key});

  @override
  ConsumerState<ConfiguracionScreen> createState() =>
      _ConfiguracionScreenState();
}

class _ConfiguracionScreenState extends ConsumerState<ConfiguracionScreen> {
  late final _url = TextEditingController(text: ref.read(urlApiProvider));
  AsyncValue<EstadoServidor>? _prueba;
  int _toquesVersion = 0;

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _guardarYProbar() async {
    final l = AppLocalizations.of(context);
    final ok = await ref.read(urlApiProvider.notifier).guardar(_url.text);
    if (!mounted) return;
    if (!ok) {
      setState(() => _prueba = AsyncError(l.urlNoValida, StackTrace.current));
      return;
    }
    _url.text = ref.read(urlApiProvider);
    setState(() => _prueba = const AsyncLoading());
    final r = await AsyncValue.guard(
      () => ref.read(repositorioProvider).salud(),
    );
    if (mounted) setState(() => _prueba = r);
  }

  /// Tocar 5 veces "Versión" activa el modo desarrollador (métricas GPU visibles).
  void _tocarVersion() {
    if (ref.read(modoDesarrolladorProvider) || ++_toquesVersion < 5) return;
    _toquesVersion = 0;
    ref.read(modoDesarrolladorProvider.notifier).alternar();
    avisar(context, AppLocalizations.of(context).modoDesarrolladorActivo);
  }

  Future<void> _cambiarContrasena() async {
    final l = AppLocalizations.of(context);
    final cambiada = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (_) => const _HojaContrasena(),
    );
    if (cambiada == true && mounted) avisar(context, l.contrasenaActualizada);
  }

  Future<void> _eliminarCuenta() async {
    final l = AppLocalizations.of(context);
    final ok = await confirmar(
      context,
      titulo: l.eliminarCuentaTitulo,
      texto: l.eliminarCuentaTexto,
      aceptar: l.eliminarDefinitivamente,
    );
    if (!ok || !mounted) return;
    try {
      await ref.read(accionesProvider).eliminarCuenta();
    } catch (e) {
      if (mounted) avisar(context, textosError(l, e).$1);
    }
  }

  Widget _estadoPrueba(AppLocalizations l) {
    final p = _prueba;
    if (p == null) return const SizedBox.shrink();
    return p.when(
      loading: () => const LinearProgressIndicator(),
      error: (e, _) => Text(
        e is String ? e : textosError(l, e).$1,
        style: const TextStyle(
          color: AppColores.error,
          fontWeight: FontWeight.w600,
        ),
      ),
      data: (s) => Text(
        s.gpuDisponible
            ? l.conectado(s.latencia.inMilliseconds)
            : l.gpuNoDisponibleServidor,
        style: TextStyle(
          color: s.gpuDisponible ? AppColores.exito : AppColores.aviso,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _titulo(String t) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 6),
    child: Text(
      t,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.7,
        color: context.textoSecundario,
      ),
    ),
  );

  // Material (no Container) para que los ListTile pinten su efecto al tocar.
  Widget _grupo(List<Widget> hijos) => Material(
    color: Theme.of(context).colorScheme.surface,
    child: Column(
      children: [
        for (var i = 0; i < hijos.length; i++) ...[
          if (i > 0) const Divider(height: 1, indent: 16),
          hijos[i],
        ],
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final modoDev = ref.watch(modoDesarrolladorProvider);
    final guardarCopia = ref.watch(guardarCopiaProvider);
    final filtroPredeterminado = ref.watch(filtroPredeterminadoProvider);
    final tema = ref.watch(temaProvider);
    final flecha = Icon(Icons.chevron_right, color: context.textoSecundario);
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: Text(l.configuracion)),
      body: Centrado(
        child: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          _titulo(l.tuGpu),
          _tarjetaEstadisticas(l),
          _titulo(l.cuenta),
          _grupo([
            ListTile(
              title: Text(l.editarPerfil),
              trailing: flecha,
              onTap: () => context.push(AppRoutes.editarPerfil),
            ),
            ListTile(
              title: Text(l.cambiarContrasena),
              trailing: flecha,
              onTap: _cambiarContrasena,
            ),
          ]),
          _titulo(l.preferencias),
          _grupo([
            SwitchListTile(
              title: Text(l.guardarCopiaPublicar),
              value: guardarCopia,
              activeThumbColor: AppColores.azul,
              onChanged: (v) =>
                  ref.read(guardarCopiaProvider.notifier).poner(v),
            ),
            ListTile(
              title: Text(l.filtroPredeterminado),
              subtitle: DropdownButtonFormField<String>(
                key: const Key('selector-filtro-predeterminado'),
                initialValue: filtroPredeterminado,
                isExpanded: true,
                items: [
                  for (final filtro in AppFiltros.nombres.entries)
                    DropdownMenuItem(
                      value: filtro.key,
                      child: Text(filtro.value),
                    ),
                ],
                onChanged: (v) {
                  if (v != null) {
                    ref.read(filtroPredeterminadoProvider.notifier).elegir(v);
                  }
                },
              ),
            ),
            ListTile(
              title: Text(l.tema),
              subtitle: DropdownButtonFormField<ThemeMode>(
                key: const Key('selector-tema'),
                initialValue: tema,
                isExpanded: true,
                items: [
                  DropdownMenuItem(
                    value: ThemeMode.light,
                    child: Text(l.temaClaro),
                  ),
                  DropdownMenuItem(
                    value: ThemeMode.dark,
                    child: Text(l.temaOscuro),
                  ),
                  DropdownMenuItem(
                    value: ThemeMode.system,
                    child: Text(l.temaSistema),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) ref.read(temaProvider.notifier).elegir(v);
                },
              ),
            ),
          ]),
          _titulo(l.privacidad),
          _grupo([
            ListTile(
              title: Text(l.usuariosBloqueados),
              trailing: flecha,
              onTap: () => context.push(AppRoutes.bloqueados),
            ),
            ListTile(
              title: Text(
                l.eliminarCuenta,
                style: const TextStyle(
                  color: AppColores.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: _eliminarCuenta,
            ),
          ]),
          _titulo(l.servidor),
          Container(
            color: Theme.of(context).colorScheme.surface,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                TextField(
                  controller: _url,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  decoration: InputDecoration(labelText: l.urlApi),
                  style: const TextStyle(fontFamily: 'monospace'),
                ),
                _estadoPrueba(l),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(140, 44),
                    ),
                    onPressed: _prueba is AsyncLoading ? null : _guardarYProbar,
                    child: Text('${l.guardar} y ${l.probar.toLowerCase()}'),
                  ),
                ),
              ],
            ),
          ),
          if (modoDev) ...[
            _titulo(l.opcionesDesarrollador),
            _grupo([
              SwitchListTile(
                title: Text(l.mostrarMetricas),
                value: true,
                activeThumbColor: AppColores.azul,
                onChanged: (_) =>
                    ref.read(modoDesarrolladorProvider.notifier).alternar(),
              ),
            ]),
          ],
          _titulo(l.informacion),
          _grupo([
            ListTile(
              title: Text(l.comoFunciona),
              trailing: flecha,
              onTap: () => context.push(AppRoutes.comoFunciona),
            ),
            ListTile(
              title: Text(l.version),
              trailing: Text('${AppConfig.version}${modoDev ? ' · dev' : ''}'),
              onTap: _tocarVersion,
            ),
            ListTile(
              title: Text(
                l.cerrarSesion,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () => ref.read(authProvider).cerrarSesion(),
            ),
          ]),
        ],
      ),
      ),
    );
  }

  Widget _tarjetaEstadisticas(AppLocalizations l) {
    final stats = ref.watch(estadisticasProvider);
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: stats.when(
          loading: () => const Center(
            child: Padding(
              padding: EdgeInsets.all(8),
              child: CircularProgressIndicator(),
            ),
          ),
          error: (_, _) => Row(
            children: [
              const Icon(Icons.cloud_off_outlined, color: AppColores.aviso),
              const SizedBox(width: 12),
              Expanded(child: Text(l.estadisticasError)),
              TextButton(
                onPressed: () => ref.invalidate(estadisticasProvider),
                child: Text(l.reintentar),
              ),
            ],
          ),
          data: (s) {
            final gpu = NumberFormat('0.#', 'es').format(s.gpuTotalMsTotal);
            final filtro = s.filtroFavorito == null
                ? l.sinFiltroFavorito
                : AppFiltros.nombre(s.filtroFavorito!);
            return Text(
              l.estadisticasResumen(
                s.procesadas,
                gpu,
                filtro,
                s.likesRecibidos,
              ),
              key: const Key('resumen-estadisticas-gpu'),
              style: const TextStyle(fontWeight: FontWeight.w500, height: 1.5),
            );
          },
        ),
      ),
    );
  }
}


/// Cambiar la contraseña sin salir de la app (Supabase Auth `updateUser`).
class _HojaContrasena extends ConsumerStatefulWidget {
  const _HojaContrasena();

  @override
  ConsumerState<_HojaContrasena> createState() => _HojaContrasenaState();
}

class _HojaContrasenaState extends ConsumerState<_HojaContrasena> {
  final _form = GlobalKey<FormState>();
  final _nueva = TextEditingController();
  final _repetida = TextEditingController();
  bool _guardando = false;
  String? _error;

  @override
  void dispose() {
    _nueva.dispose();
    _repetida.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _guardando = true;
      _error = null;
    });
    try {
      await ref.read(authProvider).cambiarContrasena(_nueva.text);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 12),
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                Text(l.cambiarContrasena,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                TextFormField(
                  controller: _nueva,
                  obscureText: true,
                  autofocus: true,
                  decoration: InputDecoration(labelText: l.nuevaContrasena),
                  validator: (v) => (v ?? '').length < 8 ? l.contrasenaCorta : null,
                ),
                TextFormField(
                  controller: _repetida,
                  obscureText: true,
                  decoration: InputDecoration(labelText: l.repetirContrasena),
                  validator: (v) => v != _nueva.text ? l.contrasenasDistintas : null,
                  onFieldSubmitted: (_) => _guardar(),
                ),
                if (_error != null)
                  Text(_error!, style: const TextStyle(color: AppColores.error)),
                const SizedBox(height: 4),
                FilledButton(
                  onPressed: _guardando ? null : _guardar,
                  child: _guardando
                      ? const SizedBox(
                          height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(l.guardar),
                ),
                TextButton(
                  onPressed: _guardando ? null : () => Navigator.pop(context, false),
                  child: Text(l.cancelar,
                      style: TextStyle(color: context.textoSecundario)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
