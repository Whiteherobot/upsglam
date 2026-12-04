import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../l10n/generado/app_localizations.dart';
import '../../utils/constants/app_colores.dart';

/// Franja que recuerda que no hay backend: evita confundir datos falsos con reales en la demo.
class AvisoDatosFalsos extends StatelessWidget {
  const AvisoDatosFalsos({super.key});

  @override
  Widget build(BuildContext context) {
    if (!AppConfig.usarDatosFalsos) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      color: const Color(0xFFFEF3C7),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Text(AppLocalizations.of(context).modoDatosFalsos,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColores.aviso)),
    );
  }
}
