# UPSGlam

Proyecto interciclo · Computación Paralela · Universidad Politécnica Salesiana

Red social de fotos donde los filtros se aplican en la GPU con PyCUDA. Este repo arranca por el
**servicio GPU** (avance 1); el backend Spring WebFlux + Supabase y la app Flutter se suman después.

```text
App Flutter ──> Backend WebFlux (Supabase: auth, Postgres, Storage) ──> servicio-gpu:8000 (FastAPI + PyCUDA) ──> GPU
```

## Estado del avance

| Parte | Estado |
|---|---|
| 8 filtros PyCUDA (incluida Graduación UPS) | Listo |
| Servicio REST: ID y estado por solicitud, validación, cola acotada, métricas con eventos CUDA, diagnóstico sin GPU | Listo |
| Docker con GPU + Compose + `.env.example` | Listo |
| Pruebas pytest (equivalencia con NumPy, entradas inválidas, ráfaga) | Listo (16 funciones, 32 casos con parametrización) |
| Script k6 (calentamiento + bajo/medio/alto/estrés + recuperación) | Listo, falta correr la campaña completa |
| Backend WebFlux + Supabase | Listo: rutas del contrato, RLS, Storage, 31 pruebas y servicio en el compose (ver [backend/](backend/)) |
| App Flutter + APK | App lista y probada en Android contra el backend real (62 pruebas). Cámara con los 8 filtros en vivo en la GPU del teléfono; la foto la procesa PyCUDA (ver [app/](app/)). Falta la APK release final |

## Filtros

Un hilo por píxel, bloques de 16×16 (256 hilos) y grid 2D que cubre la imagen. Imagen RGB `uint8`;
los bordes repiten el píxel más cercano. El nivel (bajo, medio, alto) solo cambia el parámetro, no es
otro filtro.

| Clave | En la app | Kernel | Qué hace | Bajo / medio / alto |
|---|---|---|---|---|
| `media` | Suave | `convolucion_rgb` | Promedio k×k por canal | k = 3 / 7 / 15 |
| `nitidez` | Nítido | `convolucion_rgb` | Centro 1+4a, vecinos −a | a = 0.5 / 1 / 2 |
| `laplaciano` | Contornos | `laplaciano_gris` | \|Laplaciano 3×3\| de la luminancia | ganancia 1 / 2 / 4 |
| `ups` | Graduación UPS | `graduacion_ups` | Confeti, bokeh y birretes en azul y dorado sobre la foto con tono cálido | densidad = 0.6 / 1.0 / 1.5 |
| `acuarela` | Acuarela | `bilateral_compartida` + `acuarela_compone` | Bilateral compartido iterado, pigmento en los bordes y textura de papel | iteraciones = 2 / 3 / 5 |
| `pelicula` | Película | `pelicula` | Curva cálida, halación, viñeta y grano | intensidad = 0.5 / 0.8 / 1.0 |
| `glitch` | Glitch VHS | `glitch_vhs` | Cinta VHS dañada: canales RGB corridos, franjas desplazadas, bloques corruptos, estática, color corrido y scanlines | intensidad = 0.5 / 1 / 1.6 |
| `neon` | Neón | `neon` | Bordes Sobel coloreados por dirección y brillo difuso | ganancia = 1.5 / 2.5 / 4.0 |

Detalle por filtro (convolución o composición, resultado esperado, grid, hilos sobrantes, tipos y
transferencias): [servicio_gpu/FILTROS.md](servicio_gpu/FILTROS.md).

Las máscaras de `convolucion_rgb` van a **memoria constante** (`__constant__ float c_mascara[15*15]`):
todos los hilos de un warp leen el mismo coeficiente a la vez. Kernels en
[`servicio_gpu/app/kernels/filtros.cu`](servicio_gpu/app/kernels/filtros.cu).
`bilateral_compartida`, usado por Acuarela, reutiliza el tile de cada bloque y su halo en
**memoria compartida**. Acuarela, Película y Neón son pipelines de varios kernels; sus
etapas se incluyen en el tiempo total de kernel.

