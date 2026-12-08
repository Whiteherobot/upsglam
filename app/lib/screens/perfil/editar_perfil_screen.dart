import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../controllers/publicaciones_controller.dart';
import '../../l10n/generado/app_localizations.dart';
import '../../models/perfil.dart';
import '../../providers/app_providers.dart';
import '../../routes/app_routes.dart';
import '../../utils/constants/app_colores.dart';
import '../../utils/pantalla.dart';
import '../../utils/validadores.dart';
import '../../widgets/common/avatar_usuario.dart';
import '../../widgets/common/estado_vista.dart';
import '../../widgets/common/hoja_opciones.dart';
import '../../widgets/common/textos_error.dart';

/// Pantalla 11: Cancelar / Editar perfil / Listo, como en Instagram.
class EditarPerfilScreen extends ConsumerWidget {
  const EditarPerfilScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final miId = ref.watch(miIdProvider);
    if (miId == null) {
      return const Scaffold(body: Centrado(child: EstadoVista.cargando()));
    }
    return ref.watch(perfilProvider(miId)).when(
          loading: () => const Scaffold(body: Centrado(child: EstadoVista.cargando())),
          error: (e, _) => Scaffold(
              appBar: AppBar(),
              body: Centrado(
                child: EstadoVista.error(
                    error: e, alReintentar: () => ref.invalidate(perfilProvider(miId))),
              )),
          data: (p) => _Formulario(perfil: p),
        );
  }
}

class _Formulario extends ConsumerStatefulWidget {
  const _Formulario({required this.perfil});
  final Perfil perfil;

  @override
  ConsumerState<_Formulario> createState() => _FormularioState();
}

class _FormularioState extends ConsumerState<_Formulario> {
  final _form = GlobalKey<FormState>();
  late final _nombre = TextEditingController(text: widget.perfil.nombre);
  late final _usuario = TextEditingController(text: widget.perfil.usuario);
  late final _bio = TextEditingController(text: widget.perfil.bio);
  Uint8List? _avatar;
  bool _guardando = false;

  @override
  void dispose() {
    _nombre.dispose();
    _usuario.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _cambiarFoto() async {
    final x = await ImagePicker()
        .pickImage(source: ImageSource.gallery, maxWidth: 512, maxHeight: 512, imageQuality: 85);
    if (x == null) return;
    final b = await x.readAsBytes();
    setState(() => _avatar = b);
  }

  Future<void> _guardar() async {
    if (_guardando || !_form.currentState!.validate()) return;
    final l = AppLocalizations.of(context);
    setState(() => _guardando = true);
    try {
      await ref.read(accionesProvider).editarPerfil(
          nombre: _nombre.text, usuario: _usuario.text, bio: _bio.text, avatar: _avatar);
      if (!mounted) return;
      avisar(context, l.perfilGuardado);
      context.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _guardando = false);
      avisar(context, textosError(l, e).$1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final correo = ref.watch(authProvider).actual?.correo ?? '';
    return Scaffold(
      appBar: AppBar(
        leadingWidth: 96,
        leading: TextButton(
          onPressed: () => context.pop(),
          child: Text(l.cancelar, style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
        ),
        centerTitle: true,
        title: Text(l.editarPerfil, style: const TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          TextButton(
            onPressed: _guardando ? null : _guardar,
            child: Text(l.listo, style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
      body: Centrado(
        child: Form(
          key: _form,
          child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: _avatar != null
                  ? ClipOval(
                      child: Image.memory(_avatar!, width: 88, height: 88, fit: BoxFit.cover))
                  : AvatarUsuario(widget.perfil, radio: 44),
            ),
            Center(
              child: TextButton(onPressed: _cambiarFoto, child: Text(l.cambiarFotoPerfil)),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nombre,
              decoration: InputDecoration(labelText: l.nombre),
              validator: (v) => validarObligatorio(l, v),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _usuario,
              decoration: InputDecoration(labelText: l.usuario),
              autocorrect: false,
              validator: (v) => validarUsuario(l, v),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _bio,
              decoration: InputDecoration(labelText: l.biografia),
              maxLines: 3,
              minLines: 1,
              maxLength: 150,
            ),
            const SizedBox(height: 4),
            TextFormField(
              initialValue: correo,
              enabled: false,
              decoration: InputDecoration(labelText: l.correo),
            ),
            const SizedBox(height: 8),
            Text(l.correoNoEditable,
                style: TextStyle(fontSize: 12, color: context.textoSecundario)),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: () => context.push(AppRoutes.carreraSedeEditar),
              icon: const Icon(Icons.school_outlined),
              label: Text(l.editarCarreraSede),
            ),
          ],
          ),
        ),
      ),
    );
  }
}
