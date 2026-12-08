import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../controllers/auth_controller.dart';
import '../../l10n/generado/app_localizations.dart';
import '../../routes/app_routes.dart';
import '../../utils/constants/app_colores.dart';
import '../../utils/constants/comunidad_ups.dart';
import '../../utils/validadores.dart';
import 'error_formulario.dart';
import '../../utils/pantalla.dart';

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

  bool get _correoPermitido => correoInstitucionalUpsValido(_correo.text);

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
    final registrado = await ref.read(authControllerProvider.notifier).registrar(
        nombre: _nombre.text,
        usuario: _usuario.text,
        correo: _correo.text,
        contrasena: _contrasena.text);
    if (registrado && mounted) context.go(AppRoutes.carreraSedeInicio);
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
      body: Centrado(child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 8, 28, 24),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l.crearCuentaTitulo,
                    style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Theme.of(context).colorScheme.onSurface
                            : AppColores.azul)),
                const SizedBox(height: 4),
                Text(l.crearCuentaSubtitulo,
                    style: TextStyle(color: context.textoSecundario)),
                const SizedBox(height: 20),
                campo(_nombre, l.nombreCompleto, (v) => validarObligatorio(l, v)),
                campo(_usuario, l.nombreUsuario, (v) => validarUsuario(l, v)),
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TextFormField(
                    controller: _correo,
                    decoration: InputDecoration(
                      labelText: l.correo,
                      errorText: _correo.text.isNotEmpty && !_correoPermitido
                          ? l.correoUpsNoInstitucional
                          : null,
                    ),
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    validator: (v) => validarCorreo(l, v),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                campo(_contrasena, l.contrasena, (v) => validarContrasena(l, v), oculto: true),
                campo(_repetir, l.repetirContrasena,
                    (v) => v == _contrasena.text ? null : l.contrasenasDistintas,
                    oculto: true),
                ErrorFormulario(estado: estado),
                FilledButton(
                  onPressed: estado.isLoading || !_correoPermitido ? null : _registrar,
                  child: Text(l.registrarme),
                ),
                const SizedBox(height: 8),
                Text(l.registroNota,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: context.textoSecundario)),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(l.conCuenta, style: TextStyle(color: context.textoSecundario)),
                    TextButton(onPressed: () => context.pop(), child: Text(l.iniciaSesion)),
                  ],
                ),
              ],
            ),
          ),
        ),
      )),
    );
  }
}