Colores oficiales del Manual de Identidad UPS: Pantone 281 y 130.

## Contrato de la API (para WebFlux)

Base dentro de Compose: `http://servicio-gpu:8000` (por nombre de servicio, no `localhost`).

| Método y ruta | Qué hace |
|---|---|
| `GET /api/v1/salud` | GPU (nombre, CC, SM, memoria), tiempos de contexto y compilación, estado de la cola, límites. Sin GPU: **503** con `diagnostico` |
| `GET /api/v1/filtros` | Lista de filtros con nombre para la app y niveles |
| `POST /api/v1/solicitudes` | `multipart/form-data`: `imagen` (JPEG/PNG/WEBP), `filtro`, `nivel` (por defecto `medio`). Responde **202** con `id` y `estado: en_cola`. Con `?esperar=true` responde **200** cuando termina |
| `GET /api/v1/solicitudes/{id}` | Estado: `en_cola`, `procesando`, `completada` o `fallida`, con métricas |
| `GET /api/v1/solicitudes/{id}/resultado` | JPEG del resultado (`?descargar=true` lo baja como archivo). **409** si no terminó |
| `POST /api/v1/vistas-previas` | `multipart`: `imagen`, `lado` opcional (64–512, por defecto 256). Devuelve una lista de `{filtro, nombre, imagen_base64}` para los 8 filtros y métricas GPU en cabeceras |
| Cámara en vivo de la demo | Envía cada cuadro JPEG (máximo 640 px) a `POST /api/v1/solicitudes?esperar=true`, de uno en uno; ante `cola_llena` (503) espera y reintenta |

Respuesta completada:

```json
{"id": "b452b72c…", "estado": "completada", "filtro": "ups", "nivel": "alto", "ancho": 1200, "alto": 900,
 "metricas_gpu": {"bloque": [16,16,1], "grid": [75,57,1], "hilos_por_bloque": 256, "hilos_totales": 1094400,
                  "pixeles": 1080000, "h2d_ms": 2.94, "kernel_ms": 0.23, "d2h_ms": 2.28, "gpu_total_ms": 5.45},
 "tiempos_ms": {"recepcion_validacion": 8.4, "espera_cola": 0.09, "codificacion": 2.5, "servicio": 9.9},
 "url_resultado": "/api/v1/solicitudes/b452b72c…/resultado"}
```

Errores: siempre `{"error": "<codigo>", "mensaje": "…"}` más datos útiles.

| HTTP | `error` | Cuándo |
|---|---|---|
| 413 | `archivo_muy_grande` / `imagen_muy_grande` | Más de `MAX_MB` o más de `MAX_LADO` px por lado (trae `max_lado` para ofrecer reducir la foto) |
| 415 | `no_es_imagen` / `formato_no_soportado` | No se puede leer o no es JPEG/PNG/WEBP |
| 422 | `filtro_no_permitido` / `nivel_no_permitido` / `imagen_muy_chica` / `imagen_vacia` | Parámetros fuera de lo permitido (trae `permitidos`) |
| 503 | `cola_llena` | La cola está llena; trae `Retry-After: 2` |
| 503 | `sin_gpu` | No hay GPU; nunca se procesa en CPU |
| 504 | `tiempo_agotado` | La GPU no terminó las vistas previas antes de `ESPERA_MAX_S` |

**Política de concurrencia:** una cola FIFO acotada (`COLA_MAX`, 8 por defecto) atendida por un único
hilo trabajador dueño del contexto CUDA. Si la cola está llena se rechaza al instante con 503 en vez
de acumular esperas sin límite.

## Filtros en vivo

`POST /api/v1/vistas-previas` calcula los ocho filtros en nivel medio sobre una copia reducida de la
foto (lado mayor de 256 px por defecto, sin ampliar). Devuelve miniaturas JPEG y métricas agregadas;
el resultado final se sigue solicitando con `POST /api/v1/solicitudes` para conservar la resolución
original.

