import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../controllers/auth_controller.dart';
import '../../l10n/generado/app_localizations.dart';
import '../../routes/app_routes.dart';
import '../../utils/constants/app_colores.dart';
import '../../utils/validadores.dart';
import '../../widgets/common/aviso_datos_falsos.dart';
import '../../widgets/common/logo_upsglam.dart';
import 'error_formulario.dart';
import '../../utils/pantalla.dart';

class InicioSesionScreen extends ConsumerStatefulWidget {
  const InicioSesionScreen({super.key});

  @override
  ConsumerState<InicioSesionScreen> createState() => _InicioSesionScreenState();
}

class _InicioSesionScreenState extends ConsumerState<InicioSesionScreen> {
  final _form = GlobalKey<FormState>();
  final _correo = TextEditingController();
  final _contrasena = TextEditingController();

  @override
  void dispose() {
    _correo.dispose();
    _contrasena.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    await ref.read(authControllerProvider.notifier).iniciarSesion(_correo.text, _contrasena.text);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final estado = ref.watch(authControllerProvider);
    return Scaffold(
      body: Centrado(child: SafeArea(
        child: Column(
          children: [
            const AvisoDatosFalsos(),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Form(
                      key: _form,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Center(child: LogoUpsglam(tamano: 40)),
                          const SizedBox(height: 8),
                          Text(l.iniciarSesionTitulo,
                              textAlign: TextAlign.center,
                              style: TextStyle(color: context.textoSecundario)),
                          const SizedBox(height: 32),
                          TextFormField(
                            controller: _correo,
                            decoration: InputDecoration(labelText: l.correo),
                            keyboardType: TextInputType.emailAddress,
                            autofillHints: const [AutofillHints.email],
                            textInputAction: TextInputAction.next,
                            validator: (v) => validarCorreo(l, v),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _contrasena,
                            decoration: InputDecoration(labelText: l.contrasena),
                            obscureText: true,
                            autofillHints: const [AutofillHints.password],
                            onFieldSubmitted: (_) => _entrar(),
                            validator: (v) => validarObligatorio(l, v),
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () => context.push(AppRoutes.recuperar),
                              child: Text(l.olvideContrasena),
                            ),
                          ),
                          ErrorFormulario(estado: estado),
                          const SizedBox(height: 8),
                          FilledButton(
                            onPressed: estado.isLoading ? null : _entrar,
                            child: estado.isLoading
                                ? const SizedBox.square(
                                    dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                                : Text(l.entrar),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              // Wrap: con letra grande o pantalla angosta baja de línea en vez de desbordarse.
              child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(l.sinCuenta, style: TextStyle(color: context.textoSecundario)),
                  TextButton(
                    onPressed: () => context.push(AppRoutes.registro),
                    child: Text(l.registrate, style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
          ],
        ),
      )),
    );
  }
}
