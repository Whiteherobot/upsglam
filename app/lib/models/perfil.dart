class Perfil {
  const Perfil({
    required this.id,
    required this.usuario,
    required this.nombre,
    this.bio = '',
    this.avatarUrl,
    this.publicaciones = 0,
    this.bloqueado = false,
  });

  final String id;
  final String usuario;
  final String nombre;
  final String bio;
  final String? avatarUrl;
  final int publicaciones;

  /// Yo bloqueé a este usuario (no veo sus publicaciones).
  final bool bloqueado;

  Perfil copyWith({String? usuario, String? nombre, String? bio, String? avatarUrl,
          int? publicaciones, bool? bloqueado}) =>
      Perfil(
        id: id,
        usuario: usuario ?? this.usuario,
        nombre: nombre ?? this.nombre,
        bio: bio ?? this.bio,
        avatarUrl: avatarUrl ?? this.avatarUrl,
        publicaciones: publicaciones ?? this.publicaciones,
        bloqueado: bloqueado ?? this.bloqueado,
      );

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
        bloqueado: j['bloqueado'] as bool? ?? false,
      );
}
