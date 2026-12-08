import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/destacada.dart';
import '../models/historia.dart';
import '../models/perfil.dart';
import '../providers/app_providers.dart';
import '../services/tiempo_real.dart';

final historiasProvider = FutureProvider.autoDispose<List<GrupoHistorias>>(
    (ref) {
  final tiempoReal = ref.watch(tiempoRealProvider);
  alCambiar(ref, [
    tiempoReal.historias(),
    tiempoReal.historiasVistas(),
    tiempoReal.perfiles(),
  ], ref.invalidateSelf);
  return ref.watch(repositorioProvider).historias();
});

/// Destacadas de un perfil; se recargan si cambian sus destacadas o historias.
final destacadasProvider =
    FutureProvider.autoDispose.family<List<Destacada>, String>((ref, usuarioId) {
  final tiempoReal = ref.watch(tiempoRealProvider);
  alCambiar(ref, [tiempoReal.destacadas(), tiempoReal.historias()], ref.invalidateSelf);
  return ref.watch(repositorioProvider).destacadasDe(usuarioId);
});

/// Mis historias (también vencidas), para armar una destacada.
final archivoHistoriasProvider = FutureProvider.autoDispose<List<Historia>>(
    (ref) => ref.watch(repositorioProvider).archivoHistorias());

final miPerfilHistoriasProvider = FutureProvider.autoDispose<Perfil>((ref) {
  final tiempoReal = ref.watch(tiempoRealProvider);
  alCambiar(ref, [
    tiempoReal.historias(),
    tiempoReal.historiasVistas(),
    tiempoReal.perfiles(),
  ], ref.invalidateSelf);
  final id = ref.watch(miIdProvider);
  if (id == null) throw StateError('No hay una sesión activa.');
  return ref.watch(repositorioProvider).perfil(id);
});
