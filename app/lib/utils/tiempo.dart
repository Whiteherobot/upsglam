import 'package:intl/intl.dart';

import '../l10n/generado/app_localizations.dart';

/// "Ahora", "Hace 5 min", "Hace 3 h", "Hace 2 d" y, pasada una semana, la fecha.
String haceCuanto(AppLocalizations l, DateTime fecha, {DateTime? ahora}) {
  final d = (ahora ?? DateTime.now()).difference(fecha);
  if (d.inMinutes < 1) return l.haceAhora;
  if (d.inHours < 1) return l.haceMin(d.inMinutes);
  if (d.inDays < 1) return l.haceH(d.inHours);
  if (d.inDays < 7) return l.haceD(d.inDays);
  return DateFormat('d MMM yyyy', 'es').format(fecha);
}

/// Versión corta para comentarios y actividad: "ahora", "5 min", "3 h", "2 d", "4 sem".
String haceCorto(AppLocalizations l, DateTime fecha, {DateTime? ahora}) {
  final d = (ahora ?? DateTime.now()).difference(fecha);
  if (d.inMinutes < 1) return l.cortoAhora;
  if (d.inHours < 1) return l.cortoMin(d.inMinutes);
  if (d.inDays < 1) return l.cortoH(d.inHours);
  if (d.inDays < 7) return l.cortoD(d.inDays);
  return l.cortoSem(d.inDays ~/ 7);
}

/// 2088960 → "2 088 960", como en la maqueta.
String conEspacios(int n) => NumberFormat('#,###', 'en').format(n).replaceAll(',', ' ');

/// 3.4219 → "3,42 ms"; null → "no disponible" (la guía lo pide así si falla antes del kernel).
String ms(AppLocalizations l, double? v) =>
    v == null ? l.noDisponible : '${v.toStringAsFixed(2).replaceAll('.', ',')} ms';
