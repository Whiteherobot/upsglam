# Supabase de UPSGlam

Organización **UPSGLAM** en Supabase, proyecto **upsglam** (plan Free, East US / Ohio, `us-east-2`).
Las migraciones se pueden volver a correr sin romper nada.

| Dato | Valor (no es secreto) |
|---|---|
| URL del proyecto | `https://dbqovtaowaiojylavuim.supabase.co` |
| Pooler (modo sesión, IPv4) | `aws-0-us-east-2.pooler.supabase.com:5432`, usuario `postgres.dbqovtaowaiojylavuim` |
| Clave publicable | Settings > API Keys (es segura de compartir; va en `app/config/dev.json`) |
| Contraseña de la base y clave secreta | Solo las tiene Jordy; no se suben al repo |

Los compañeros invitados a la organización pueden ver el panel; la contraseña de la base y la clave secreta
se piden a Jordy por privado.

| Archivo | Qué hace |
|---|---|
| `migraciones/001_modelo.sql` | Tablas, índices, filtros y el trigger que crea el perfil al registrarse |
| `migraciones/002_seguridad.sql` | RLS en todas las tablas y Realtime en `comentarios` y `likes` |
| `migraciones/003_storage.sql` | Buckets `originales` (privado), `resultados` y `avatares` y sus políticas |
| `migraciones/004_reportes_de_perfiles.sql` | Permite reportar perfiles además de publicaciones |
| `migraciones/005_filtros_creativos.sql` | Actualiza el catálogo a los 8 filtros actuales y retira filtros antiguos no referenciados |
| `migraciones/006_historias.sql` | Añade historias y sus vistas |
| `migraciones/007_comunidad.sql` | Verifica dominios de correo UPS y añade carreras y sedes a los perfiles |
| `migraciones/008_cerrar_escritura_directa.sql` | Deja la API REST de Supabase en solo lectura y valida también los cambios de correo |

## Aplicarlas

```bash
export PGPASSWORD="<contraseña de la base>"
export DATABASE_URL="host=aws-0-us-east-2.pooler.supabase.com port=5432 user=postgres.dbqovtaowaiojylavuim dbname=postgres sslmode=require"
./aplicar.sh
```

## Ajuste que se hace a mano en el panel

Authentication → Sign In / Providers → **Confirm email** desactivado (ya hecho), así el registro entra directo.

## Claves

Las claves reales no van al repo. El backend lee todo de variables de entorno (`backend/.env.example`);
a la app solo se le pasa `SUPABASE_URL` y la clave **publicable** (`app/config/dev.json`, que no se sube).
La clave de servicio (`SUPABASE_CLAVE_SERVICIO`) solo la usa el backend.
