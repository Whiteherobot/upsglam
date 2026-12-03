# Reparto del trabajo

Avance 1 (hoy): el servicio GPU ya está listo (8 filtros en PyCUDA, API con ID y estado, cola, Docker
y pruebas). Lo que falta se divide en tres partes, una para cada uno:

| Quién | Parte | Carpeta | Rúbrica que cubre |
|---|---|---|---|
| **Michael** | Servicio GPU, pruebas de carga, Compose final, integración | `servicio_gpu/`, `pruebas/`, `docker-compose.yml` | PyCUDA (5), validación y rendimiento (4), despliegue (2) |
| **Jordy** | Backend Spring WebFlux + Supabase | `backend/`, `supabase/` | Integración (4) |
| **Andrés** | App Flutter + APK | `app/` | Integración (4) |

La vista de referencia es la maqueta **UPSGlam — Vista de la app** (16 pantallas):
https://claude.ai/artifact/Qu3KuNXcCymKumMJ8XmXS1

**Segunda ronda:** los bloques finales para hacer única la app están en [BLOQUES.md](BLOQUES.md).

Cada uno trabaja en su rama (`gpu/...`, `backend/...`, `app/...`) y entra a `main` con PR que revisa otro
del grupo. Commits chicos, por tema.

---

## Michael: servicio GPU, carga y despliegue

1. **Vistas previas y cámara en vivo.** `POST /api/v1/vistas-previas`: recibe la foto, la reduce a
   256 px y devuelve una lista con las 8 miniaturas reales. No hay WebSocket de cámara: la demo GPU
   procesa cada fotograma JPEG de hasta 640 px con `POST /api/v1/solicitudes?esperar=true`, de uno en uno.
2. **Recuperación en k6.** Agregar al script una fase después del estrés que baje la carga y compruebe
   que el servicio vuelve a responder 200 sin reiniciarlo.
3. **Campaña de carga completa.** Correr bajo, medio, alto, estrés y recuperación. Dos veces:
   directo al servicio GPU y pasando por WebFlux (cuando Jordy lo tenga). Guardar mediana, p95,
   procesamientos por segundo, rechazos y errores en `resultados/`, con tablas y gráficas.
4. **Compose final.** Sumar el backend al `docker-compose.yml`, unificar un solo `.env.example`
   (sin claves reales) y comprobar que WebFlux llama a `http://servicio-gpu:8000` por nombre.
5. **Demo desde otro dispositivo.** Laptop como servidor en la red local: IP fija, puertos abiertos
   en el firewall y la app de Andrés apuntando a `http://<IP>:8080`.
6. **Integración y README final.** Revisar PRs, probar el recorrido completo (login → subir →
   filtro → publicar → like/comentario en otro celular) y cerrar el README con la arquitectura,
   cómo levantar todo y los resultados de carga.

## Jordy: backend WebFlux + Supabase

1. **Proyecto Supabase.** Crear el proyecto y pasar las claves por privado (nunca al repo).
   Desactivar el correo de confirmación al registrarse.
2. **Modelo en Postgres** (`supabase/migraciones/*.sql`, que se pueda volver a correr):
   - `perfiles` (id = usuario de Auth, usuario, nombre, bio, avatar)
   - `filtros` (clave, nombre en la app, niveles): los 8 filtros actuales, en el orden de `filtros.py`
   - `procesamientos` = historial (usuario, filtro, nivel, ruta original, ruta resultado, estado, fecha)
   - `metricas` (procesamiento, bloque, grid, hilos, h2d, kernel, d2h, total GPU, tiempo de servicio)
   - `publicaciones` (usuario, procesamiento, descripción, fecha)
   - `comentarios`, `likes` (único por usuario y publicación)
   - `reportes`, `bloqueos`
3. **RLS y Storage.** Cada uno solo edita lo suyo. Buckets `originales` (privado), `resultados` y
   `avatares` con políticas por dueño. Activar Realtime en `comentarios` y `likes`.
4. **Spring Boot WebFlux** en `backend/` (puerto 8080):
   - Valida el JWT de Supabase en cada petición.
   - Habla con Postgres por R2DBC y con Storage por su API.
   - Llama al servicio GPU con `WebClient` a `http://servicio-gpu:8000`, con timeout. Si el GPU
     responde 503 (`cola_llena`, `sin_gpu`), 413, 415 o 422, devuelve el mismo código y mensaje.
5. **Endpoints**: ver el contrato de abajo. Publicar **no** vuelve a subir la imagen: usa la del
   procesamiento. Borrar una publicación **no** borra el historial.
6. **Borrar cuenta**: borra perfil, fotos, publicaciones, comentarios y likes, y el usuario de Auth.
7. **Dockerfile** del backend y una colección de peticiones (`backend/peticiones.http` o Postman)
   para que Andrés pruebe sin la app.

## Andrés: app Flutter + APK

