import 'package:flutter/material.dart';

import '../../utils/constants/app_colores.dart';

/// "UPS" en azul y "Glam" en dorado de texto, como la cabecera de la maqueta.
class LogoUpsglam extends StatelessWidget {
  const LogoUpsglam({super.key, this.tamano = 26});
  final double tamano;

  @override
  Widget build(BuildContext context) {
    final estilo = TextStyle(fontSize: tamano, fontWeight: FontWeight.w700, letterSpacing: -0.5);
    return Semantics(
      label: 'UPSGlam',
      child: ExcludeSemantics(
        child: Text.rich(TextSpan(children: [
          TextSpan(text: 'UPS', style: estilo.copyWith(color: AppColores.azul)),
          TextSpan(text: 'Glam', style: estilo.copyWith(color: AppColores.oroTexto)),
        ])),
      ),
    );
  }
}
