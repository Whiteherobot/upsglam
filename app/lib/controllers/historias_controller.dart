import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/historia.dart';
import '../models/perfil.dart';
import '../providers/app_providers.dart';

final historiasProvider = FutureProvider.autoDispose<List<GrupoHistorias>>(
    (ref) => ref.watch(repositorioProvider).historias());

final miPerfilHistoriasProvider = FutureProvider.autoDispose<Perfil>((ref) {
  final id = ref.watch(miIdProvider);
  if (id == null) throw StateError('No hay una sesión activa.');
  return ref.watch(repositorioProvider).perfil(id);
});