La respuesta de vistas previas es una lista ordenada según `GET /api/v1/filtros`, con objetos
`{"filtro":"ups","nombre":"Graduación UPS","imagen_base64":"…"}`. Las métricas se entregan en
`X-Kernel-ms`, `X-GPU-Total-ms` y, cuando existe, `X-Servicio-ms`.

La demo de cámara y video no usa WebSocket. Reduce cada cuadro a un máximo de 640 px, lo codifica
como JPEG y lo envía a `POST /api/v1/solicitudes?esperar=true` con el filtro y nivel elegidos. Espera
la respuesta antes de enviar el siguiente cuadro y muestra el JPEG de `url_resultado`; ante
`cola_llena` (503) espera el tiempo indicado en `Retry-After` y vuelve a intentar. Cada cuadro usa la misma
cola acotada y el mismo hilo dueño del contexto CUDA.

## Cómo correrlo

Con Docker (necesita NVIDIA Container Toolkit):

```bash
cp .env.example .env                      # servicio GPU
cp backend/.env.example backend/.env      # backend: completar las claves (se piden a Jordy)
docker compose up --build
# http://localhost:8000      -> página de demo del GPU
# http://localhost:8000/docs -> Swagger del GPU
# http://localhost:8080/api/salud -> backend (GPU + base de datos)
```

Detalles del backend y de Supabase: [backend/README.md](backend/README.md) y [supabase/README.md](supabase/README.md).
Equipo de despliegue, versiones, variables de entorno y diagrama de la base: [DESPLIEGUE.md](DESPLIEGUE.md).

Sin Docker (CUDA Toolkit y PyCUDA instalados):

```bash
python -m venv --system-site-packages .venv
.venv/bin/pip install -r servicio_gpu/requirements.txt pytest httpx
cd servicio_gpu && ../.venv/bin/uvicorn app.main:app --host 0.0.0.0 --port 8000 --workers 1
```

Desde otro dispositivo de la misma red: `http://<IP de la laptop>:8000`.

## Pruebas

```bash
.venv/bin/pytest -q pruebas
```

Cubren: los filtros con su bloque y grid, equivalencia con NumPy (máximo 1 nivel de gris de
diferencia para convolución y tolerancia de 2 para efectos), entradas inválidas, imagen más grande
que el límite, ID inexistente y una ráfaga de 24 solicitudes de 2000×2000 (solo 200 o 503, y el
servicio sigue vivo).

Campaña completa, directa y a través de WebFlux con usuarios autenticados, repetida 3 veces: ver
[pruebas/GUIA_SERVIDOR.md](pruebas/GUIA_SERVIDOR.md). Validación funcional con evidencias:
[pruebas/VALIDACION.md](pruebas/VALIDACION.md).

Carga con k6 (calentamiento de 20 s fuera de la medición; reporta mediana, p95, procesamientos por
segundo, rechazos y errores):

```bash
docker run --rm -i --network host -v "$PWD/pruebas/k6:/k6" grafana/k6:1.4.2 run \
  -e BASE=http://localhost:8000 -e NIVEL=medio /k6/carga.js     # bajo | medio | alto | estres
# con k6 instalado:
k6 run -e NIVEL=estres -e FOTO=foto.jpg pruebas/k6/carga.js
```

`estres` sube a 48 usuarios (la cola se llena y responde 503) y, al bajar, sigue **1 min de
recuperación** con 2 usuarios: el umbral `ok_recuperacion > 99 %` exige que todas vuelvan a dar 200
sin reiniciar el servicio. Prueba en la RTX 4060: 15 037 rechazos 503 durante el estrés y después
7 339 de 7 339 respuestas 200 en la recuperación (p95 = 18 ms).

## Equipo

Michael Lata, Jordy Romero y Andrés Morocho. Quién hace qué: [REPARTO.md](REPARTO.md).

## Licencia

Código propietario. Ver [LICENSE](LICENSE).
