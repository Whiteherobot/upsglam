import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_config.dart';
import '../../l10n/generado/app_localizations.dart';
import '../../models/estado_servidor.dart';
import '../../providers/app_providers.dart';
import '../../utils/constants/app_colores.dart';
import '../../widgets/common/textos_error.dart';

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

  void _tocarVersion() {
    if (++_toquesVersion < 5) return;
    _toquesVersion = 0;
    ref.read(modoDesarrolladorProvider.notifier).alternar();
    final l = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.modoDesarrolladorActivo)));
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

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final modoDev = ref.watch(modoDesarrolladorProvider);
    Widget titulo(String t) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 6),
          child: Text(t,
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.7,
                  color: AppColores.textoSecundario)),
        );
    return Scaffold(
      backgroundColor: AppColores.fondoSuave,
      appBar: AppBar(title: Text(l.configuracion)),
      body: ListView(
        children: [
          titulo(l.servidor),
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
          titulo(l.sesion),
          // Material (no Container) para que los ListTile pinten su efecto al tocar.
          Material(
            color: Colors.white,
            child: Column(
              children: [
                ListTile(
                  title: Text(l.version),
                  trailing: Text('${AppConfig.version}${modoDev ? ' · dev' : ''}'),
                  onTap: _tocarVersion,
                ),
                const Divider(height: 1),
                ListTile(
                  title: Text(l.cerrarSesion,
                      style: const TextStyle(color: AppColores.azul, fontWeight: FontWeight.w600)),
                  onTap: () => ref.read(authProvider).cerrarSesion(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
