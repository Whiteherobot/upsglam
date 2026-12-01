import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../controllers/auth_controller.dart';
import '../../l10n/generado/app_localizations.dart';
import '../../utils/constants/app_colores.dart';
import '../../utils/validadores.dart';
import 'error_formulario.dart';

class RegistroScreen extends ConsumerStatefulWidget {
  const RegistroScreen({super.key});

  @override
  ConsumerState<RegistroScreen> createState() => _RegistroScreenState();
}

class _RegistroScreenState extends ConsumerState<RegistroScreen> {
  final _form = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _usuario = TextEditingController();
  final _correo = TextEditingController();
  final _contrasena = TextEditingController();
  final _repetir = TextEditingController();

  @override
  void dispose() {
    for (final c in [_nombre, _usuario, _correo, _contrasena, _repetir]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _registrar() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    await ref.read(authControllerProvider.notifier).registrar(
        nombre: _nombre.text,
        usuario: _usuario.text,
        correo: _correo.text,
        contrasena: _contrasena.text);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final estado = ref.watch(authControllerProvider);
    Widget campo(TextEditingController c, String etiqueta, String? Function(String?) validar,
            {bool oculto = false, TextInputType? teclado}) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TextFormField(
            controller: c,
            decoration: InputDecoration(labelText: etiqueta),
            obscureText: oculto,
            keyboardType: teclado,
            textInputAction: TextInputAction.next,
            validator: validar,
          ),
        );
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 8, 28, 24),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l.crearCuentaTitulo,
                    style: const TextStyle(
                        fontSize: 30, fontWeight: FontWeight.w700, color: AppColores.azul)),
                const SizedBox(height: 4),
                Text(l.crearCuentaSubtitulo,
                    style: const TextStyle(color: AppColores.textoSecundario)),
                const SizedBox(height: 20),
                campo(_nombre, l.nombreCompleto, (v) => validarObligatorio(l, v)),
                campo(_usuario, l.nombreUsuario, (v) => validarObligatorio(l, v)),
                campo(_correo, l.correo, (v) => validarCorreo(l, v),
                    teclado: TextInputType.emailAddress),
                campo(_contrasena, l.contrasena, (v) => validarContrasena(l, v), oculto: true),
                campo(_repetir, l.repetirContrasena,
                    (v) => v == _contrasena.text ? null : l.contrasenasDistintas,
                    oculto: true),
                ErrorFormulario(estado: estado),
                FilledButton(
                  onPressed: estado.isLoading ? null : _registrar,
                  child: Text(l.registrarme),
                ),
                const SizedBox(height: 8),
                Text(l.registroNota,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12, color: AppColores.textoSecundario)),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(l.conCuenta, style: const TextStyle(color: AppColores.textoSecundario)),
                    TextButton(onPressed: () => context.pop(), child: Text(l.iniciaSesion)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
