import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_config.dart';
import '../../controllers/publicaciones_controller.dart';
import '../../l10n/generado/app_localizations.dart';
import '../../models/publicacion.dart';

/// Hoja para editar la descripción de una publicación mía.
Future<void> editarDescripcion(BuildContext context, WidgetRef ref, Publicacion p) async {
  final l = AppLocalizations.of(context);
  final texto = TextEditingController(text: p.descripcion);
  final guardar = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    builder: (hoja) => Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.viewInsetsOf(hoja).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Text(l.editarDescripcion,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          TextField(
            controller: texto,
            autofocus: true,
            maxLines: 4,
            minLines: 1,
            maxLength: AppConfig.maxDescripcion,
            decoration: InputDecoration(hintText: l.descripcionHint),
          ),
          FilledButton(onPressed: () => Navigator.pop(hoja, true), child: Text(l.guardar)),
        ],
      ),
    ),
  );
  if (guardar == true) await ref.read(accionesProvider).editarDescripcion(p, texto.text);
  texto.dispose();
}
