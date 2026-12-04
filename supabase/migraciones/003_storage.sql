-- Buckets. Convención de rutas: <usuario_id>/<id>.jpg
-- originales: privado (solo el dueño). resultados y avatares: lectura pública por URL con id
-- imposible de adivinar (así el feed carga las fotos sin cabeceras); escribe solo el backend o el dueño.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values
  ('originales', 'originales', false, 15728640, null),
  ('resultados', 'resultados', true, 15728640, array['image/jpeg']),
  ('avatares', 'avatares', true, 2097152, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update
  set file_size_limit = excluded.file_size_limit, allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists originales_dueno on storage.objects;
create policy originales_dueno on storage.objects for select to authenticated
  using (bucket_id = 'originales' and (storage.foldername(name))[1] = (select auth.uid())::text);

drop policy if exists avatares_dueno_subir on storage.objects;
create policy avatares_dueno_subir on storage.objects for insert to authenticated
  with check (bucket_id = 'avatares' and (storage.foldername(name))[1] = (select auth.uid())::text);
drop policy if exists avatares_dueno_cambiar on storage.objects;
create policy avatares_dueno_cambiar on storage.objects for update to authenticated
  using (bucket_id = 'avatares' and (storage.foldername(name))[1] = (select auth.uid())::text);
drop policy if exists avatares_dueno_borrar on storage.objects;
create policy avatares_dueno_borrar on storage.objects for delete to authenticated
  using (bucket_id = 'avatares' and (storage.foldername(name))[1] = (select auth.uid())::text);
