class Perfil {
  const Perfil({
    required this.id,
    required this.usuario,
    required this.nombre,
    this.bio = '',
    this.avatarUrl,
    this.publicaciones = 0,
  });

  final String id;
  final String usuario;
  final String nombre;
  final String bio;
  final String? avatarUrl;
  final int publicaciones;

  /// Iniciales para el avatar sin foto ("Michael Lata" → "ML").
  String get iniciales {
    final partes = nombre.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    return partes.take(2).map((p) => p[0].toUpperCase()).join();
  }

  factory Perfil.fromJson(Map<String, dynamic> j) => Perfil(
        id: j['id'] as String,
        usuario: j['usuario'] as String,
        nombre: j['nombre'] as String? ?? '',
        bio: j['bio'] as String? ?? '',
        avatarUrl: j['avatar_url'] as String?,
        publicaciones: (j['publicaciones'] as num?)?.toInt() ?? 0,
      );
}
