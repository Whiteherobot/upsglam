-- 011: historias destacadas, como Instagram. Quedan fijas en el perfil aunque la historia
-- haya vencido (las historias no se borran al vencer, solo dejan de listarse).
-- La app escribe por WebFlux; por la API de Supabase solo se leen (para Realtime).
-- Se puede volver a correr.
create table if not exists destacadas (
  id uuid primary key default gen_random_uuid(),
  usuario_id uuid not null references perfiles (id) on delete cascade,
  titulo text not null check (char_length(titulo) between 1 and 30),
  creada timestamptz not null default now()
);

create table if not exists destacadas_historias (
  destacada_id uuid not null references destacadas (id) on delete cascade,
  historia_id uuid not null references historias (id) on delete cascade,
  orden int not null default 0,
  primary key (destacada_id, historia_id)
);

create index if not exists idx_destacadas_usuario on destacadas (usuario_id, creada);

alter table destacadas enable row level security;
alter table destacadas_historias enable row level security;

drop policy if exists destacadas_ver on destacadas;
create policy destacadas_ver on destacadas for select to authenticated using (true);
drop policy if exists destacadas_historias_ver on destacadas_historias;
create policy destacadas_historias_ver on destacadas_historias for select to authenticated using (true);

revoke insert, update, delete, truncate on destacadas, destacadas_historias from anon, authenticated;

do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    begin
      alter publication supabase_realtime add table destacadas;
    exception when duplicate_object then null;
    end;
  end if;
end $$;
