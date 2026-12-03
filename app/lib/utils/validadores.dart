import '../l10n/generado/app_localizations.dart';

final _correo = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

String? validarObligatorio(AppLocalizations l, String? v) =>
    (v == null || v.trim().isEmpty) ? l.campoObligatorio : null;

String? validarCorreo(AppLocalizations l, String? v) =>
    validarObligatorio(l, v) ?? (_correo.hasMatch(v!.trim()) ? null : l.correoNoValido);

/// Igual que el check de `perfiles.usuario`: 3 a 30 de a-z, 0-9, _ y punto.
final _usuario = RegExp(r'^[a-z0-9_.]{3,30}$');

String? validarUsuario(AppLocalizations l, String? v) =>
    validarObligatorio(l, v) ?? (_usuario.hasMatch(v!.trim()) ? null : l.usuarioNoValido);

String? validarContrasena(AppLocalizations l, String? v) =>
    validarObligatorio(l, v) ?? (v!.length < 8 ? l.contrasenaCorta : null);
