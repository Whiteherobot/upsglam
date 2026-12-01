-- RLS: cada uno solo edita lo suyo. El backend escribe con su propia conexión y valida el dueño
-- en el código; estas políticas protegen lo que la app lee directo (Realtime) y es la segunda barrera.

alter table perfiles enable row level security;
alter table filtros enable row level security;
alter table procesamientos enable row level security;
alter table metricas enable row level security;
alter table publicaciones enable row level security;
alter table comentarios enable row level security;
alter table likes enable row level security;
alter table reportes enable row level security;
alter table bloqueos enable row level security;

drop policy if exists perfiles_ver on perfiles;
create policy perfiles_ver on perfiles for select to authenticated using (true);
drop policy if exists perfiles_editar on perfiles;
create policy perfiles_editar on perfiles for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

drop policy if exists filtros_ver on filtros;
create policy filtros_ver on filtros for select to authenticated using (true);

drop policy if exists procesamientos_propios on procesamientos;
create policy procesamientos_propios on procesamientos for select to authenticated
  using (usuario_id = (select auth.uid()));

drop policy if exists metricas_propias on metricas;
create policy metricas_propias on metricas for select to authenticated
  using (exists (select 1 from procesamientos p
                 where p.id = procesamiento_id and p.usuario_id = (select auth.uid())));

drop policy if exists publicaciones_ver on publicaciones;
create policy publicaciones_ver on publicaciones for select to authenticated using (true);
-- Publicar solo lo hace el backend (comprueba que el procesamiento sea tuyo); aquí solo editar y borrar lo propio.
drop policy if exists publicaciones_propias on publicaciones;
drop policy if exists publicaciones_editar on publicaciones;
create policy publicaciones_editar on publicaciones for update to authenticated
  using (usuario_id = (select auth.uid())) with check (usuario_id = (select auth.uid()));
drop policy if exists publicaciones_borrar on publicaciones;
create policy publicaciones_borrar on publicaciones for delete to authenticated
  using (usuario_id = (select auth.uid()));

drop policy if exists comentarios_ver on comentarios;
create policy comentarios_ver on comentarios for select to authenticated using (true);
drop policy if exists comentarios_propios on comentarios;
create policy comentarios_propios on comentarios for all to authenticated
  using (usuario_id = (select auth.uid())) with check (usuario_id = (select auth.uid()));

drop policy if exists likes_ver on likes;
create policy likes_ver on likes for select to authenticated using (true);
drop policy if exists likes_propios on likes;
create policy likes_propios on likes for all to authenticated
  using (usuario_id = (select auth.uid())) with check (usuario_id = (select auth.uid()));

drop policy if exists reportes_propios on reportes;
create policy reportes_propios on reportes for insert to authenticated
  with check (usuario_id = (select auth.uid()));

drop policy if exists bloqueos_propios on bloqueos;
create policy bloqueos_propios on bloqueos for all to authenticated
  using (bloqueador_id = (select auth.uid())) with check (bloqueador_id = (select auth.uid()));

-- Tiempo real: la app escucha INSERT/DELETE de comentarios y likes.
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    begin alter publication supabase_realtime add table comentarios; exception when duplicate_object then null; end;
    begin alter publication supabase_realtime add table likes; exception when duplicate_object then null; end;
  end if;
end $$;
-- DELETE con RLS necesita la fila completa para filtrar en Realtime.
alter table comentarios replica identity full;
alter table likes replica identity full;
