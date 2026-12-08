import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/publicacion.dart';
import '../providers/app_providers.dart';
import '../services/tiempo_real.dart';

/// Publicaciones por página que entrega `GET /feed` (PublicacionRepositorio.TAMANO_PAGINA).
const tamanoPaginaFeed = 20;

class AlcanceFeedNotifier extends Notifier<String> {
  @override
  String build() => 'todos';

  void filtrar(String alcance) => state = alcance;
}

final alcanceFeedProvider = NotifierProvider<AlcanceFeedNotifier, String>(AlcanceFeedNotifier.new);

class FeedController extends AsyncNotifier<List<Publicacion>> {
  bool _hayMas = true;
  bool _cargandoMas = false;
  var _alcance = 'todos';

  bool get hayMas => _hayMas;

  @override
  Future<List<Publicacion>> build() {
    _alcance = ref.watch(alcanceFeedProvider);
    _hayMas = true;
    final tiempoReal = ref.watch(tiempoRealProvider);
    alCambiar(
      ref,
      [
        tiempoReal.likes(),
        tiempoReal.todosLosComentarios(),
        tiempoReal.publicaciones(),
        tiempoReal.perfiles(),
      ],
      recargar,
    );
    return ref.watch(repositorioProvider).feed(alcance: _alcance).then((l) {
      _hayMas = l.length >= tamanoPaginaFeed;
      return l;
    });
  }

  /// Scroll infinito: pide las anteriores a la última que ya se ve.
  Future<void> cargarMas() async {
    final actual = state.valueOrNull;
    if (actual == null || actual.isEmpty || !_hayMas || _cargandoMas) return;
    _cargandoMas = true;
    try {
      final mas = await ref
          .read(repositorioProvider)
          .feed(antes: actual.last.creada, alcance: _alcance);
      _hayMas = mas.length >= tamanoPaginaFeed;
      final ids = actual.map((p) => p.id).toSet();
      state = AsyncData([...actual, ...mas.where((p) => !ids.contains(p.id))]);
    } catch (_) {
      // Si falla, se queda lo que ya se ve; el próximo scroll lo intenta de nuevo.
    } finally {
      _cargandoMas = false;
    }
  }

  Future<void> recargar() async {
    final r = await AsyncValue.guard(
        () => ref.read(repositorioProvider).feed(alcance: _alcance));
    // Si falla un refresco en segundo plano, se queda lo que ya se veía.
    if (r.hasValue) {
      _hayMas = r.value!.length >= tamanoPaginaFeed;
      final actual = state.valueOrNull;
      if (actual != null && actual.length > tamanoPaginaFeed) {
        final primeraPagina = r.value!;
        final idsPrimeraPagina = primeraPagina.map((p) => p.id).toSet();
        final siguientes = actual
            .skip(tamanoPaginaFeed)
            .where((p) => !idsPrimeraPagina.contains(p.id));
        state = AsyncData([...primeraPagina, ...siguientes]);
        return;
      }
    }
    if (r.hasValue || !state.hasValue) state = r;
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
