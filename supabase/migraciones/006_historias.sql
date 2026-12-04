create table if not exists historias (
  id uuid primary key default gen_random_uuid(),
  usuario_id uuid not null references perfiles (id) on delete cascade,
  procesamiento_id uuid not null references procesamientos (id) on delete cascade,
  creada timestamptz not null default now(),
  expira timestamptz not null default now() + interval '24 hours'
);

create table if not exists historias_vistas (
  historia_id uuid not null references historias (id) on delete cascade,
  usuario_id uuid not null references perfiles (id) on delete cascade,
  vista timestamptz not null default now(),
  primary key (historia_id, usuario_id)
);

create index if not exists idx_historias_expira on historias (expira);

alter table historias enable row level security;
alter table historias_vistas enable row level security;

drop policy if exists historias_vigentes on historias;
create policy historias_vigentes on historias for select to authenticated
  using (expira > now());
drop policy if exists historias_insertar_propias on historias;
create policy historias_insertar_propias on historias for insert to authenticated
  with check (usuario_id = (select auth.uid()));
drop policy if exists historias_borrar_propias on historias;
create policy historias_borrar_propias on historias for delete to authenticated
  using (usuario_id = (select auth.uid()));

drop policy if exists historias_vistas_ver on historias_vistas;
create policy historias_vistas_ver on historias_vistas for select to authenticated
  using (usuario_id = (select auth.uid())
    or exists (select 1 from historias h
               where h.id = historia_id and h.usuario_id = (select auth.uid())));
drop policy if exists historias_vistas_insertar_propias on historias_vistas;
create policy historias_vistas_insertar_propias on historias_vistas for insert to authenticated
  with check (usuario_id = (select auth.uid()));
