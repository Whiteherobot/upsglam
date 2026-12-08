import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../config/app_config.dart';
import '../../controllers/publicaciones_controller.dart';
import '../../l10n/generado/app_localizations.dart';
import '../../models/comentario.dart';
import '../../models/perfil.dart';
import '../../providers/app_providers.dart';
import '../../routes/app_routes.dart';
import '../../utils/constants/app_colores.dart';
import '../../utils/constants/app_filtros.dart';
import '../../utils/tiempo.dart';
import '../../widgets/common/avatar_usuario.dart';
import '../../widgets/common/estado_vista.dart';
import '../../widgets/common/hoja_opciones.dart';
import '../../widgets/common/textos_error.dart';
import '../../utils/pantalla.dart';

/// Pantalla 6: comentarios en vivo (Supabase Realtime avisa y se vuelven a pedir a WebFlux).
class ComentariosScreen extends ConsumerStatefulWidget {
  const ComentariosScreen({super.key, required this.publicacionId});
  final String publicacionId;

  @override
  ConsumerState<ComentariosScreen> createState() => _ComentariosScreenState();
}

class _ComentariosScreenState extends ConsumerState<ComentariosScreen> {
  final _texto = TextEditingController();
  bool _enviando = false;

  @override
  void initState() {
    super.initState();
    _texto.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  Future<void> _publicar() async {
    if (_enviando || _texto.text.trim().isEmpty) return;
    setState(() => _enviando = true);
    try {
      await ref.read(comentariosProvider(widget.publicacionId).notifier).comentar(_texto.text);
      _texto.clear();
    } catch (e) {
      if (mounted) avisar(context, textosError(AppLocalizations.of(context), e).$1);
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final comentarios = ref.watch(comentariosProvider(widget.publicacionId));
    final pub = ref.watch(publicacionProvider(widget.publicacionId)).valueOrNull;
    final miId = ref.watch(miIdProvider);
    final yo = miId == null ? null : ref.watch(perfilProvider(miId)).valueOrNull;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.comentarios, style: const TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Row(
              spacing: 6,
              children: [
                Container(
                    width: 8,
                    height: 8,
                    decoration:
                        const BoxDecoration(color: Color(0xFF16A34A), shape: BoxShape.circle)),
                Text(l.enVivo,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                        color: AppColores.exito)),
              ],
            ),
          ),
        ],
      ),
      body: Centrado(child: Column(
        children: [
          if (pub != null) ...[
            _Fila(
              autor: pub.autor,
              texto: pub.descripcion,
              pie: '${haceCorto(l, pub.creada)} · ${AppFiltros.nombre(pub.filtro)}',
            ),
            const Divider(height: 1),
          ],
          Expanded(
            child: comentarios.when(
              skipLoadingOnRefresh: true,
              skipLoadingOnReload: true,
              loading: () => const EstadoVista.cargando(),
              error: (e, _) => EstadoVista.error(
                  error: e,
                  alReintentar: () => ref.invalidate(comentariosProvider(widget.publicacionId))),
              data: (lista) => lista.isEmpty
                  ? EstadoVista.vacio(titulo: l.sinComentariosTitulo, texto: l.sinComentariosTexto)
                  : ListView.builder(
                      itemCount: lista.length,
                      itemBuilder: (_, i) => _filaComentario(l, lista[i]),
                    ),
            ),
          ),
          const Divider(height: 1),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
              child: Row(
                spacing: 10,
                children: [
                  if (yo != null) AvatarUsuario(yo),
                  Expanded(
                    child: TextField(
                      controller: _texto,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: AppConfig.maxComentario,
                      textCapitalization: TextCapitalization.sentences,
                      onSubmitted: (_) => _publicar(),
                      decoration: InputDecoration(
                        hintText: l.agregarComentario,
                        counterText: '',
                        isDense: true,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(22)),
                        enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(22),
                            borderSide: BorderSide(color: context.borde)),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _texto.text.trim().isEmpty || _enviando ? null : _publicar,
                    child: Text(l.publicar, style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
          ),
        ],
      )),
    );
  }

  Widget _filaComentario(AppLocalizations l, Comentario c) =>
      _Fila(autor: c.autor, texto: c.texto, pie: haceCorto(l, c.creado));
}

class _Fila extends ConsumerWidget {
  const _Fila({required this.autor, required this.texto, required this.pie});
  final Perfil autor;
  final String texto;
  final String pie;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void irPerfil() => autor.id == ref.read(miIdProvider)
        ? context.go(AppRoutes.perfil)
        : context.push(AppRoutes.perfilDe(autor.id));
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          GestureDetector(onTap: irPerfil, child: AvatarUsuario(autor)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text.rich(TextSpan(children: [
                  TextSpan(
                      text: '${autor.usuario} ',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  TextSpan(text: texto),
                ])),
                Text(pie, style: TextStyle(fontSize: 12, color: context.textoSecundario)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
