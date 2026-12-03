/// Un filtro del servicio GPU. El nivel cambia el parámetro, no es otro filtro.
class Filtro {
  const Filtro({
    required this.clave,
    required this.nombre,
    this.descripcion = '',
    this.niveles = const ['bajo', 'medio', 'alto'],
  });

  final String clave;
  final String nombre;
  final String descripcion;
  final List<String> niveles;

  factory Filtro.fromJson(Map<String, dynamic> j) => Filtro(
        clave: j['clave'] as String,
        nombre: j['nombre'] as String,
        descripcion: j['descripcion'] as String? ?? '',
        niveles: (j['niveles'] as List?)?.cast<String>() ?? const ['bajo', 'medio', 'alto'],
      );
}
