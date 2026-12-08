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
