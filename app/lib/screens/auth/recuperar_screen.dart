import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../controllers/auth_controller.dart';
import '../../l10n/generado/app_localizations.dart';
import '../../utils/constants/app_colores.dart';
import '../../utils/pantalla.dart';
import '../../utils/validadores.dart';
import 'error_formulario.dart';

class RecuperarScreen extends ConsumerStatefulWidget {
  const RecuperarScreen({super.key});

  @override
  ConsumerState<RecuperarScreen> createState() => _RecuperarScreenState();
}

class _RecuperarScreenState extends ConsumerState<RecuperarScreen> {
  final _form = GlobalKey<FormState>();
  final _correo = TextEditingController();
  bool _enviado = false;

  @override
  void dispose() {
    _correo.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (!_form.currentState!.validate()) return;
    final ok = await ref.read(authControllerProvider.notifier).recuperar(_correo.text);
    if (mounted) setState(() => _enviado = ok);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final estado = ref.watch(authControllerProvider);
    return Scaffold(
      appBar: AppBar(),
      body: Centrado(
        child: SafeArea(
          child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 8, 28, 24),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l.recuperarTitulo,
                    style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Theme.of(context).colorScheme.onSurface
                            : AppColores.azul)),
                const SizedBox(height: 6),
                Text(l.recuperarTexto, style: TextStyle(color: context.textoSecundario)),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _correo,
                  decoration: InputDecoration(labelText: l.correo),
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) => validarCorreo(l, v),
                ),
                const SizedBox(height: 16),
                ErrorFormulario(estado: estado),
                if (_enviado)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(l.enlaceEnviado,
                        style: const TextStyle(color: AppColores.exito, fontWeight: FontWeight.w600)),
                  ),
                FilledButton(
                  onPressed: estado.isLoading ? null : _enviar,
                  child: Text(l.enviarEnlace),
                ),
              ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
