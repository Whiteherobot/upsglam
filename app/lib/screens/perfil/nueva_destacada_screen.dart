import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../controllers/historias_controller.dart';
import '../../l10n/generado/app_localizations.dart';
import '../../providers/app_providers.dart';
import '../../routes/app_routes.dart';
import '../../utils/constants/app_colores.dart';
import '../../utils/pantalla.dart';
import '../../widgets/common/estado_vista.dart';
import '../../widgets/common/hoja_opciones.dart';
import '../../widgets/common/imagen_red.dart';
import '../../widgets/common/textos_error.dart';

/// Nueva destacada, como Instagram: se eligen historias propias (también las vencidas),
/// se le pone un nombre y queda fija en el perfil.
class NuevaDestacadaScreen extends ConsumerStatefulWidget {
  const NuevaDestacadaScreen({super.key});

  @override
  ConsumerState<NuevaDestacadaScreen> createState() => _NuevaDestacadaScreenState();
}

class _NuevaDestacadaScreenState extends ConsumerState<NuevaDestacadaScreen> {
  final _titulo = TextEditingController();
  final _elegidas = <String>[];
  bool _guardando = false;

  @override
  void dispose() {
    _titulo.dispose();
    super.dispose();
  }

  bool get _listo => _titulo.text.trim().isNotEmpty && _elegidas.isNotEmpty && !_guardando;

  Future<void> _crear() async {
    final l = AppLocalizations.of(context);
    setState(() => _guardando = true);
    try {
      await ref.read(repositorioProvider).crearDestacada(_titulo.text.trim(), List.of(_elegidas));
      final miId = ref.read(miIdProvider);
      if (miId != null) ref.invalidate(destacadasProvider(miId));
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) {
        setState(() => _guardando = false);
        avisar(context, textosError(l, e).$1);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final archivo = ref.watch(archivoHistoriasProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.nuevaDestacada, style: const TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          TextButton(
            key: const Key('crear-destacada'),
            onPressed: _listo ? _crear : null,
            child: Text(l.crear, style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
      body: Centrado(
        maxAncho: 935,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                key: const Key('titulo-destacada'),
                controller: _titulo,
                maxLength: 30,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: l.nombreDestacada,
                  hintText: l.nombreDestacadaEjemplo,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(l.eligeHistorias(_elegidas.length),
                    style: TextStyle(color: context.textoSecundario)),
              ),
            ),
            Expanded(
              child: archivo.when(
                loading: () => const EstadoVista.cargando(),
                error: (e, _) => EstadoVista.error(
                    error: e, alReintentar: () => ref.invalidate(archivoHistoriasProvider)),
                data: (historias) => historias.isEmpty
                    ? EstadoVista.vacio(
                        titulo: l.sinHistoriasArchivo,
                        texto: l.sinHistoriasArchivoTexto,
                        accion: FilledButton(
                          onPressed: () => context.push(AppRoutes.camara),
                          child: Text(l.subirHistoria),
                        ),
                      )
                    : GridView.builder(
                        key: const Key('grilla-archivo'),
                        padding: EdgeInsets.zero,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: esAncha(context) ? 5 : 3,
                          mainAxisSpacing: 2,
                          crossAxisSpacing: 2,
                          childAspectRatio: 9 / 16,
                        ),
                        itemCount: historias.length,
                        itemBuilder: (_, i) {
                          final h = historias[i];
                          final n = _elegidas.indexOf(h.id);
                          return GestureDetector(
                            onTap: () => setState(() =>
                                n >= 0 ? _elegidas.remove(h.id) : _elegidas.add(h.id)),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                ImagenRed(h.urlImagen),
                                if (n >= 0) ColoredBox(color: Colors.white.withValues(alpha: 0.3)),
                                Positioned(
                                  right: 6,
                                  top: 6,
                                  child: Container(
                                    width: 24,
                                    height: 24,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: n >= 0 ? AppColores.oro : Colors.black26,
                                      border: Border.all(color: Colors.white, width: 1.5),
                                    ),
                                    child: n >= 0
                                        ? Text('${n + 1}',
                                            style: const TextStyle(
                                                color: AppColores.azul,
                                                fontWeight: FontWeight.w800,
                                                fontSize: 12))
                                        : null,
                                  ),
                                ),
                                Positioned(
                                  left: 6,
                                  bottom: 6,
                                  child: Text(
                                    '${h.creada.day}/${h.creada.month}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                      shadows: [Shadow(blurRadius: 4)],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
