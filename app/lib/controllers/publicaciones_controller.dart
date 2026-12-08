import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gal/gal.dart';

import '../models/actividad.dart';
import '../models/carrera.dart';
import '../models/comentario.dart';
import '../models/perfil.dart';
import '../models/procesamiento.dart';
import '../models/publicacion.dart';
import '../providers/app_providers.dart';
import '../services/tiempo_real.dart';
import 'feed_controller.dart';

final publicacionProvider = FutureProvider.autoDispose.family<Publicacion, String>((ref, id) {
  final tiempoReal = ref.watch(tiempoRealProvider);
  alCambiar(ref, [
    tiempoReal.likes(),
    tiempoReal.comentarios(id),
    tiempoReal.publicaciones(),
  ], ref.invalidateSelf);
  return ref.watch(repositorioProvider).publicacion(id);
});

final perfilProvider = FutureProvider.autoDispose.family<Perfil, String>((ref, id) {
  final tiempoReal = ref.watch(tiempoRealProvider);
  alCambiar(ref, [
    tiempoReal.seguidores(),
    tiempoReal.publicaciones(),
    tiempoReal.perfiles(),
  ], ref.invalidateSelf);
  return ref.watch(repositorioProvider).perfil(id);
});

final seguidoresProvider = FutureProvider.autoDispose.family<List<Perfil>, String>((ref, id) {
  final tiempoReal = ref.watch(tiempoRealProvider);
  alCambiar(ref, [tiempoReal.seguidores(), tiempoReal.perfiles()], ref.invalidateSelf);
  return ref.watch(repositorioProvider).seguidores(id);
});

final seguidosProvider = FutureProvider.autoDispose.family<List<Perfil>, String>((ref, id) {
  final tiempoReal = ref.watch(tiempoRealProvider);
  alCambiar(ref, [tiempoReal.seguidores(), tiempoReal.perfiles()], ref.invalidateSelf);
  return ref.watch(repositorioProvider).seguidos(id);
});

final carrerasProvider = FutureProvider.autoDispose<List<Carrera>>(
    (ref) => ref.watch(repositorioProvider).carreras());

final publicacionesDeProvider =
    FutureProvider.autoDispose.family<List<Publicacion>, String>((ref, id) {
  final tiempoReal = ref.watch(tiempoRealProvider);
  alCambiar(ref, [
    tiempoReal.publicaciones(),
    tiempoReal.likes(),
    tiempoReal.todosLosComentarios(),
  ], ref.invalidateSelf);
  return ref.watch(repositorioProvider).publicacionesDe(id);
});

final explorarProvider = FutureProvider.autoDispose<List<Publicacion>>((ref) {
  final tiempoReal = ref.watch(tiempoRealProvider);
  alCambiar(ref, [tiempoReal.publicaciones()], ref.invalidateSelf);
  return ref.watch(repositorioProvider).feed(alcance: 'todos');
});

final historialProvider = FutureProvider.autoDispose<List<Procesamiento>>(
    (ref) => ref.watch(repositorioProvider).historial());

final procesamientoProvider = FutureProvider.autoDispose.family<Procesamiento, String>(
    (ref, id) => ref.watch(repositorioProvider).procesamiento(id));

final actividadProvider = FutureProvider.autoDispose<List<Actividad>>((ref) {
  final tiempoReal = ref.watch(tiempoRealProvider);
  alCambiar(ref, [
    tiempoReal.likes(),
    tiempoReal.todosLosComentarios(),
    tiempoReal.seguidores(),
  ], ref.invalidateSelf);
  return ref.watch(repositorioProvider).actividad();
});

final avisosNuevosProvider = FutureProvider.autoDispose<int>((ref) {
  final repo = ref.watch(repositorioProvider);
  final tiempoReal = ref.watch(tiempoRealProvider);
  alCambiar(ref, [
    tiempoReal.likes(),
    tiempoReal.todosLosComentarios(),
    tiempoReal.seguidores(),
  ], ref.invalidateSelf);
  final preferencias = ref.watch(preferenciasProvider);
  final observador = _ObservadorActividad(() => ref.invalidateSelf());
  WidgetsBinding.instance.addObserver(observador);
  observador.actualizar(WidgetsBinding.instance.lifecycleState);
  ref.onDispose(() => observador.dispose());

  return repo.actividad().then((avisos) {
    final guardada = preferencias.getString('ultimaActividadVista');
    final ultimaVista = guardada == null ? null : DateTime.parse(guardada);
    return avisos
        .where(
          (aviso) =>
              aviso.tipo != TipoActividad.procesamientoListo &&
              aviso.tipo != TipoActividad.procesamientoFallido &&
              (ultimaVista == null || aviso.fecha.isAfter(ultimaVista)),
        )
        .length;
  });
});

class _ObservadorActividad with WidgetsBindingObserver {
  _ObservadorActividad(this.alActualizar);

  final VoidCallback alActualizar;
  Timer? _timer;

