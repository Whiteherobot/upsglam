import 'package:flutter/material.dart';

import '../../l10n/generado/app_localizations.dart';
import '../../utils/constants/app_colores.dart';

class OpcionHoja {
  const OpcionHoja(this.texto, this.alTocar, {this.peligro = false});
  final String texto;
  final VoidCallback alTocar;
  final bool peligro;
}

/// Hoja inferior de opciones al estilo Instagram (los "…" de una publicación o perfil).
Future<void> mostrarOpciones(BuildContext context, List<OpcionHoja> opciones) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (hoja) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final o in opciones)
              ListTile(
                title: Text(o.texto,
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: o.peligro ? FontWeight.w600 : FontWeight.w500,
                        color: o.peligro
                            ? AppColores.error
                            : Theme.of(hoja).colorScheme.onSurface)),
                onTap: () {
                  Navigator.pop(hoja);
                  o.alTocar();
                },
              ),
            const Divider(height: 1),
            ListTile(
              title: Text(AppLocalizations.of(hoja).cancelar,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: hoja.textoSecundario)),
              onTap: () => Navigator.pop(hoja),
            ),
          ],
        ),
      ),
    );

/// Confirmación en hoja inferior; devuelve true si acepta.
Future<bool> confirmar(BuildContext context,
        {required String titulo,
        required String texto,
        required String aceptar,
        bool peligro = true}) async =>
    await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (hoja) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              Text(titulo, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              Text(texto,
                  style: TextStyle(color: hoja.textoSecundario, height: 1.5)),
              const SizedBox(height: 4),
              FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: peligro ? AppColores.error : AppColores.azul,
                    foregroundColor: Colors.white),
                onPressed: () => Navigator.pop(hoja, true),
                child: Text(aceptar),
              ),
              TextButton(
                onPressed: () => Navigator.pop(hoja, false),
                child: Text(AppLocalizations.of(hoja).cancelar,
                    style: TextStyle(color: hoja.textoSecundario)),
              ),
            ],
          ),
        ),
      ),
    ) ??
    false;

/// Aviso corto abajo (SnackBar) con el estilo de la app.
void avisar(BuildContext context, String texto) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(texto), behavior: SnackBarBehavior.floating));
}
