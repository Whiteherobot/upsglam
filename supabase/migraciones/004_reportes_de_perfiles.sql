-- La app permite reportar una publicación o un perfil: cada reporte apunta a una de las dos cosas.
alter table reportes add column if not exists usuario_reportado_id uuid references perfiles (id) on delete cascade;
alter table reportes alter column publicacion_id drop not null;

do $$
begin
  if not exists (select 1 from pg_constraint where conname = 'reportes_un_solo_destino') then
    alter table reportes add constraint reportes_un_solo_destino
      check (num_nonnulls(publicacion_id, usuario_reportado_id) = 1);
  end if;
end $$;

create index if not exists idx_reportes_reportado on reportes (usuario_reportado_id);
