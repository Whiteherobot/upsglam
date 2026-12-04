import 'package:flutter/material.dart';

import '../../models/perfil.dart';
import '../../utils/constants/app_colores.dart';
import 'imagen_red.dart';

/// Foto de perfil redonda; sin foto, iniciales en oro sobre azul (como la maqueta).
class AvatarUsuario extends StatelessWidget {
  const AvatarUsuario(this.perfil, {super.key, this.radio = 16, this.anillo = false});

  final Perfil perfil;
  final double radio;

  /// Aro dorado tipo "historia" de Instagram, para el perfil.
  final bool anillo;

  @override
  Widget build(BuildContext context) {
    final url = perfil.avatarUrl;
    Widget c = ClipOval(
      child: SizedBox.square(
        dimension: radio * 2,
        child: url != null && url.isNotEmpty
            ? ImagenRed(url)
            : ColoredBox(
                color: AppColores.azul,
                child: Center(
                  child: Text(perfil.iniciales,
                      style: TextStyle(
                          color: AppColores.oro, fontWeight: FontWeight.w700, fontSize: radio * 0.75)),
                ),
              ),
      ),
    );
    if (anillo) {
      c = Container(
        padding: const EdgeInsets.all(3),
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(colors: [AppColores.oro, AppColores.azul]),
        ),
        child: Container(
          padding: const EdgeInsets.all(2),
          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
          child: c,
        ),
      );
    }
    return Semantics(label: 'Foto de ${perfil.usuario}', child: c);
  }
}
