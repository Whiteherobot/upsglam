# Backend WebFlux de UPSGlam

Spring Boot 4.2 + WebFlux (Java 21). Coordina la app, Supabase (Auth, Postgres y Storage) y el servicio GPU.
Ninguna llamada bloquea hilos: Postgres con R2DBC, y el GPU y Storage con WebClient.
Endpoints, errores y explicación de la concurrencia: [API.md](API.md).

```text
App Flutter ──> Backend (este, :8080) ──> servicio-gpu:8000 (FastAPI + PyCUDA)
                      └──> Supabase en la nube: Auth (JWT), Postgres y Storage
```

## Requisitos

| Herramienta | Versión |
|---|---|
| Java | Temurin 21 (LTS) |
| Maven | solo el wrapper: `./mvnw` (no instalar Maven aparte) |
| Docker + NVIDIA Container Toolkit | solo para correr con el compose |

## Configuración

```bash
cp .env.example .env     # el .env no se sube a git
```

Completar `SUPABASE_CLAVE_SERVICIO` y `DB_CLAVE` (se piden a Jordy por privado). Las demás variables ya
traen los datos del proyecto Supabase (ver [../supabase/README.md](../supabase/README.md)). El backend lee
`backend/.env` al arrancar; no hace falta exportar variables.

## Correrlo

**Con Docker Compose** (backend + servicio GPU), desde la raíz del repo:

```bash
cp .env.example .env && cp backend/.env.example backend/.env   # completar backend/.env
docker compose up --build
curl http://localhost:8080/api/salud
```

**Sin Docker**: levantar antes el servicio GPU (ver el README de la raíz) y:

```bash
cd backend
./mvnw spring-boot:run     # GPU_URL=http://localhost:8000 en el .env
```

## Pruebas

```bash
./mvnw test     # no necesitan GPU ni base de datos
```

Para probar a mano sin la app: [peticiones.http](peticiones.http) (extensión REST Client de VS Code). El JWT
se obtiene iniciando sesión en Supabase Auth:

```bash
curl -s "$SUPABASE_URL/auth/v1/token?grant_type=password" -H "apikey: <clave publicable>" \
  -H 'Content-Type: application/json' -d '{"email":"tu@correo","password":"tu-clave"}' | jq -r .access_token
```

## Estructura

```text
src/main/java/ec/edu/ups/upsglam/
  config/         propiedades, WebClients (gpu, storage, auth) y seguridad (JWT)
  controladores/  rutas REST, una clase por tema
  servicios/      lógica: GPU, Storage, Auth, procesamientos, publicaciones, perfil, moderación, cuenta
  repositorios/   SQL directo con R2DBC
  modelos/        records que se devuelven como JSON (snake_case)
  errores/        ErrorApi y el manejador que devuelve {error, mensaje}
```
