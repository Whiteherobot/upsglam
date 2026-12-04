import 'package:flutter/material.dart';

import '../../l10n/generado/app_localizations.dart';
import '../../models/perfil.dart';
import '../../utils/constants/app_colores.dart';
import '../../utils/constants/comunidad_ups.dart';

class InsigniaUps extends StatelessWidget {
  const InsigniaUps({super.key, required this.perfil, this.compacta = false});

  final Perfil perfil;
  final bool compacta;

  @override
  Widget build(BuildContext context) {
    final carrera = perfil.carreraNombre;
    final sede = perfil.sede == null
        ? null
        : nombreSede(AppLocalizations.of(context), perfil.sede!);
    if (carrera == null || sede == null) return const SizedBox.shrink();
    final texto = '$carrera · $sede';
    if (compacta) {
      return Text(texto,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 10, color: AppColores.textoSecundario));
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColores.oro.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(texto,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
              fontSize: 11, fontWeight: FontWeight.w600, color: AppColores.oroTexto)),
    );
  }
}
