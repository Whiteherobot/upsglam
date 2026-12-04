import '../../l10n/generado/app_localizations.dart';
import '../../models/carrera.dart';

const dominiosPermitidosUps = ['est.ups.edu.ec', 'ups.edu.ec'];

bool correoInstitucionalUpsValido(String correo) {
  final partes = correo.trim().toLowerCase().split('@');
  return partes.length == 2 && dominiosPermitidosUps.contains(partes.last);
}

const carrerasUps = [
  Carrera(clave: 'computacion', nombre: 'Computación'),
  Carrera(clave: 'electronica_automatizacion', nombre: 'Electrónica y Automatización'),
  Carrera(clave: 'telecomunicaciones', nombre: 'Telecomunicaciones'),
  Carrera(clave: 'electricidad', nombre: 'Electricidad'),
  Carrera(clave: 'mecanica', nombre: 'Mecánica'),
  Carrera(clave: 'mecanica_automotriz', nombre: 'Mecánica Automotriz'),
  Carrera(clave: 'ingenieria_civil', nombre: 'Ingeniería Civil'),
  Carrera(clave: 'ingenieria_industrial', nombre: 'Ingeniería Industrial'),
  Carrera(clave: 'biotecnologia', nombre: 'Biotecnología'),
  Carrera(clave: 'ingenieria_ambiental', nombre: 'Ingeniería Ambiental'),
  Carrera(clave: 'biomedicina', nombre: 'Biomedicina'),
  Carrera(clave: 'administracion_empresas', nombre: 'Administración de Empresas'),
  Carrera(clave: 'contabilidad_auditoria', nombre: 'Contabilidad y Auditoría'),
  Carrera(clave: 'economia', nombre: 'Economía'),
  Carrera(clave: 'comunicacion', nombre: 'Comunicación'),
  Carrera(clave: 'psicologia', nombre: 'Psicología'),
  Carrera(clave: 'educacion_basica', nombre: 'Educación Básica'),
  Carrera(clave: 'educacion_inicial', nombre: 'Educación Inicial'),
  Carrera(clave: 'pedagogia_actividad_fisica', nombre: 'Pedagogía de la Actividad Física'),
  Carrera(clave: 'teologia', nombre: 'Teología'),
  Carrera(clave: 'gestion_desarrollo_local', nombre: 'Gestión del Desarrollo Local'),
];

const sedesUps = ['cuenca', 'quito', 'guayaquil'];

String nombreSede(AppLocalizations l, String sede) => switch (sede) {
      'cuenca' => l.sedeCuenca,
      'quito' => l.sedeQuito,
      'guayaquil' => l.sedeGuayaquil,
      _ => sede,
    };
