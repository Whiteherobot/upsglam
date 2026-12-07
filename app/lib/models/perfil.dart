class Perfil {
  const Perfil({
    required this.id,
    required this.usuario,
    required this.nombre,
    this.bio = '',
    this.avatarUrl,
    this.publicaciones = 0,
    this.carrera,
    this.carreraNombre,
    this.sede,
    this.bloqueado = false,
    this.seguidores = 0,
    this.seguidos = 0,
    this.loSigo = false,
  });

  final String id;
  final String usuario;
  final String nombre;
  final String bio;
  final String? avatarUrl;
  final int publicaciones;
  final String? carrera;
  final String? carreraNombre;
  final String? sede;

  /// Yo bloqueé a este usuario (no veo sus publicaciones).
  final bool bloqueado;
  final int seguidores;
  final int seguidos;
  final bool loSigo;

  Perfil copyWith({String? usuario, String? nombre, String? bio, String? avatarUrl,
          int? publicaciones, String? carrera, String? carreraNombre, String? sede,
          bool? bloqueado, int? seguidores, int? seguidos, bool? loSigo}) =>
      Perfil(
        id: id,
        usuario: usuario ?? this.usuario,
        nombre: nombre ?? this.nombre,
        bio: bio ?? this.bio,
        avatarUrl: avatarUrl ?? this.avatarUrl,
        publicaciones: publicaciones ?? this.publicaciones,
        carrera: carrera ?? this.carrera,
        carreraNombre: carreraNombre ?? this.carreraNombre,
        sede: sede ?? this.sede,
        bloqueado: bloqueado ?? this.bloqueado,
        seguidores: seguidores ?? this.seguidores,
        seguidos: seguidos ?? this.seguidos,
        loSigo: loSigo ?? this.loSigo,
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
        carrera: j['carrera'] as String?,
        carreraNombre: j['carrera_nombre'] as String?,
        sede: j['sede'] as String?,
        bloqueado: j['bloqueado'] as bool? ?? false,
        seguidores: (j['seguidores'] as num?)?.toInt() ?? 0,
        seguidos: (j['seguidos'] as num?)?.toInt() ?? 0,
        loSigo: j['lo_sigo'] as bool? ?? false,
      );
}
