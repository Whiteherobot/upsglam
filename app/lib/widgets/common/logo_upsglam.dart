import 'package:flutter/material.dart';

import '../../utils/constants/app_colores.dart';

/// "UPS" en azul y "Glam" en dorado de texto, como la cabecera de la maqueta.
class LogoUpsglam extends StatelessWidget {
  const LogoUpsglam({super.key, this.tamano = 26});
  final double tamano;

  @override
  Widget build(BuildContext context) {
    // En tema oscuro el azul UPS no se lee sobre el fondo: se usa blanco y el dorado claro.
    final oscuro = Theme.of(context).brightness == Brightness.dark;
    final estilo = TextStyle(fontSize: tamano, fontWeight: FontWeight.w700, letterSpacing: -0.5);
    return Semantics(
      label: 'UPSGlam',
      child: ExcludeSemantics(
        child: Text.rich(TextSpan(children: [
          TextSpan(text: 'UPS', style: estilo.copyWith(color: oscuro ? Colors.white : AppColores.azul)),
          TextSpan(text: 'Glam', style: estilo.copyWith(color: oscuro ? AppColores.oro : AppColores.oroTexto)),
        ])),
      ),
    );
  }
}