  void actualizar(AppLifecycleState? estado) {
    _timer?.cancel();
    _timer = null;
    if (estado == AppLifecycleState.resumed) {
      _timer = Timer.periodic(const Duration(seconds: 30), (_) => alActualizar());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState estado) {
    actualizar(estado);
    if (estado == AppLifecycleState.resumed) alActualizar();
  }

  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
  }
}

final bloqueadosProvider = FutureProvider.autoDispose<List<Perfil>>(
    (ref) => ref.watch(repositorioProvider).bloqueados());

/// Comentarios de una publicación, en vivo: cada aviso de Realtime vuelve a pedirlos.
class ComentariosController extends AutoDisposeFamilyAsyncNotifier<List<Comentario>, String> {
  @override
  Future<List<Comentario>> build(String publicacionId) {
    final tiempoReal = ref.watch(tiempoRealProvider);
    alCambiar(
      ref,
      [tiempoReal.comentarios(publicacionId), tiempoReal.perfiles()],
      recargar,
    );
    return ref.watch(repositorioProvider).comentarios(publicacionId);
  }

  Future<void> recargar() async {
    final r = await AsyncValue.guard(() => ref.read(repositorioProvider).comentarios(arg));
    if (r.hasValue || !state.hasValue) state = r;
  }

  Future<void> comentar(String texto) async {
    final t = texto.trim();
    if (t.isEmpty) return;
    final c = await ref.read(repositorioProvider).comentar(arg, t);
    final actual = state.valueOrNull ?? const [];
    if (!actual.any((x) => x.id == c.id)) state = AsyncData([...actual, c]);
    ref.invalidate(feedControllerProvider);
  }
}

final comentariosProvider = AsyncNotifierProvider.autoDispose
    .family<ComentariosController, List<Comentario>, String>(ComentariosController.new);

/// Acciones sobre publicaciones y perfiles que refrescan las pantallas afectadas.
class AccionesController {
  AccionesController(this.ref);
  final Ref ref;

  void _refrescar({String? publicacionId, String? usuarioId}) {
    ref.invalidate(feedControllerProvider);
    ref.invalidate(historialProvider);
    if (publicacionId != null) ref.invalidate(publicacionProvider(publicacionId));
    if (usuarioId != null) {
      ref.invalidate(perfilProvider(usuarioId));
      ref.invalidate(publicacionesDeProvider(usuarioId));
    }
  }

  Future<Publicacion> publicar(String procesamientoId, String descripcion) async {
    final p = await ref
        .read(repositorioProvider)
        .publicar(procesamientoId: procesamientoId, descripcion: descripcion.trim());
    _refrescar(usuarioId: p.autor.id);
    return p;
  }

  Future<void> editarDescripcion(Publicacion p, String texto) async {
    await ref.read(repositorioProvider).editarDescripcion(p.id, texto.trim());
    _refrescar(publicacionId: p.id, usuarioId: p.autor.id);
  }

  Future<void> eliminar(Publicacion p) async {
    await ref.read(repositorioProvider).eliminarPublicacion(p.id);
    _refrescar(usuarioId: p.autor.id);
  }

  Future<void> reportarPublicacion(String id) =>
      ref.read(repositorioProvider).reportar(publicacionId: id, motivo: 'inapropiado');

  Future<void> reportarUsuario(String id) =>
      ref.read(repositorioProvider).reportar(usuarioId: id, motivo: 'inapropiado');

  Future<void> bloquear(String usuarioId) async {
    await ref.read(repositorioProvider).bloquear(usuarioId);
    ref.invalidate(bloqueadosProvider);
    _refrescar(usuarioId: usuarioId);
  }

  Future<void> desbloquear(String usuarioId) async {
    await ref.read(repositorioProvider).desbloquear(usuarioId);
    ref.invalidate(bloqueadosProvider);
    _refrescar(usuarioId: usuarioId);
  }

  Future<Perfil> editarPerfil(
      {required String nombre, required String usuario, required String bio, String? carrera,
      String? sede, List<int>? avatar}) async {
    final p = await ref
        .read(repositorioProvider)
        .editarPerfil(nombre: nombre.trim(), usuario: usuario.trim(), bio: bio.trim(),
            carrera: carrera, sede: sede, avatar: avatar);
    _refrescar(usuarioId: p.id);
    return p;
  }

  /// Guarda en la galería del teléfono (Android e iPhone) con el paquete gal.
  Future<void> guardarEnGaleria(String url) async {
    final resolver = ref.read(resolverUrlProvider);
    final bytes = await ref.read(repositorioProvider).descargarImagen(resolver(url));
    if (!await Gal.hasPermission()) await Gal.requestPermission();
    await Gal.putImageBytes(bytes, name: 'upsglam-${DateTime.now().millisecondsSinceEpoch}');
  }

  Future<void> eliminarCuenta() async {
    await ref.read(repositorioProvider).eliminarCuenta();
    await ref.read(authProvider).cerrarSesion();
  }
}

final accionesProvider = Provider<AccionesController>(AccionesController.new);
