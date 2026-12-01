# API del backend WebFlux

Base: `http://<IP>:8080/api`. Todas las rutas llevan `Authorization: Bearer <JWT de Supabase>` menos `GET /salud`.
El login y el registro los hace la app directo con Supabase Auth; el backend solo verifica el JWT
(claves públicas en `<SUPABASE_URL>/auth/v1/.well-known/jwks.json`) y usa el `sub` como id de usuario.

Los nombres de los campos van en `snake_case`. Las fechas son ISO 8601 en UTC.

## Rutas

| Método y ruta | Cuerpo | Respuesta |
|---|---|---|
| `GET /salud` | | **200** `{estado, gpu, cola, base_de_datos}`. **503** si falla el GPU o la base de datos |
| `GET /filtros` | | Lista `[{clave, nombre, descripcion, niveles}]` |
| `POST /procesamientos` | `multipart`: `imagen`, `filtro`, `nivel` (por defecto `medio`) | **200** Procesamiento. Guarda original y resultado |
| `GET /procesamientos/{id}` | | Procesamiento propio. **404** si no es tuyo |
| `GET /me/historial` | | Mis últimos 100 procesamientos, del más nuevo al más viejo |
| `POST /publicaciones` | `{procesamiento_id, descripcion}` | **201** Publicación. **409** `ya_publicada` / `no_terminada` |
| `GET /feed?antes=<fecha>` | | 20 publicaciones más nuevas que `antes`, sin las de usuarios bloqueados |
| `PATCH /publicaciones/{id}` | `{descripcion}` | Publicación editada. **403** si no es tuya |
| `DELETE /publicaciones/{id}` | | **204**. El procesamiento queda en el historial. **403** si no es tuya |
| `POST /publicaciones/{id}/like` | | **204**. Repetirlo no hace nada |
| `DELETE /publicaciones/{id}/like` | | **204** |
| `GET /publicaciones/{id}/comentarios` | | Lista `[Comentario]`, del más viejo al más nuevo |
| `POST /publicaciones/{id}/comentarios` | `{texto}` (1 a 300) | **201** Comentario |
| `GET /perfiles/{id}` | | Perfil |

## Objetos

```json
// Procesamiento
{"id": "…", "filtro": "ups", "nivel": "alto", "estado": "completada", "ancho": 1400, "alto": 741,
 "creado": "2026-12-01T19:55:44Z", "url_resultado": "https://<proyecto>.supabase.co/storage/v1/object/public/resultados/<usuario>/<id>",
 "metricas_gpu": {"bloque": [16,16,1], "grid": [88,47,1], "hilos_por_bloque": 256, "hilos_totales": 1058816,
                  "pixeles": 1037400, "h2d_ms": 0.97, "kernel_ms": 0.04, "d2h_ms": 0.64, "gpu_total_ms": 1.65,
                  "servicio_ms": 28.1},
 "error": null}
// metricas_gpu es null si el procesamiento falló antes del kernel.

// Publicación
{"id": "…", "autor": {Perfil}, "procesamiento_id": "…", "url_imagen": "…", "filtro": "ups",
 "descripcion": "…", "creada": "…", "likes": 3, "comentarios": 1, "me_gusta": true}

// Comentario
{"id": "…", "publicacion_id": "…", "autor": {Perfil}, "texto": "…", "creado": "…"}

// Perfil
{"id": "…", "usuario": "ana", "nombre": "Ana", "bio": "", "avatar_url": null, "publicaciones": 4}
```

## Errores

Siempre `{"error": "<codigo>", "mensaje": "…"}`. Los errores del servicio GPU se reenvían con el mismo
código HTTP y el mismo cuerpo (con `max_lado`, `permitidos`, `Retry-After`, etc.).

| HTTP | `error` | Cuándo |
|---|---|---|
| 400 | `peticion_invalida` | JSON roto, falta la `imagen` o un id que no es UUID |
| 401 | `sesion_expirada` | Falta el JWT, venció o es inválido |
| 403 | `no_permitido` | Editar o borrar la publicación de otra persona |
| 404 | `no_encontrada` | No existe (o no es tuyo, en procesamientos) |
| 409 | `ya_publicada` / `no_terminada` | Publicar dos veces el mismo procesamiento o uno que falló |
| 413 | `archivo_muy_grande` / `imagen_muy_grande` | Más de 15 MB, o más de `max_lado` px (viene del GPU) |
| 415 | `no_es_imagen` / `formato_no_soportado` | Del servicio GPU |
| 422 | `datos_invalidos` / `filtro_no_permitido` / `nivel_no_permitido` / `imagen_muy_chica` | Validación aquí o en el GPU |
| 502 | `gpu_fallo` / `almacenamiento_no_disponible` | El GPU falló al procesar; Storage no guardó la foto |
| 503 | `cola_llena` / `sin_gpu` / `gpu_no_disponible` | GPU ocupado (con `Retry-After`), sin GPU o sin conexión |
| 504 | `tiempo_agotado` | El GPU pasó de 25 s |

## Concurrencia y no bloqueo

- El backend es WebFlux (Netty, pocos hilos): ninguna llamada espera con un hilo detenido. La base de datos
  se usa con **R2DBC**, y el servicio GPU y Supabase Storage con **WebClient**; todo devuelve `Mono`/`Flux`.
- Recorrido de `POST /procesamientos`: lee la foto en memoria (máx. 15 MB) → llama al GPU con
  `?esperar=true` → trae el JPEG resultante → sube **original y resultado a Storage a la vez** (`Mono.when`) →
  guarda procesamiento y métricas en **una transacción** → responde.
- **Esperas:** el GPU responde en 25 s como máximo (menos que los 30 s de la app). Si no termina, `504 tiempo_agotado`.
- **Fallos del GPU:** lo que rechaza (413, 415, 422, 503 con `Retry-After`) se reenvía sin guardar nada. Si el
  GPU empezó y falló, el procesamiento queda en el historial como `fallida`, sin métricas, y se responde 502.
  Si el GPU está caído: 503 `gpu_no_disponible`.
- **Fallos de Storage:** 502 `almacenamiento_no_disponible` y no se escribe nada en la base de datos.
- **Operaciones bloqueantes:** no hay ninguna. Si algún día hiciera falta una (por ejemplo leer un archivo grande),
  se movería a un scheduler aparte con `Schedulers.boundedElastic()` para no frenar los hilos de Netty.
- **Seguridad de datos:** el backend se conecta a Postgres con su propio usuario y valida el dueño en el código
  (`exigirDueno`, filtros por `usuario_id`). Las políticas RLS de `supabase/migraciones/002_seguridad.sql` protegen
  lo que la app lee directo (Realtime de comentarios y likes) y son una segunda barrera.
