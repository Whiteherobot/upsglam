-- La app solo escribe a través del backend: por la API REST de Supabase queda solo lectura.
-- Así nadie apunta una publicación o historia a una foto ajena ni se salta los bloqueos.
-- Se puede volver a correr.
revoke insert, update, delete, truncate on all tables in schema public from anon, authenticated;

-- La validación de correo UPS también vale cuando alguien cambia su correo.
create or replace function validar_correo() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if not exists (
    select 1 from dominios_permitidos
    where dominio = split_part(lower(new.email), '@', 2)
  ) and not exists (
    select 1 from correos_permitidos where correo = lower(new.email)
  ) then
    raise exception 'correo_no_institucional';
  end if;
  return new;
end $$;

drop trigger if exists al_cambiar_correo on auth.users;
create trigger al_cambiar_correo before update of email on auth.users
  for each row when (new.email is distinct from old.email)
  execute function validar_correo();
