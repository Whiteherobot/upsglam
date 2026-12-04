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
| `GET /carreras` | | Lista `[{clave, nombre}]` |
| `POST /vistas-previas` | `multipart`: `imagen` | Lista de miniaturas del carrusel, `[{"filtro": "ups", "nombre": "Graduación UPS", "imagen_base64": "…"}]`, una por filtro en el orden del catálogo de 8 filtros. No se guardan. Las genera el servicio GPU (`POST /api/v1/vistas-previas`, mismo formato) y el backend las reenvía |
| `POST /procesamientos` | `multipart`: `imagen`, `filtro`, `nivel` (por defecto `medio`) | **200** Procesamiento. Guarda original y resultado |
| `GET /procesamientos/{id}` | | Procesamiento propio. **404** si no es tuyo |
| `GET /me/historial` | | Mis últimos 100 procesamientos, del más nuevo al más viejo |
| `POST /publicaciones` | `{procesamiento_id, descripcion}` | **201** Publicación. **409** `ya_publicada` / `no_terminada` |
| `GET /feed?alcance=todos|sede|carrera&antes=<fecha>` | | 20 publicaciones, de la más nueva a la más vieja, sin las de usuarios bloqueados. `alcance` por defecto es `todos`; `sede` y `carrera` filtran por los datos del perfil propio. Si falta ese dato, se comporta como `todos`. `antes` trae las **anteriores** a esa fecha |
| `POST /historias` | `{procesamiento_id}` | **201** Historia propia. El procesamiento debe ser propio y estar completado; **404** si no existe o no es tuyo, **422** `no_terminada` si falló |
| `GET /historias` | | Historias vigentes agrupadas por autor: primero las propias y luego por la más reciente. Excluye usuarios que bloqueaste y usuarios que te bloquearon |
| `POST /historias/{id}/vista` | | **204**. Marca la historia como vista; repetirlo no duplica el registro |
| `DELETE /historias/{id}` | | **204**. Solo el dueño; **403** si pertenece a otra persona |
| `GET /historias/{id}/vistas` | | Lista de perfiles que la vieron. Solo el dueño; **403** si pertenece a otra persona |
| `GET /publicaciones/{id}` | | Una publicación. **404** si no existe |
| `PATCH /publicaciones/{id}` | `{descripcion}` | Publicación editada. **403** si no es tuya |
| `DELETE /publicaciones/{id}` | | **204**. El procesamiento queda en el historial. **403** si no es tuya |
| `POST /publicaciones/{id}/like` | | **204**. Repetirlo no hace nada. **403** `no_permitido` si el dueño te bloqueó |
| `DELETE /publicaciones/{id}/like` | | **204** |
| `GET /publicaciones/{id}/comentarios` | | Lista `[Comentario]`, del más viejo al más nuevo |
| `POST /publicaciones/{id}/comentarios` | `{texto}` (1 a 300) | **201** Comentario. **403** `no_permitido` si el dueño te bloqueó |
| `GET /perfiles/{id}` | | Perfil. `bloqueado` indica si **tú** bloqueaste a ese usuario |
| `GET /perfiles/{id}/publicaciones?antes=<fecha>` | | La grilla del perfil, de 20 en 20, de la más nueva a la más vieja |
| `PATCH /me/perfil` | `multipart`: `nombre`, `usuario`, `bio`, `carrera`, `sede` y `avatar` (todos opcionales; lo que no se manda queda igual) | Perfil actualizado. **409** `usuario_en_uso`, **422** `carrera_no_valida` / `sede_no_valida`, **415** si el avatar no es JPEG, PNG o WEBP, **413** si pasa de 2 MB |
| `GET /me/actividad` | | Hasta 50 avisos, del más nuevo al más viejo: likes y comentarios de otros en mis fotos y el estado de mis procesamientos |
| `GET /me/estadisticas` | | Estadísticas de la sesión actual: procesamientos completados, publicaciones, métricas GPU acumuladas, filtro más usado y likes recibidos |
| `POST /reportes` | `{publicacion_id` **o** `usuario_id, motivo}` | **201**. **422** si falta el destino, vienen los dos, el motivo está vacío o es algo propio. **404** si no existe |
| `POST /bloqueos/{usuario}` | | **204**. Repetirlo no hace nada. **422** si eres tú. **404** si no existe. Quien bloqueas deja de aparecer en tu feed y tu actividad y ya no puede dar like ni comentar tus publicaciones |
| `DELETE /bloqueos/{usuario}` | | **204** |
| `GET /me/bloqueos` | | Lista `[Perfil]` de los usuarios que bloqueé |
| `DELETE /me` | | **204**. Borra mis fotos de Storage, mi usuario de Auth y, en cascada, perfil, procesamientos, publicaciones, historias, vistas, comentarios y likes |

## Objetos

