create table if not exists seguidores (
  seguidor_id uuid not null references perfiles (id) on delete cascade,
  seguido_id uuid not null references perfiles (id) on delete cascade,
  creado timestamptz not null default now(),
  primary key (seguidor_id, seguido_id),
  check (seguidor_id <> seguido_id)
);

create index if not exists idx_seguidores_seguido on seguidores (seguido_id);

alter table seguidores enable row level security;

drop policy if exists seguidores_ver on seguidores;
create policy seguidores_ver on seguidores for select to authenticated using (true);

grant select on seguidores to authenticated;
revoke insert, update, delete, truncate on seguidores from anon, authenticated;
