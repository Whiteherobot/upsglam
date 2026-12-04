import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../config/app_config.dart';
import '../../controllers/publicaciones_controller.dart';
import '../../l10n/generado/app_localizations.dart';
import '../../models/estado_servidor.dart';
import '../../providers/app_providers.dart';
import '../../routes/app_routes.dart';
import '../../utils/constants/app_colores.dart';
import '../../widgets/common/hoja_opciones.dart';
import '../../widgets/common/textos_error.dart';

/// Pantalla 10: cuenta, preferencias, privacidad, servidor y sesión.
class ConfiguracionScreen extends ConsumerStatefulWidget {
  const ConfiguracionScreen({super.key});

  @override
  ConsumerState<ConfiguracionScreen> createState() => _ConfiguracionScreenState();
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
    final r = await AsyncValue.guard(() => ref.read(repositorioProvider).salud());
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
    final correo = ref.read(authProvider).actual?.correo;
    if (correo == null) return;
    await ref.read(authProvider).recuperarContrasena(correo);
    if (mounted) avisar(context, l.enlaceContrasenaEnviado);
  }

  Future<void> _eliminarCuenta() async {
    final l = AppLocalizations.of(context);
    final ok = await confirmar(context,
        titulo: l.eliminarCuentaTitulo,
        texto: l.eliminarCuentaTexto,
        aceptar: l.eliminarDefinitivamente);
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
      error: (e, _) => Text(e is String ? e : textosError(l, e).$1,
          style: const TextStyle(color: AppColores.error, fontWeight: FontWeight.w600)),
      data: (s) => Text(
        s.gpuDisponible ? l.conectado(s.latencia.inMilliseconds) : l.gpuNoDisponibleServidor,
        style: TextStyle(
            color: s.gpuDisponible ? AppColores.exito : AppColores.aviso,
            fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _titulo(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 6),
        child: Text(t,
            style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.7,
                color: AppColores.textoSecundario)),
      );

  // Material (no Container) para que los ListTile pinten su efecto al tocar.
  Widget _grupo(List<Widget> hijos) => Material(
        color: Colors.white,
        child: Column(children: [
          for (var i = 0; i < hijos.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 16),
            hijos[i],
          ],
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final modoDev = ref.watch(modoDesarrolladorProvider);
    final guardarCopia = ref.watch(guardarCopiaProvider);
    const flecha = Icon(Icons.chevron_right, color: AppColores.textoSecundario);
    return Scaffold(
      backgroundColor: AppColores.fondoSuave,
      appBar: AppBar(title: Text(l.configuracion)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          _titulo(l.cuenta),
          _grupo([
            ListTile(
                title: Text(l.editarPerfil),
                trailing: flecha,
                onTap: () => context.push(AppRoutes.editarPerfil)),
            ListTile(title: Text(l.cambiarContrasena), trailing: flecha, onTap: _cambiarContrasena),
          ]),
          _titulo(l.preferencias),
          _grupo([
            SwitchListTile(
              title: Text(l.guardarCopiaPublicar),
              value: guardarCopia,
              activeThumbColor: AppColores.azul,
              onChanged: (v) => ref.read(guardarCopiaProvider.notifier).poner(v),
            ),
          ]),
          _titulo(l.privacidad),
          _grupo([
            ListTile(
                title: Text(l.usuariosBloqueados),
                trailing: flecha,
                onTap: () => context.push(AppRoutes.bloqueados)),
            ListTile(
              title: Text(l.eliminarCuenta,
                  style: const TextStyle(color: AppColores.error, fontWeight: FontWeight.w600)),
              onTap: _eliminarCuenta,
            ),
          ]),
          _titulo(l.servidor),
          Container(
            color: Colors.white,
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
                    style: FilledButton.styleFrom(minimumSize: const Size(140, 44)),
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
                onChanged: (_) => ref.read(modoDesarrolladorProvider.notifier).alternar(),
              ),
            ]),
          ],
          _titulo(l.informacion),
          _grupo([
            ListTile(
              title: Text(l.version),
              trailing: Text('${AppConfig.version}${modoDev ? ' · dev' : ''}'),
              onTap: _tocarVersion,
            ),
            ListTile(
              title: Text(l.cerrarSesion,
                  style: const TextStyle(color: AppColores.azul, fontWeight: FontWeight.w600)),
              onTap: () => ref.read(authProvider).cerrarSesion(),
            ),
          ]),
        ],
      ),
    );
  }
}