```json
// Procesamiento
{"id": "…", "filtro": "ups", "nivel": "alto", "estado": "completada", "ancho": 1400, "alto": 741,
 "creado": "2026-12-01T19:55:44Z", "url_resultado": "https://<proyecto>.supabase.co/storage/v1/object/public/resultados/<usuario>/<id>",
 "url_original": "https://<proyecto>.supabase.co/storage/v1/object/sign/originales/<usuario>/<id>?token=...", "publicacion_id": null,
 "metricas_gpu": {"bloque": [16,16,1], "grid": [88,47,1], "hilos_por_bloque": 256, "hilos_totales": 1058816,
                  "pixeles": 1037400, "h2d_ms": 0.97, "kernel_ms": 0.04, "d2h_ms": 0.64, "gpu_total_ms": 1.65,
                  "servicio_ms": 28.1},
 "error": null}
// metricas_gpu es null si el procesamiento falló antes del kernel. url_original es una URL firmada que caduca
// en 1 hora (el bucket es privado) y es null si no hay original; publicacion_id es null mientras no se publique.

// Publicación
{"id": "…", "autor": {Perfil}, "procesamiento_id": "…", "url_imagen": "…", "filtro": "ups",
 "descripcion": "…", "creada": "…", "likes": 3, "comentarios": 1, "me_gusta": true,
 "kernel_ms": 0.04, "gpu_total_ms": 1.65,
 "url_original": "https://<proyecto>.supabase.co/storage/v1/object/sign/originales/<usuario>/<id>?token=..."}
// kernel_ms y gpu_total_ms son null si no hay métricas; url_original es una URL firmada
// que caduca en 1 hora y puede ser null si no hay una ruta original disponible.

// Grupo de historias. La imagen reutiliza la URL pública del resultado del procesamiento.
{"autor": {Perfil}, "todas_vistas": false, "historias": [
 {"id": "…", "procesamiento_id": "…", "url_imagen": "…", "filtro": "ups", "kernel_ms": 0.04,
  "creada": "2026-12-01T19:55:44Z", "expira": "2026-12-02T19:55:44Z", "vista": false, "vistas": 3}
]}
// `vista` indica si la sesión actual ya vio esa historia. `vistas` es el contador para el botón del dueño.

// Comentario
{"id": "…", "publicacion_id": "…", "autor": {Perfil}, "texto": "…", "creado": "…"}

// Actividad (tipo: like, comentario, procesamiento_listo o procesamiento_fallido)
{"id": "like-<usuario>-<publicacion>", "tipo": "like", "fecha": "…", "autor": {Perfil},
 "texto": null, "publicacion_id": "…", "procesamiento_id": null, "url_miniatura": "…"}
// autor es null en los procesamientos; texto es el comentario o el motivo del fallo.

// Perfil
{"id": "…", "usuario": "ana", "nombre": "Ana", "bio": "", "avatar_url": null, "publicaciones": 4,
 "carrera": "computacion", "carrera_nombre": "Computación", "sede": "cuenca", "bloqueado": false}
// bloqueado solo es true al ver el perfil de alguien que bloqueaste y en GET /me/bloqueos; en el resto va false.

// Estadísticas de mi cuenta
{"procesadas": 12, "publicadas": 4, "kernel_ms_total": 1.24, "gpu_total_ms_total": 28.7,
 "filtro_favorito": "ups", "likes_recibidos": 9}
// Las métricas se devuelven como 0 si no hay; filtro_favorito es null si no hay procesamientos.
```

## Errores

Siempre `{"error": "<codigo>", "mensaje": "…"}`. Los errores del servicio GPU se reenvían con el mismo
código HTTP y el mismo cuerpo (con `max_lado`, `permitidos`, `Retry-After`, etc.).

| HTTP | `error` | Cuándo |
|---|---|---|
| 400 | `peticion_invalida` | JSON roto, falta la `imagen` o un id que no es UUID |
| 401 | `sesion_expirada` | Falta el JWT, venció o es inválido |
| 403 | `no_permitido` | Editar o borrar la publicación o historia de otra persona, o consultar sus vistas |
| 404 | `no_encontrada` | No existe (o no es tuyo, en procesamientos) |
| 409 | `ya_publicada` / `no_terminada` / `usuario_en_uso` | Publicar dos veces el mismo procesamiento o uno que falló; nombre de usuario ocupado |
| 413 | `archivo_muy_grande` / `imagen_muy_grande` | Más de 15 MB, o más de `max_lado` px (viene del GPU) |
| 415 | `no_es_imagen` / `formato_no_soportado` | Del servicio GPU, o un avatar que no es JPEG, PNG o WEBP |
| 422 | `datos_invalidos` / `filtro_no_permitido` / `nivel_no_permitido` / `imagen_muy_chica` / `no_terminada` / `alcance_no_valido` / `carrera_no_valida` / `sede_no_valida` | Validación aquí o en el GPU; historia basada en un procesamiento fallido |
| 502 | `gpu_fallo` / `almacenamiento_no_disponible` / `auth_no_disponible` | El GPU falló al procesar; Storage no guardó o no borró la foto; Auth no borró la cuenta |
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
- **Fotos originales:** el bucket es privado. Para el historial, **una sola** llamada a Storage firma las URLs de todas las
  fotos de la lista; si esa llamada falla se registra y el historial se devuelve igual, sin `url_original`.
- **Borrar la cuenta:** primero las fotos de los tres buckets (en paralelo, de 1000 en 1000) y luego el usuario de Auth con la
  API de administración. Si algo falla antes de borrar el usuario, no se toca la cuenta y se puede reintentar: repetir la
  petición es seguro. Un token ya emitido sigue verificándose hasta que vence (1 hora), pero la cuenta ya no existe.
- **Operaciones bloqueantes:** no hay ninguna. Si algún día hiciera falta una (por ejemplo leer un archivo grande),
  se movería a un scheduler aparte con `Schedulers.boundedElastic()` para no frenar los hilos de Netty.
- **Seguridad de datos:** el backend se conecta a Postgres con su propio usuario y valida el dueño en el código
  (`exigirDueno`, filtros por `usuario_id`). Las políticas RLS de `supabase/migraciones/002_seguridad.sql` protegen
  lo que la app lee directo (Realtime de comentarios y likes) y son una segunda barrera.
