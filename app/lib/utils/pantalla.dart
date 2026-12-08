import 'package:flutter/material.dart';

bool esAncha(BuildContext c) => MediaQuery.sizeOf(c).width >= 700;

class Centrado extends StatelessWidget {
  const Centrado({super.key, this.maxAncho = 600, required this.child});

  final double maxAncho;
  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxAncho),
          child: child,
        ),
      );
}

/// Pantallas de edición con una foto cuadrada arriba y controles abajo.
/// En horizontal (tablet acostada) la foto va a la izquierda con el alto disponible y los
/// controles a la derecha, como Instagram; en vertical queda igual que siempre.
class DisposicionFoto extends StatelessWidget {
  const DisposicionFoto(
      {super.key, required this.foto, required this.controles, this.reservaControles = 0});

  final Widget foto;
  final List<Widget> controles;

  /// En vertical, alto mínimo que se deja a los controles: si no entra, la foto se achica
  /// (tablet vertical: la foto a todo el ancho medía casi todo el alto y desbordaba).
  final double reservaControles;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        if (c.maxWidth > c.maxHeight * 1.15) {
          return Row(
            children: [
              SizedBox.square(dimension: c.maxHeight, child: foto),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Column(children: controles),
                  ),
                ),
              ),
            ],
          );
        }
        final lado = (c.maxHeight - reservaControles).clamp(120.0, c.maxWidth);
        return Column(children: [
          if (lado < c.maxWidth) Center(child: SizedBox.square(dimension: lado, child: foto)) else foto,
          ...controles,
        ]);
      });
}
