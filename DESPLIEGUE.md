# Despliegue y reproducibilidad

Cómo se levanta UPSGlam, en qué equipo se midió, qué variables usa cada servicio y cómo es la base
de datos. El arranque rápido está en el [README](README.md#cómo-correrlo).

## Arquitectura de despliegue

```text
Celular Android (APK)
   │  HTTPS
   ▼
Túnel cloudflared (URL pública temporal, *.trycloudflare.com)
   │
   ▼  laptop de Michael, docker compose
backend:8080  (Spring WebFlux)  ──http://servicio-gpu:8000──>  servicio-gpu:8000 (FastAPI + PyCUDA) ──> RTX 4060
   │
   └──> Supabase en la nube: Auth, Postgres (pooler en modo sesión) y Storage
```

- Los dos contenedores se hablan **por nombre de servicio** (`servicio-gpu`), nunca por `localhost`.
- `backend` espera a que el healthcheck de `servicio-gpu` esté sano (`depends_on: service_healthy`).
- Solo `backend` sale al túnel; la app nunca llama al servicio GPU directamente.
- La URL del túnel cambia cada vez que se levanta: se actualiza `API_URL` en `app/config/dev.json`.

## Equipo de medición y despliegue

Es la laptop de Michael, la misma de la práctica 02
([ficha](https://github.com/Whiteherobot/convolucion-pycuda/blob/main/resultados/equipo.txt)).
La GPU y el controlador coinciden con lo que hoy reporta `GET /api/salud`.

| Componente | Valor |
|---|---|
| CPU | Intel Core i7-13650HX, 14 núcleos físicos, 20 hilos |
| RAM | 15 GiB (más 15 GiB de swap) |
| GPU | NVIDIA GeForce RTX 4060 Laptop, 8 GB GDDR6, capacidad de cómputo 8.9, 24 SM |
| Ancho de banda pico de la memoria | 256 GB/s (8001 MHz, bus de 128 bits) |
| Controlador NVIDIA | 620.70.06 (CUDA del controlador: 13.5) |
| Sistema operativo | Omarchy (Arch Linux), kernel 7.3.4-1-cachyos |
| CUDA Toolkit del anfitrión | 13.4 |
| Docker y NVIDIA Container Toolkit | Docker 29.9.3, Docker Compose 5.7.1, NVIDIA Container Toolkit 1.20.1 (`resultados/entorno.txt`) |

> El `.venv` del anfitrión (Python 3.14.9) solo se usa para las pruebas sin Docker. Lo medido en el
> proyecto corre dentro de los contenedores, con las versiones de la tabla siguiente.

Para volver a sacar la ficha completa en el equipo donde se despliega:

```bash
scripts/info_entorno.sh > resultados/entorno.txt
```

## Versiones del software

Las librerías y la imagen del servicio GPU están fijadas en el repo. Las imágenes de Java
(`eclipse-temurin:21`) y los paquetes de Ubuntu usan etiquetas que pueden recibir parches al reconstruir.

| Pieza | Versión | Dónde se fija |
|---|---|---|
| Imagen base del servicio GPU | `nvidia/cuda:12.8.1-devel-ubuntu24.04` | `servicio_gpu/Dockerfile` |
| Python (en la imagen) | 3.12 (el de Ubuntu 24.04) | `servicio_gpu/Dockerfile` |
| PyCUDA | 2026.1 | `servicio_gpu/requirements.txt` |
| NumPy · Pillow | 2.5.5 · 13.0.0 | `servicio_gpu/requirements.txt` |
| FastAPI · Uvicorn · python-multipart | 0.165.0 · 0.55.0 · 0.0.34 | `servicio_gpu/requirements.txt` |
| Java | 21 (Eclipse Temurin, JDK para compilar y JRE para correr) | `backend/Dockerfile`, `backend/pom.xml` |
| Spring Boot (WebFlux) | 4.2.0 | `backend/pom.xml` |
| Maven | 3.10.2 (wrapper `backend/mvnw`) | `backend/.mvn/wrapper/maven-wrapper.properties` |
| Flutter · Dart | 3.44.9 · SDK `^3.12.2` | `app/pubspec.yaml`, `app/pubspec.lock` |
| Riverpod · GoRouter | `^2.6.1` · `^18.1.5` | `app/pubspec.yaml` |
| k6 | 1.4.2 (imagen `grafana/k6:1.4.2`) | `pruebas/k6/` |
| Base de datos | Postgres administrado por Supabase (plan Free, `us-east-2`) | `supabase/migraciones/` |

La imagen trae CUDA 12.8 y el controlador del anfitrión soporta hasta CUDA 13.5. Un controlador
más nuevo ejecuta binarios compilados con un toolkit más viejo, así que funciona sin cambios.

## Variables de entorno

Ninguna clave real va al repo: `.env`, `backend/.env` y `app/config/dev.json` están fuera de Git.

### Servicio GPU (`.env`, desde `.env.example`)

| Variable | Por defecto | Para qué |
|---|---|---|
| `PUERTO_GPU` | `8000` | Puerto del anfitrión que publica el servicio GPU |
| `PUERTO_BACKEND` | `8080` | Puerto del anfitrión que publica el backend |
| `MAX_MB` | `15` | Tamaño máximo del archivo subido (si se pasa: 413) |
| `MAX_LADO` | `4096` | Lado máximo en píxeles (si se pasa: 413 con `max_lado`) |
| `COLA_MAX` | `8` | Solicitudes que pueden esperar en la cola; llena → 503 con `Retry-After` |
| `ESPERA_MAX_S` | `30` | Cuánto espera `?esperar=true` antes de devolver 202 |

### Backend (`backend/.env`, desde `backend/.env.example`)

| Variable | Ejemplo | Para qué | ¿Secreta? |
|---|---|---|---|
| `SUPABASE_URL` | `https://dbqovtaowaiojylavuim.supabase.co` | Proyecto de Supabase | No |
| `SUPABASE_CLAVE_SERVICIO` | — | Clave secreta: valida tokens y escribe en Storage | **Sí**, la entrega Jordy |
| `DB_HOST` | `aws-0-us-east-2.pooler.supabase.com` | Pooler de Postgres en modo sesión (IPv4) | No |
| `DB_PUERTO` | `5432` | Puerto del pooler | No |
| `DB_NOMBRE` | `postgres` | Base de datos | No |
| `DB_USUARIO` | `postgres.dbqovtaowaiojylavuim` | Usuario con el id del proyecto | No |
| `DB_CLAVE` | — | Contraseña de la base | **Sí**, la entrega Jordy |
| `GPU_URL` | `http://localhost:8000` | Dirección del servicio GPU. En Compose se fuerza a `http://servicio-gpu:8000` | No |

### App (`app/config/dev.json`, se pasa con `--dart-define-from-file`)

| Variable | Para qué |
|---|---|
| `ENV` | `dev` o `prod` |
| `API_URL` | URL pública del backend (la del túnel cloudflared) |
| `SUPABASE_URL` | Proyecto de Supabase, para el inicio de sesión |
| `SUPABASE_ANON_KEY` | Clave **publicable** de Supabase (no la secreta) |

## Modelo de datos

Sale de `supabase/migraciones/` (001 a 008). Todas las tablas tienen RLS; desde la 008 la API REST
de Supabase queda en solo lectura y toda escritura pasa por el backend.

```mermaid
erDiagram
    auth_users ||--|| perfiles : "crea por trigger"
    carreras |o--o{ perfiles : "carrera"
    perfiles ||--o{ procesamientos : "solicita"
    filtros ||--o{ procesamientos : "aplica"
    procesamientos ||--o| metricas : "mide"
    procesamientos ||--o| publicaciones : "se publica"
    procesamientos ||--o{ historias : "se comparte"
    perfiles ||--o{ publicaciones : "publica"
    perfiles ||--o{ historias : "sube"
    publicaciones ||--o{ comentarios : "recibe"
    publicaciones ||--o{ likes : "recibe"
    publicaciones |o--o{ reportes : "reportada"
    perfiles ||--o{ comentarios : "escribe"
    perfiles ||--o{ likes : "da"
    perfiles ||--o{ reportes : "reporta"
    perfiles |o--o{ reportes : "reportado"
    perfiles ||--o{ bloqueos : "bloquea / es bloqueado"
    historias ||--o{ historias_vistas : "vista por"
    perfiles ||--o{ historias_vistas : "ve"

    perfiles {
        uuid id PK "= auth.users.id"
        text usuario UK "a-z 0-9 _ . (3 a 30)"
        text nombre
        text bio "hasta 200"
        text avatar_url
        text carrera FK
        text sede "cuenca, quito o guayaquil"
        timestamptz creado
    }
    filtros {
        text clave PK
        text nombre
        text descripcion
        text_arr niveles "bajo, medio, alto"
    }
    procesamientos {
        uuid id PK
        uuid usuario_id FK
        text filtro FK
        text nivel "bajo, medio o alto"
        text estado "en_cola, procesando, completada o fallida"
        int ancho
        int alto
        text ruta_original "bucket originales"
        text ruta_resultado "bucket resultados"
        text error
        timestamptz creado
    }
    metricas {
        uuid procesamiento_id PK,FK
        int bloque_x
        int bloque_y
        int grid_x
        int grid_y
        int hilos_por_bloque
        int hilos_totales
        int pixeles
        float kernel_ms
        float gpu_total_ms
        float servicio_ms
    }
    publicaciones {
        uuid id PK
        uuid usuario_id FK
        uuid procesamiento_id FK,UK
        text descripcion "hasta 500"
        timestamptz creada
    }
    comentarios {
        uuid id PK
        uuid publicacion_id FK
        uuid usuario_id FK
        text texto "1 a 300"
        timestamptz creado
    }
    likes {
        uuid usuario_id PK,FK
        uuid publicacion_id PK,FK
        timestamptz creado
    }
    reportes {
        uuid id PK
        uuid usuario_id FK "quien reporta"
        uuid publicacion_id FK "o esta"
        uuid usuario_reportado_id FK "o esta, nunca las dos"
        text motivo "1 a 300"
        timestamptz creado
    }
    bloqueos {
        uuid bloqueador_id PK,FK
        uuid bloqueado_id PK,FK
        timestamptz creado
    }
    historias {
        uuid id PK
        uuid usuario_id FK
        uuid procesamiento_id FK
        timestamptz creada
        timestamptz expira "creada + 24 h"
    }
    historias_vistas {
        uuid historia_id PK,FK
        uuid usuario_id PK,FK
        timestamptz vista
    }
    carreras {
        text clave PK
        text nombre
    }
```

Tablas de apoyo sin relaciones: `dominios_permitidos` y `correos_permitidos` (qué correos pueden
registrarse, migración 007).

Reglas que el diagrama no muestra:

- Cada **procesamiento** queda ligado a un usuario, un filtro y un nivel, y guarda las rutas de la
  imagen original y del resultado. Sus **métricas** (bloque, grid, hilos y tiempos) cuelgan 1 a 1 de él.
- Una **publicación** apunta a un único procesamiento (`unique`): la imagen publicada siempre es la que
  procesó PyCUDA.
- Un **reporte** apunta a una publicación **o** a un perfil, nunca a los dos
  (`check num_nonnulls(...) = 1`).
- Un **bloqueo** no puede ser de un usuario a sí mismo (`check bloqueador_id <> bloqueado_id`).
- Borrar un perfil borra en cascada todo lo suyo.
- Storage (`003_storage.sql`): `originales` es privado; `resultados` (solo JPEG) y `avatares` se pueden
  leer públicamente. Límite de 15 MB por archivo (2 MB los avatares).

## Checklist de despliegue

1. Instalar el controlador NVIDIA, Docker y NVIDIA Container Toolkit. Probar con
   `docker run --rm --gpus all nvidia/cuda:12.8.1-base-ubuntu24.04 nvidia-smi`.
2. `cp .env.example .env` y `cp backend/.env.example backend/.env`; completar las dos claves secretas.
3. Aplicar las migraciones si la base es nueva (`supabase/aplicar.sh`).
4. `docker compose up --build -d` y esperar a que los dos servicios estén `healthy` (`docker compose ps`).
5. Comprobar `curl http://localhost:8080/api/salud`: tiene que dar `estado: ok`, la GPU y `base_de_datos: ok`.
6. Publicar el backend con `cloudflared tunnel --url http://localhost:8080` y copiar la URL a
   `API_URL` en `app/config/dev.json`.
7. Compilar la APK: `cd app && flutter build apk --release --dart-define-from-file=config/dev.json`.
