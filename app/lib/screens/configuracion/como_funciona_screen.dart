import 'package:flutter/material.dart';

import '../../l10n/generado/app_localizations.dart';
import '../../utils/constants/app_colores.dart';
import '../../utils/pantalla.dart';

class ComoFuncionaScreen extends StatelessWidget {
  const ComoFuncionaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final color = Theme.of(context).colorScheme;
    final pasos = [
      (Icons.cloud_upload_outlined, l.comoFuncionaPasoFoto),
      (Icons.grid_4x4, l.comoFuncionaPasoGpu),
      (Icons.phone_iphone, l.comoFuncionaPasoRegreso),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(l.comoFunciona)),
      body: Centrado(
        child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          for (var i = 0; i < pasos.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    backgroundColor: color.primaryContainer,
                    foregroundColor: Theme.of(context).brightness == Brightness.dark
                        ? color.onSurface
                        : AppColores.azul,
                    child: Icon(pasos[i].$1),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${i + 1}.',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(pasos[i].$2),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.hourglass_top, color: AppColores.oro),
                  const SizedBox(width: 12),
                  Expanded(child: Text(l.comoFuncionaCola)),
                ],
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }
}
