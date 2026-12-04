-- Comunidad UPS verificada. Se puede volver a correr sin duplicar datos ni triggers.

create table if not exists dominios_permitidos (
  dominio text primary key
);
comment on table dominios_permitidos is 'Estudiantes: est.ups.edu.ec. Docentes y personal: ups.edu.ec.';
insert into dominios_permitidos (dominio) values ('est.ups.edu.ec'), ('ups.edu.ec')
on conflict (dominio) do nothing;

create table if not exists correos_permitidos (
  correo text primary key
);
comment on table correos_permitidos is 'Cuentas de prueba autorizadas para la demo.';

alter table dominios_permitidos enable row level security;
alter table correos_permitidos enable row level security;
revoke all on dominios_permitidos, correos_permitidos from public, anon, authenticated;
grant all on dominios_permitidos, correos_permitidos to service_role;

create table if not exists carreras (
  clave text primary key,
  nombre text not null
);
comment on table carreras is 'Carreras de grado de la UPS según su oferta académica, más las que aún tienen estudiantes.';
insert into carreras (clave, nombre) values
  ('administracion_empresas', 'Administración de Empresas'),
  ('agropecuaria', 'Agropecuaria'),
  ('alimentos', 'Alimentos'),
  ('antropologia', 'Antropología'),
  ('arquitectura', 'Arquitectura'),
  ('biomedicina', 'Biomedicina'),
  ('bioquimica_farmacia', 'Bioquímica y Farmacia'),
  ('biotecnologia', 'Biotecnología'),
  ('ciencia_datos', 'Ciencia de Datos'),
  ('ciencias_politicas', 'Ciencias Políticas'),
  ('comercio_exterior', 'Comercio Exterior'),
  ('computacion', 'Computación'),
  ('comunicacion', 'Comunicación'),
  ('contabilidad_auditoria', 'Contabilidad y Auditoría'),
  ('derecho', 'Derecho'),
  ('diseno_multimedia', 'Diseño Multimedia'),
  ('economia', 'Economía'),
  ('educacion', 'Educación'),
  ('educacion_basica', 'Educación Básica'),
  ('educacion_inicial', 'Educación Inicial'),
  ('educacion_intercultural_bilingue', 'Educación Intercultural Bilingüe'),
  ('electricidad', 'Electricidad'),
  ('electronica_automatizacion', 'Electrónica y Automatización'),
  ('enfermeria', 'Enfermería'),
  ('finanzas', 'Finanzas'),
  ('fisioterapia', 'Fisioterapia'),
  ('gestion_ambiental', 'Gestión Ambiental'),
  ('gestion_desarrollo_local', 'Gestión del Desarrollo Local'),
  ('ingenieria_ambiental', 'Ingeniería Ambiental'),
  ('ingenieria_automotriz', 'Ingeniería Automotriz'),
  ('ingenieria_civil', 'Ingeniería Civil'),
  ('ingenieria_produccion', 'Ingeniería de la Producción'),
  ('redes_ciberseguridad', 'Ingeniería en Redes Inteligentes y Ciberseguridad'),
  ('ingenieria_industrial', 'Ingeniería Industrial'),
  ('marketing', 'Marketing e Inteligencia de Mercados'),
  ('mecanica', 'Mecánica'),
  ('mecatronica', 'Mecatrónica'),
  ('medicina_veterinaria', 'Medicina Veterinaria'),
  ('negocios_digitales', 'Negocios Digitales'),
  ('odontologia', 'Odontología'),
  ('pedagogia_actividad_fisica', 'Pedagogía de la Actividad Física y Deporte'),
  ('psicologia', 'Psicología'),
  ('psicologia_clinica', 'Psicología Clínica'),
  ('seguridad_informacion', 'Seguridad de la Información'),
  ('software', 'Software'),
  ('telecomunicaciones', 'Telecomunicaciones'),
  ('teologia', 'Teología'),
  ('trabajo_social', 'Trabajo Social')
on conflict (clave) do nothing;
alter table carreras enable row level security;
drop policy if exists carreras_lectura_publica on carreras;
create policy carreras_lectura_publica on carreras for select to anon, authenticated using (true);
grant select on carreras to anon, authenticated;

alter table perfiles add column if not exists carrera text references carreras (clave);
alter table perfiles add column if not exists sede text
  check (sede in ('cuenca', 'quito', 'guayaquil'));

-- El registro es directo con Supabase Auth; la validación debe ocurrir antes de crear el perfil.
create or replace function crear_perfil() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  base text;
  candidato text;
  n int := 0;
begin
  if not exists (
    select 1 from dominios_permitidos
    where dominio = split_part(lower(new.email), '@', 2)
  ) and not exists (
    select 1 from correos_permitidos where correo = lower(new.email)
  ) then
    raise exception 'correo_no_institucional';
  end if;

  -- Deja solo minúsculas, números, _ y . (lo que pide el check) y completa con ceros si queda corto.
  base := regexp_replace(
            lower(coalesce(new.raw_user_meta_data ->> 'usuario', split_part(coalesce(new.email, ''), '@', 1))),
            '[^a-z0-9_.]', '', 'g');
  base := left(base, 26);
  if length(base) < 3 then
    base := rpad(base, 3, '0');
  end if;
  candidato := base;
  -- Si el usuario ya existe se le agrega un número, así el registro nunca falla por esto.
  while exists (select 1 from perfiles where usuario = candidato) loop
    n := n + 1;
    candidato := base || n;
  end loop;
  insert into perfiles (id, usuario, nombre)
  values (new.id, candidato, coalesce(new.raw_user_meta_data ->> 'nombre', ''));
  return new;
end $$;
