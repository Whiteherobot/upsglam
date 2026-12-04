import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/generado/app_localizations.dart';
import '../../utils/constants/app_colores.dart';

/// Muestra el error del último envío (ErrorAuth trae el texto ya traducido).
class ErrorFormulario extends StatelessWidget {
  const ErrorFormulario({super.key, required this.estado});
  final AsyncValue<void> estado;

  @override
  Widget build(BuildContext context) {
    final error = estado.error;
    if (error == null || estado.isLoading) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFEE2E2),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$error'.contains('correo_no_institucional')
            ? AppLocalizations.of(context).correoUpsNoInstitucional
            : '$error',
        style: const TextStyle(color: AppColores.error, fontSize: 13),
      ),
    );
  }
}