1. **Proyecto Flutter** en `app/` con la paleta de la maqueta: azul `#0B2D5B`, oro `#F2B705` y `#8A6100` para texto dorado (contraste). El duotono del filtro `ups` sigue con `#002F6C` / `#FDB913` en el kernel.
2. **Pantallas de la maqueta**, en este orden:
   1. Inicio de sesión, registro y recuperar contraseña (con `supabase_flutter`).
   2. Feed: fotos cuadradas, like con doble toque, comentarios.
   3. Nueva publicación: galería o cámara.
   4. Filtros: deslizar o tocar, nivel bajo/medio/alto, vistas previas del endpoint de Michael.
   5. Compartir: descripción y publicar.
   6. Comentarios en vivo (Realtime de Supabase).
   7. Mi perfil con grilla e historial; perfil de otro usuario; editar perfil.
   8. Mi publicación (editar / eliminar), detalle de procesamiento, actividad.
   9. Configuración: URL de la API con "Probar", eliminar cuenta, y modo desarrollador al tocar
      5 veces "Versión" (muestra las métricas GPU).
   10. Estados vacío, error con reintentar y sin conexión (skeleton); ícono y pantalla de carga.
3. **Correcciones de la v3 que van en la app:**
   - "Aplicar" bloqueado mientras se procesa (sin doble envío).
   - Mensajes claros para sesión vencida, sin red y timeout.
   - Si la foto pasa de 4096 px (413 con `max_lado`), ofrecer reducirla y reintentar.
   - URL de la API guardada en el teléfono, cambiable desde Configuración.
   - Ver y descargar el resultado.
4. **Mientras el backend no esté**, trabajar con datos falsos que sigan el contrato de abajo, así no
   se espera a nadie.
5. **APK release** instalada en al menos 2 celulares para la demo de likes y comentarios en vivo.
6. **Android y iPhone con el mismo código.** La APK es lo que pide la rúbrica; iPhone se instala
   desde la Mac con Xcode y un Apple ID gratis (dura 7 días, máximo 3 apps; TestFlight y App Store
   cuestan 99 USD al año, no se usan). Para que funcione en los dos:
   - La demo va por `http://<IP>:8080` (sin https). Permitirlo en iOS con `NSAppTransportSecurity`
     en `Info.plist` y en Android con `android:usesCleartextTraffic="true"` en el manifiesto.
   - iOS pide permiso para conectarse a la laptop por IP: agregar `NSLocalNetworkUsageDescription`.
   - Permisos con mensaje para el usuario: cámara y galería en los dos; en iOS también
     `NSPhotoLibraryAddUsageDescription` para guardar el resultado.
   - Solo librerías que sirvan en los dos (`supabase_flutter`, `image_picker`, etc.).
   - Probar la demo con un Android y un iPhone a la vez: like y comentario en uno y que aparezca en
     el otro.

---

## Contrato WebFlux ↔ app (borrador, lo cierra Jordy)

Base: `http://<IP>:8080/api`. Todas llevan `Authorization: Bearer <JWT de Supabase>` menos `/salud`.
El login y el registro los hace la app directo con Supabase Auth. Errores con el mismo formato del
servicio GPU: `{"error": "<codigo>", "mensaje": "…"}`.

| Método y ruta | Qué hace |
|---|---|
| `GET /salud` | Estado del backend y del servicio GPU (para "Probar" en Configuración) |
| `GET /filtros` | Los 8 filtros con nombre y niveles |
| `POST /vistas-previas` | Foto → lista JSON de las 8 miniaturas con `filtro`, `nombre` e `imagen_base64` |
| `POST /procesamientos` | `multipart`: `imagen`, `filtro`, `nivel`. Guarda original y resultado, devuelve `id`, `url_resultado` y métricas |
| `GET /procesamientos/{id}` | Estado y métricas (detalle de procesamiento) |
| `GET /me/historial` | Mis procesamientos |
| `POST /publicaciones` | `{procesamiento_id, descripcion}` |
| `GET /feed?antes=<fecha>` | Publicaciones paginadas, sin las de usuarios bloqueados |
| `PATCH /publicaciones/{id}` · `DELETE /publicaciones/{id}` | Editar descripción / eliminar (el historial queda) |
| `POST /publicaciones/{id}/like` · `DELETE …/like` | Dar y quitar like |
| `GET /publicaciones/{id}/comentarios` · `POST …` | Ver y comentar |
| `GET /perfiles/{id}` · `PATCH /me/perfil` | Ver perfil / editar el mío (avatar incluido) |
| `GET /me/actividad` | Likes y comentarios en mis fotos |
| `POST /reportes` · `POST /bloqueos/{usuario}` · `DELETE /bloqueos/{usuario}` | Reportar, bloquear, desbloquear |
| `DELETE /me` | Eliminar cuenta |

Likes y comentarios en vivo: la app escucha los `INSERT`/`DELETE` de `likes` y `comentarios` con
Realtime de Supabase; las escrituras pasan por WebFlux.

---

## Orden y dependencias

1. **Primero:** Jordy cierra el contrato y crea el proyecto Supabase. Andrés arranca con datos falsos.
   Michael hace las vistas previas y la recuperación en k6.
2. **Después:** WebFlux llamando al servicio GPU dentro de Compose. La app se conecta al backend real.
3. **Al final:** campaña k6 pasando por WebFlux, APK en 2 celulares, ensayo de la demo desde otro
   dispositivo y README final.

## Para la defensa (es individual)

Los tres tienen que poder explicar, aunque no lo hayan programado:

- Cómo se reparte la imagen en la GPU: un hilo por píxel, bloques de 16×16, grid 2D, memoria
  constante para la máscara.
- El recorrido de una foto: app → WebFlux → servicio GPU → Storage → feed.
- La cola acotada y por qué se responde 503 en vez de esperar sin límite.
- Los resultados de k6: mediana, p95, procesamientos por segundo y qué pasa en el estrés.
