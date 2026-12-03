# UPSGlam · app Flutter

App de Android (APK) y iPhone con el mismo código. Riverpod 2 + GoRouter + Supabase Auth +
WebFlux por HTTP. Mientras el backend no esté, corre con **datos falsos** que siguen el contrato de
`REPARTO.md`.

## Requisitos (probado en macOS; sirve igual en Linux)

| Herramienta | Versión |
|---|---|
| Flutter | 3.44.x stable (`flutter --version`) |
| JDK | **17** (AGP 9 no compila con JDK más nuevos que el que trae Android Studio). Si `flutter doctor -v` muestra otro: `flutter config --jdk-dir <ruta del JDK 17>` |
| Android SDK | 36, con licencias aceptadas (`flutter doctor --android-licenses`) |
| iPhone (opcional) | Mac con Xcode; iOS mínimo 15 |

En Arch/CachyOS: `sudo pacman -S jdk17-openjdk` y Flutter desde el tarball oficial o `fvm`.

## Correr

```bash
cd app
flutter pub get
flutter run                                   # datos falsos, sin backend
cp config/dev.json.example config/dev.json    # cuando Jordy pase las claves de Supabase
flutter run --dart-define-from-file=config/dev.json
```

`config/dev.json` no se sube (está en `.gitignore`). Sin `SUPABASE_URL` y `SUPABASE_ANON_KEY`
(clave publicable) la app entra en modo de prueba: cualquier correo con contraseña de 8+ caracteres
inicia sesión y arriba sale una franja amarilla.

La URL de WebFlux (`http://<IP>:8080`) se cambia en **Configuración → Servidor** y queda guardada en
el teléfono; "Guardar y probar" llama a `GET /api/salud`.

## Comprobar antes de un PR

```bash
flutter analyze          # sin avisos
flutter test             # 49 pruebas: contrato con el backend, cámara híbrida, editor con Aplicar, publicar, comentarios en vivo, perfil
flutter build apk --release
```

## Estructura

```text
lib/
  config/        AppConfig (dart-define) y tema
  models/        Filtro, Procesamiento, MetricasGpu, Publicacion, Perfil, Comentario, ErrorApi
  services/      AuthServicio (Supabase / falso), Repositorio (API / falso)
  providers/     preferencias, URL de la API, sesión, Dio y repositorio
  controllers/   lógica por pantalla (AsyncNotifier)
  screens/       una carpeta por funcionalidad
  widgets/common EstadoVista (cargando / vacío / error / sin conexión) y textos de error
  routes/        AppRoutes y GoRouter con redirección por sesión
  l10n/          textos en app_es.arb
```

## Cámara en vivo (deslizar el feed a la derecha)

Como las Historias de Instagram: cámara a pantalla completa, los filtros pasan por dentro del aro
del disparador y tocar el del centro toma la foto. Es **híbrida**:

1. La vista se tiñe al instante en el teléfono (`AppFiltros.aproximacion`), sin esperar a nadie.
2. Cada 1,5 s un fotograma de 256 px va a `POST /api/vistas-previas` (WebFlux lo reenvía al GPU) y
   las burbujas del carrusel pasan a ser **las reales del kernel**. Nunca hay dos en vuelo.
3. Al disparar, la foto completa va al editor con el filtro ya enviado a `POST /procesamientos`.

**Para Michael:** no hay que tocar la app. En cuanto `POST /api/v1/vistas-previas` del GPU responda
`[{"filtro": "ups", "imagen_base64": "…"}]`, las burbujas cambian solas. Mientras responda error
(hoy WebFlux devuelve 502 `gpu_fallo`), la app sigue con la aproximación y reintenta cada 10 s.
Con el modo desarrollador activo, arriba a la derecha se ve `GPU · 38 ms` (vivo) o `Sin GPU · local`.
Para pasar a la nube solo se cambia la URL en Configuración → Servidor.

El simulador de iPhone no tiene cámara: ahí sale una imagen de prueba (franja "Sin cámara").
La cámara real se prueba en un teléfono.

