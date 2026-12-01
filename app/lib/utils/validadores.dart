import '../l10n/generado/app_localizations.dart';

final _correo = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

String? validarObligatorio(AppLocalizations l, String? v) =>
    (v == null || v.trim().isEmpty) ? l.campoObligatorio : null;

String? validarCorreo(AppLocalizations l, String? v) =>
    validarObligatorio(l, v) ?? (_correo.hasMatch(v!.trim()) ? null : l.correoNoValido);

String? validarContrasena(AppLocalizations l, String? v) =>
    validarObligatorio(l, v) ?? (v!.length < 8 ? l.contrasenaCorta : null);
