class Carrera {
  const Carrera({required this.clave, required this.nombre});

  final String clave;
  final String nombre;

  factory Carrera.fromJson(Map<String, dynamic> json) => Carrera(
        clave: json['clave'] as String,
        nombre: json['nombre'] as String,
      );
}