## Errores que la app distingue

Salen del campo `error` del cuerpo (mismo formato del servicio GPU), así que WebFlux debe reenviarlo
igual: `imagen_muy_grande` (413, con `max_lado`), `archivo_muy_grande` (413), `no_es_imagen` /
`formato_no_soportado` (415), `filtro_no_permitido` / `nivel_no_permitido` (422), `cola_llena`
(503 con `Retry-After`), `sin_gpu` (503), y además 401 (sesión vencida), sin red y tiempo agotado
(30 s, igual que `ESPERA_MAX_S`).

## Integración con el backend (rama integracion/backend-front-v1)

La app ya sigue `backend/API.md`: mismos campos, mismos códigos de error (incluidos `tiempo_agotado`,
`gpu_no_disponible`, `ya_publicada`, `no_permitido`), feed de 20 en 20 con `?antes=` y `servicio_ms` en
las métricas. `test/contrato_backend_test.dart` comprueba todo eso con las respuestas de ese archivo.

Para usar el backend real: copiar `config/dev.json.example` a `config/dev.json`, pegar la clave
**publicable** de Supabase (no la secreta) y correr con `--dart-define-from-file=config/dev.json`.

**Lo que la app usa y el backend todavía no tiene** (hasta entonces esas pantallas muestran error):

| Ruta | Pantalla | Nota |
|---|---|---|
| `GET /publicaciones/{id}` | Publicación sola, cabecera de comentarios | `PublicacionRepositorio.porId` ya existe; falta la ruta |
| `GET /perfiles/{id}/publicaciones` | Grilla del perfil | |
| `PATCH /me/perfil` (multipart, `avatar` opcional) | Editar perfil | Estaba en el contrato del REPARTO |
| `GET /me/actividad` | Actividad | Estaba en el contrato |
| `POST /reportes` | Reportar publicación o perfil | La tabla `reportes` exige `publicacion_id`: reportar un perfil no cabe |
| `POST` y `DELETE /bloqueos/{usuario}`, `GET /me/bloqueos` | Bloquear y lista de bloqueados | |
| `DELETE /me` | Eliminar cuenta | |
| `POST /vistas-previas` | Miniaturas reales del carrusel y de la cámara en vivo | De Michael; sin ella se usa una aproximación local |

Campos que faltan en las respuestas: `publicacion_id` y `url_original` en Procesamiento (sin ellos el
historial marca todo "Sin publicar" y "Antes" muestra el resultado), y `bloqueado` en Perfil.

## Para Jordy: dónde conectar

Todo pasa por `lib/services/repositorio_api.dart`: cada método tiene arriba la ruta que llama.
Las marcadas **(propuesta)** no estaban en el contrato del REPARTO: `GET /publicaciones/{id}`,
`GET /perfiles/{id}/publicaciones` y `GET /me/bloqueos`. Si las nombras distinto, solo cambia esa
línea. Los avisos en vivo están en `lib/services/tiempo_real.dart` (Realtime en `comentarios` y
`likes`).

## Para Jordy: campos que la app espera

Propuesta para cerrar el contrato (snake_case):

- Publicación: `id, autor{id, usuario, nombre, avatar_url}, procesamiento_id, url_imagen, filtro,
  descripcion, creada, likes, comentarios, me_gusta`.
- Procesamiento: lo mismo que el servicio GPU (`id, estado, filtro, nivel, ancho, alto,
  metricas_gpu, url_resultado`) más `creado`.
- Comentario: `id, publicacion_id, autor{…}, texto, creado`.
- Procesamiento además: `url_original` (Antes/Después) y `publicacion_id` si se publicó.
- Perfil además: `bio, publicaciones, bloqueado`.
- Actividad: `id, tipo (like | comentario | procesamiento_listo | procesamiento_fallido), fecha,
  autor{…}?, texto?, publicacion_id?, procesamiento_id?, url_miniatura?`.
- Vistas previas (Michael): `[{"filtro": "ups", "imagen_base64": "…"}]`.
