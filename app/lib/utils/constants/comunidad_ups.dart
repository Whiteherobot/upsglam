import '../../l10n/generado/app_localizations.dart';
import '../../models/carrera.dart';

const dominiosPermitidosUps = ['est.ups.edu.ec', 'ups.edu.ec'];

bool correoInstitucionalUpsValido(String correo) {
  final partes = correo.trim().toLowerCase().split('@');
  return partes.length == 2 && dominiosPermitidosUps.contains(partes.last);
}

const carrerasUps = [
  Carrera(clave: 'administracion_empresas', nombre: 'Administración de Empresas'),
  Carrera(clave: 'agropecuaria', nombre: 'Agropecuaria'),
  Carrera(clave: 'alimentos', nombre: 'Alimentos'),
  Carrera(clave: 'antropologia', nombre: 'Antropología'),
  Carrera(clave: 'arquitectura', nombre: 'Arquitectura'),
  Carrera(clave: 'biomedicina', nombre: 'Biomedicina'),
  Carrera(clave: 'bioquimica_farmacia', nombre: 'Bioquímica y Farmacia'),
  Carrera(clave: 'biotecnologia', nombre: 'Biotecnología'),
  Carrera(clave: 'ciencia_datos', nombre: 'Ciencia de Datos'),
  Carrera(clave: 'ciencias_politicas', nombre: 'Ciencias Políticas'),
  Carrera(clave: 'comercio_exterior', nombre: 'Comercio Exterior'),
  Carrera(clave: 'computacion', nombre: 'Computación'),
  Carrera(clave: 'comunicacion', nombre: 'Comunicación'),
  Carrera(clave: 'contabilidad_auditoria', nombre: 'Contabilidad y Auditoría'),
  Carrera(clave: 'derecho', nombre: 'Derecho'),
  Carrera(clave: 'diseno_multimedia', nombre: 'Diseño Multimedia'),
  Carrera(clave: 'economia', nombre: 'Economía'),
  Carrera(clave: 'educacion', nombre: 'Educación'),
  Carrera(clave: 'educacion_basica', nombre: 'Educación Básica'),
  Carrera(clave: 'educacion_inicial', nombre: 'Educación Inicial'),
  Carrera(clave: 'educacion_intercultural_bilingue', nombre: 'Educación Intercultural Bilingüe'),
  Carrera(clave: 'electricidad', nombre: 'Electricidad'),
  Carrera(clave: 'electronica_automatizacion', nombre: 'Electrónica y Automatización'),
  Carrera(clave: 'enfermeria', nombre: 'Enfermería'),
  Carrera(clave: 'finanzas', nombre: 'Finanzas'),
  Carrera(clave: 'fisioterapia', nombre: 'Fisioterapia'),
  Carrera(clave: 'gestion_ambiental', nombre: 'Gestión Ambiental'),
  Carrera(clave: 'gestion_desarrollo_local', nombre: 'Gestión del Desarrollo Local'),
  Carrera(clave: 'ingenieria_ambiental', nombre: 'Ingeniería Ambiental'),
  Carrera(clave: 'ingenieria_automotriz', nombre: 'Ingeniería Automotriz'),
  Carrera(clave: 'ingenieria_civil', nombre: 'Ingeniería Civil'),
  Carrera(clave: 'ingenieria_produccion', nombre: 'Ingeniería de la Producción'),
  Carrera(clave: 'redes_ciberseguridad', nombre: 'Ingeniería en Redes Inteligentes y Ciberseguridad'),
  Carrera(clave: 'ingenieria_industrial', nombre: 'Ingeniería Industrial'),
  Carrera(clave: 'marketing', nombre: 'Marketing e Inteligencia de Mercados'),
  Carrera(clave: 'mecanica', nombre: 'Mecánica'),
  Carrera(clave: 'mecatronica', nombre: 'Mecatrónica'),
  Carrera(clave: 'medicina_veterinaria', nombre: 'Medicina Veterinaria'),
  Carrera(clave: 'negocios_digitales', nombre: 'Negocios Digitales'),
  Carrera(clave: 'odontologia', nombre: 'Odontología'),
  Carrera(clave: 'pedagogia_actividad_fisica', nombre: 'Pedagogía de la Actividad Física y Deporte'),
  Carrera(clave: 'psicologia', nombre: 'Psicología'),
  Carrera(clave: 'psicologia_clinica', nombre: 'Psicología Clínica'),
  Carrera(clave: 'seguridad_informacion', nombre: 'Seguridad de la Información'),
  Carrera(clave: 'software', nombre: 'Software'),
  Carrera(clave: 'telecomunicaciones', nombre: 'Telecomunicaciones'),
  Carrera(clave: 'teologia', nombre: 'Teología'),
  Carrera(clave: 'trabajo_social', nombre: 'Trabajo Social'),
];

const sedesUps = ['cuenca', 'quito', 'guayaquil'];

String nombreSede(AppLocalizations l, String sede) => switch (sede) {
      'cuenca' => l.sedeCuenca,
      'quito' => l.sedeQuito,
      'guayaquil' => l.sedeGuayaquil,
      _ => sede,
    };
