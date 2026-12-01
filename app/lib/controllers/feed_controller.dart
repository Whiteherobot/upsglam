import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/publicacion.dart';
import '../providers/app_providers.dart';

class FeedController extends AsyncNotifier<List<Publicacion>> {
  @override
  Future<List<Publicacion>> build() => ref.watch(repositorioProvider).feed();

  Future<void> recargar() async {
    state = await AsyncValue.guard(() => ref.read(repositorioProvider).feed());
  }

  /// Like optimista: se pinta al instante y se revierte si el servidor falla.
  Future<void> alternarLike(Publicacion p) async {
    final antes = state.valueOrNull;
    if (antes == null) return;
    final nueva = p.copyWith(meGusta: !p.meGusta, likes: p.likes + (p.meGusta ? -1 : 1));
    state = AsyncData([for (final x in antes) x.id == p.id ? nueva : x]);
    try {
      final repo = ref.read(repositorioProvider);
      p.meGusta ? await repo.quitarLike(p.id) : await repo.darLike(p.id);
    } catch (_) {
      state = AsyncData(antes);
      rethrow;
    }
  }
}

final feedControllerProvider =
    AsyncNotifierProvider<FeedController, List<Publicacion>>(FeedController.new);
