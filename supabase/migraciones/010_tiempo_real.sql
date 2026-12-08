-- 010: más tablas en Supabase Realtime para que la app se actualice sola
-- (publicaciones nuevas, historias y sus vistas, seguidores y cambios de perfil).
-- La app solo usa el aviso para volver a pedir los datos a WebFlux; RLS sigue decidiendo
-- qué filas puede ver cada usuario.
do $$
declare t text;
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    foreach t in array array['publicaciones', 'historias', 'historias_vistas', 'seguidores', 'perfiles'] loop
      begin
        execute format('alter publication supabase_realtime add table %I', t);
      exception when duplicate_object then null;
      end;
    end loop;
  end if;
end $$;
