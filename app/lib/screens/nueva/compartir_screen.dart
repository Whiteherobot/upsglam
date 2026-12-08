import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../config/app_config.dart';
import '../../controllers/editor_controller.dart';
import '../../controllers/historias_controller.dart';
import '../../controllers/publicaciones_controller.dart';
import '../../l10n/generado/app_localizations.dart';
import '../../models/procesamiento.dart';
import '../../providers/app_providers.dart';
import '../../routes/app_routes.dart';
import '../../utils/constants/app_colores.dart';
import '../../utils/constants/app_filtros.dart';
import '../../widgets/common/hoja_opciones.dart';
import '../../widgets/common/imagen_red.dart';
import '../../widgets/common/textos_error.dart';
import '../../widgets/publicacion/tabla_metricas.dart';
import '../../utils/pantalla.dart';

/// Pantalla 5: descripción y publicar. Publicar NO vuelve a subir la foto: usa el procesamiento.
class CompartirScreen extends ConsumerStatefulWidget {
  const CompartirScreen({super.key});

  @override
  ConsumerState<CompartirScreen> createState() => _CompartirScreenState();
}

class _CompartirScreenState extends ConsumerState<CompartirScreen> {
  final _descripcion = TextEditingController();
  bool _publicando = false;
  bool _esHistoria = false;

  @override
  void dispose() {
    _descripcion.dispose();
    super.dispose();
  }

  Future<void> _publicar(Procesamiento proc) async {
    if (_publicando) return;
    final l = AppLocalizations.of(context);
    final esHistoria = _esHistoria;
    setState(() => _publicando = true);
    try {
      if (esHistoria) {
        await ref.read(repositorioProvider).crearHistoria(proc.id);
        ref.invalidate(historiasProvider);
      } else {
        await ref.read(accionesProvider).publicar(proc.id, _descripcion.text);
      }
      if (!esHistoria && ref.read(guardarCopiaProvider) && proc.urlResultado != null) {
        // Si falla la copia, la publicación igual quedó hecha: solo se avisa.
        await ref
            .read(accionesProvider)
            .guardarEnGaleria(proc.urlResultado!)
            .catchError((_) {
          if (mounted) avisar(context, l.noSePudoGuardar);
        });
      }
      if (!mounted) return;
      ref.read(editorProvider.notifier).reiniciar();
      avisar(context, esHistoria ? l.historiaCompartida : l.publicado);
      context.go(AppRoutes.feed);
    } catch (e) {
      if (!mounted) return;
      setState(() => _publicando = false);
      avisar(context, textosError(l, e).$1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final e = ref.watch(editorProvider);
    final proc = e.resultado;
    if (proc == null) return const Scaffold(body: SizedBox.shrink());
    final guardarCopia = ref.watch(guardarCopiaProvider);
    final modoDev = ref.watch(modoDesarrolladorProvider);
    final nivel = switch (proc.nivel) {
      'bajo' => l.nivelBajo,
      'alto' => l.nivelAlto,
      _ => l.nivelMedio,
    };
    return Scaffold(
      appBar: AppBar(
        title: Text(l.navNueva, style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: SafeArea(
        child: Centrado(child: Column(
          children: [
            Expanded(
              child: ListView(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: SegmentedButton<String>(
                      key: const Key('tipo-compartir'),
                      segments: [
                        ButtonSegment(
                          value: 'publicacion',
                          label: Text(l.tipoPublicacion),
                          icon: const Icon(Icons.grid_on_outlined),
                        ),
                        ButtonSegment(
                          value: 'historia',
                          label: Text(l.tipoHistoria),
                          icon: const Icon(Icons.circle_outlined),
                        ),
                      ],
                      selected: {_esHistoria ? 'historia' : 'publicacion'},
                      onSelectionChanged: _publicando
                          ? null
                          : (seleccion) =>
                              setState(() => _esHistoria = seleccion.single == 'historia'),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 12,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: SizedBox.square(
                              dimension: 72, child: ImagenRed(proc.urlResultado ?? '')),
                        ),
                        if (_esHistoria)
                          Expanded(
                            child: Text(
                              l.tipoHistoria,
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          )
                        else
                          Expanded(
                            child: TextField(
                              controller: _descripcion,
                              enabled: !_publicando,
                              maxLines: 5,
                              minLines: 3,
                              maxLength: AppConfig.maxDescripcion,
                              decoration: InputDecoration(
                                hintText: l.descripcionHint,
                                filled: false,
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    title: Text(l.filtroAplicado),
                    trailing: Text('${AppFiltros.nombre(proc.filtro)} · $nivel',
                        style: TextStyle(color: context.textoSecundario)),
                  ),
                  const Divider(height: 1),
                  if (!_esHistoria)
                    SwitchListTile(
                      title: Text(l.guardarCopia),
                      value: guardarCopia,
                      activeThumbColor: AppColores.azul,
                      onChanged: (v) => ref.read(guardarCopiaProvider.notifier).poner(v),
                    ),
                  if (modoDev && proc.metricas != null) ...[
                    const Divider(height: 1),
                    ExpansionTile(
                      title: Text(l.metricasGpu),
                      children: [TablaMetricas(proc)],
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: FilledButton(
                onPressed: _publicando ? null : () => _publicar(proc),
                child: Text(
                    _publicando ? l.publicando : (_esHistoria ? l.publicarHistoria : l.compartir)),
              ),
            ),
          ],
        )),
      ),
    );
  }
}
