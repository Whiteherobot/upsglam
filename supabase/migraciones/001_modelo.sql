-- Modelo de UPSGlam. Las contraseñas y la sesión son de Supabase Auth (auth.users).
-- Se puede volver a correr: todo usa "if not exists" o "on conflict".

create table if not exists perfiles (
  id uuid primary key references auth.users (id) on delete cascade,
  usuario text not null unique check (usuario ~ '^[a-z0-9_.]{3,30}$'),
  nombre text not null default '',
  bio text not null default '' check (char_length(bio) <= 200),
  avatar_url text,
  creado timestamptz not null default now()
);

create table if not exists filtros (
  clave text primary key,
  nombre text not null,
  descripcion text not null default '',
  niveles text[] not null default '{bajo,medio,alto}'
);

insert into filtros (clave, nombre, descripcion) values
  ('media',      'Suave',      'Promedio k x k por canal; suaviza.'),
  ('nitidez',    'Nítido',     'Refuerza el píxel central frente a sus 4 vecinos.'),
  ('laplaciano', 'Contornos',  'Laplaciano 3x3 de la luminancia, en valor absoluto.'),
  ('sobel',      'Bordes',     'Magnitud del gradiente de Sobel 3x3.'),
  ('relieve',    'Relieve',    'Emboss 3x3 en diagonal sobre el color.'),
  ('ups',        'Efecto UPS', 'Duotono azul/amarillo UPS, viñeta y sello UPS compuestos en la GPU.')
on conflict (clave) do nothing;

-- Historial: una fila por foto procesada. Publicar o borrar la publicación no la toca.
create table if not exists procesamientos (
  id uuid primary key default gen_random_uuid(),
  usuario_id uuid not null references perfiles (id) on delete cascade,
  filtro text not null references filtros (clave),
  nivel text not null check (nivel in ('bajo', 'medio', 'alto')),
  estado text not null check (estado in ('en_cola', 'procesando', 'completada', 'fallida')),
  ancho int,
  alto int,
  ruta_original text,   -- ruta dentro del bucket "originales"
  ruta_resultado text,  -- ruta dentro del bucket "resultados"
  error text,
  creado timestamptz not null default now()
);

-- Métricas del servicio GPU. Si el procesamiento falla antes del kernel no hay fila (en la API es null).
create table if not exists metricas (
  procesamiento_id uuid primary key references procesamientos (id) on delete cascade,
  bloque_x int not null,
  bloque_y int not null,
  grid_x int not null,
  grid_y int not null,
  hilos_por_bloque int not null,
  hilos_totales int not null,
  pixeles int not null,
  h2d_ms double precision,
  kernel_ms double precision,
  d2h_ms double precision,
  gpu_total_ms double precision,
  servicio_ms double precision
);

create table if not exists publicaciones (
  id uuid primary key default gen_random_uuid(),
  usuario_id uuid not null references perfiles (id) on delete cascade,
  procesamiento_id uuid not null unique references procesamientos (id),
  descripcion text not null default '' check (char_length(descripcion) <= 500),
  creada timestamptz not null default now()
);

create table if not exists comentarios (
  id uuid primary key default gen_random_uuid(),
  publicacion_id uuid not null references publicaciones (id) on delete cascade,
  usuario_id uuid not null references perfiles (id) on delete cascade,
  texto text not null check (char_length(texto) between 1 and 300),
  creado timestamptz not null default now()
);

create table if not exists likes (
  usuario_id uuid not null references perfiles (id) on delete cascade,
  publicacion_id uuid not null references publicaciones (id) on delete cascade,
  creado timestamptz not null default now(),
  primary key (usuario_id, publicacion_id)
);

create table if not exists reportes (
  id uuid primary key default gen_random_uuid(),
  usuario_id uuid not null references perfiles (id) on delete cascade,
  publicacion_id uuid not null references publicaciones (id) on delete cascade,
  motivo text not null check (char_length(motivo) between 1 and 300),
  creado timestamptz not null default now()
);

create table if not exists bloqueos (
  bloqueador_id uuid not null references perfiles (id) on delete cascade,
  bloqueado_id uuid not null references perfiles (id) on delete cascade,
  creado timestamptz not null default now(),
  primary key (bloqueador_id, bloqueado_id),
  check (bloqueador_id <> bloqueado_id)
);

create index if not exists idx_procesamientos_usuario on procesamientos (usuario_id, creado desc);
create index if not exists idx_publicaciones_creada on publicaciones (creada desc);
create index if not exists idx_publicaciones_usuario on publicaciones (usuario_id);
create index if not exists idx_comentarios_publicacion on comentarios (publicacion_id, creado);
create index if not exists idx_likes_publicacion on likes (publicacion_id);
create index if not exists idx_comentarios_usuario on comentarios (usuario_id);
create index if not exists idx_reportes_publicacion on reportes (publicacion_id);
create index if not exists idx_reportes_usuario on reportes (usuario_id);
create index if not exists idx_bloqueos_bloqueado on bloqueos (bloqueado_id);

-- La app se registra con data {nombre, usuario}: este trigger crea el perfil al crearse el usuario.
create or replace function crear_perfil() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  base text;
  candidato text;
  n int := 0;
begin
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

drop trigger if exists al_crear_usuario on auth.users;
create trigger al_crear_usuario after insert on auth.users
  for each row execute function crear_perfil();
