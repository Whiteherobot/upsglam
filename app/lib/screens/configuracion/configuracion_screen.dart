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
  String _busqueda = '';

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

  /// Hoja inferior para elegir una opción (tema, filtro predeterminado), como Instagram.
  Future<void> _elegir<T>(String titulo, Map<T, String> opciones, T actual, void Function(T) alElegir) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        backgroundColor: Theme.of(context).colorScheme.surface,
        builder: (hoja) => ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(hoja).height * 0.8),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.only(bottom: 16),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text(titulo, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              ),
              for (final o in opciones.entries)
                ListTile(
                  title: Text(o.value),
                  trailing: o.key == actual
                      ? const Icon(Icons.check_circle, color: AppColores.oro)
                      : Icon(Icons.circle_outlined, color: hoja.textoSecundario),
                  onTap: () {
                    alElegir(o.key);
                    Navigator.pop(hoja);
                  },
                ),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final modoDev = ref.watch(modoDesarrolladorProvider);
    final guardarCopia = ref.watch(guardarCopiaProvider);
    final notificaciones = ref.watch(notificacionesActivasProvider);
    final filtroPredeterminado = ref.watch(filtroPredeterminadoProvider);
    final tema = ref.watch(temaProvider);
    final temas = {
      ThemeMode.light: l.temaClaro,
      ThemeMode.dark: l.temaOscuro,
      ThemeMode.system: l.temaSistema,
    };
    final secundario = context.textoSecundario;
    final flecha = Icon(Icons.chevron_right, color: secundario);
    Widget valor(String t) => Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: [
            Text(t, style: TextStyle(color: secundario)),
            flecha,
          ],
        );
    Widget fila(IconData icono, String titulo,
            {String? subtitulo, Widget? subtituloWidget, Widget? final_, VoidCallback? onTap, Key? key, Color? color}) =>
        ListTile(
          key: key,
          leading: Icon(icono, color: color),
          title: Text(titulo,
              style: color == null ? null : TextStyle(color: color, fontWeight: FontWeight.w600)),
          subtitle: subtituloWidget ??
              (subtitulo == null ? null : Text(subtitulo, style: TextStyle(color: secundario))),
          trailing: final_ ?? (onTap == null ? null : flecha),
          onTap: onTap,
        );
    Widget interruptor(IconData icono, String titulo, String? subtitulo, bool v, ValueChanged<bool> cambiar) =>
        SwitchListTile(
          secondary: Icon(icono),
          title: Text(titulo),
          subtitle: subtitulo == null ? null : Text(subtitulo, style: TextStyle(color: secundario)),
          value: v,
          activeThumbColor: Colors.white,
          activeTrackColor: AppColores.azul,
          onChanged: cambiar,
        );

    // (título de sección, [(texto para el buscador, fila)])
    final secciones = <(String, List<(String, Widget)>)>[
      (l.tuCuenta, [
        (l.editarPerfil, fila(Icons.person_outline, l.editarPerfil,
            subtitulo: l.editarPerfilTexto, onTap: () => context.push(AppRoutes.editarPerfil))),
        (l.cambiarContrasena, fila(Icons.lock_outline, l.cambiarContrasena,
            subtitulo: l.contrasenaTexto, onTap: _cambiarContrasena)),
      ]),
      (l.comoUsas, [
        ('${l.tuActividadGpu} GPU estadísticas', fila(Icons.insights_outlined, l.tuActividadGpu,
            subtituloWidget: _resumenGpu(l))),
        (l.actividad, fila(Icons.favorite_border, l.actividad,
            onTap: () => context.push(AppRoutes.actividad))),
        (l.notificaciones, interruptor(Icons.notifications_none, l.notificaciones, l.notificacionesTexto,
            notificaciones, (v) => ref.read(notificacionesActivasProvider.notifier).poner(v))),
      ]),
      (l.preferencias, [
        (l.guardarCopiaPublicar, interruptor(Icons.download_outlined, l.guardarCopiaPublicar, null,
            guardarCopia, (v) => ref.read(guardarCopiaProvider.notifier).poner(v))),
        ('${l.filtroPredeterminado} filtro', fila(Icons.auto_awesome_outlined, l.filtroPredeterminado,
            key: const Key('selector-filtro-predeterminado'),
            final_: valor(AppFiltros.nombre(filtroPredeterminado)),
            onTap: () => _elegir(l.filtroPredeterminado, AppFiltros.nombres, filtroPredeterminado,
                (v) => ref.read(filtroPredeterminadoProvider.notifier).elegir(v)))),
        ('${l.tema} oscuro claro', fila(Icons.dark_mode_outlined, l.tema,
            key: const Key('selector-tema'),
            final_: valor(temas[tema]!),
            onTap: () => _elegir(l.tema, temas, tema, (v) => ref.read(temaProvider.notifier).elegir(v)))),
      ]),
      (l.privacidad, [
        (l.usuariosBloqueados, fila(Icons.block_outlined, l.usuariosBloqueados,
            onTap: () => context.push(AppRoutes.bloqueados))),
      ]),
      (l.servidor, [
        ('${l.servidor} ${l.urlApi} url', _servidor(l)),
      ]),
      if (modoDev)
        (l.opcionesDesarrollador, [
          (l.mostrarMetricas, interruptor(Icons.speed_outlined, l.mostrarMetricas, null, true,
              (_) => ref.read(modoDesarrolladorProvider.notifier).alternar())),
        ]),
      (l.informacion, [
        (l.comoFunciona, fila(Icons.help_outline, l.comoFunciona,
            onTap: () => context.push(AppRoutes.comoFunciona))),
        (l.version, fila(Icons.info_outline, l.version,
            final_: Text('${AppConfig.version}${modoDev ? ' · dev' : ''}', style: TextStyle(color: secundario)),
            onTap: _tocarVersion)),
      ]),
      (l.inicioSesion, [
        (l.cerrarSesion, fila(Icons.logout, l.cerrarSesion,
            color: Theme.of(context).colorScheme.primary,
            onTap: () => ref.read(authProvider).cerrarSesion())),
        (l.eliminarCuenta, fila(Icons.delete_outline, l.eliminarCuenta,
            color: AppColores.error, onTap: _eliminarCuenta)),
      ]),
    ];

    final q = _busqueda.trim().toLowerCase();
    final visibles = [
      for (final (titulo, filas) in secciones)
        (titulo, [for (final f in filas) if (q.isEmpty || '${f.$1} $titulo'.toLowerCase().contains(q)) f.$2]),
    ].where((s) => s.$2.isNotEmpty).toList();

    return Scaffold(
      appBar: AppBar(title: Text(l.configuracion, style: const TextStyle(fontWeight: FontWeight.w700))),
      body: Centrado(
        child: ListView(
          key: const Key('lista-ajustes'),
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              child: TextField(
                key: const Key('buscar-ajustes'),
                onChanged: (v) => setState(() => _busqueda = v),
                decoration: InputDecoration(
                  hintText: l.buscarAjustes,
                  prefixIcon: const Icon(Icons.search),
                  isDense: true,
                  filled: true,
                  fillColor: context.fondoSuave,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
            ),
            if (visibles.isEmpty)
              Padding(
                padding: const EdgeInsets.all(32),
                child: Text(l.sinAjustes, textAlign: TextAlign.center, style: TextStyle(color: secundario)),
              ),
            for (var i = 0; i < visibles.length; i++) ...[
              if (i > 0) Divider(height: 20, thickness: 6, color: context.fondoSuave),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 2),
                child: Text(_comoFrase(visibles[i].$1),
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: secundario)),
              ),
              ...visibles[i].$2,
            ],
          ],
        ),
      ),
    );
  }

  /// "PRIVACIDAD Y SEGURIDAD" → "Privacidad y seguridad", como los títulos de Instagram.
  static String _comoFrase(String t) =>
      t == t.toUpperCase() && t.length > 1 ? t[0] + t.substring(1).toLowerCase() : t;

  Widget _servidor(AppLocalizations l) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            TextField(
              key: const Key('campo-url'),
              controller: _url,
              keyboardType: TextInputType.url,
              autocorrect: false,
              decoration: InputDecoration(labelText: l.urlApi, prefixIcon: const Icon(Icons.dns_outlined)),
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
      );

  Widget _resumenGpu(AppLocalizations l) {
    final secundario = TextStyle(color: context.textoSecundario, height: 1.4);
    return ref.watch(estadisticasProvider).when(
          loading: () => const Padding(
            padding: EdgeInsets.only(top: 6, right: 40),
            child: LinearProgressIndicator(),
          ),
          error: (_, _) => GestureDetector(
            onTap: () => ref.invalidate(estadisticasProvider),
            child: Text('${l.estadisticasError} · ${l.reintentar}', style: secundario),
          ),
          data: (s) {
            final gpu = NumberFormat('0.#', 'es').format(s.gpuTotalMsTotal);
            final filtro = s.filtroFavorito == null ? l.sinFiltroFavorito : AppFiltros.nombre(s.filtroFavorito!);
            return Text(
              l.estadisticasResumen(s.procesadas, gpu, filtro, s.likesRecibidos),
              key: const Key('resumen-estadisticas-gpu'),
              style: secundario,
            );
          },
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
