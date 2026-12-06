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
flutter test             # 62 pruebas: contrato con el backend, cámara (filtros en vivo y GPU), editor con Aplicar, publicar, comentarios en vivo, perfil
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
del disparador y tocar el del centro toma la foto. Tiene dos GPU con papeles distintos:

1. **Visor en vivo, en la GPU del teléfono.** Los 8 filtros están portados a shaders GLSL
   (`app/shaders/*.frag`, uno por kernel de `servicio_gpu/app/kernels/filtros.cu`) y se aplican a la
   cámara con `ImageFilter.shader` (`lib/screens/camara/vista_filtrada.dart`). El filtro se ve a
   pantalla completa, a la velocidad de la cámara, y cambiarlo es inmediato, como en Instagram.
   "Graduación UPS" deja caer el confeti y "Glitch VHS" tiembla. Solo es vista previa: **nunca se
   envía ni se publica**. Sin Impeller (pruebas, teléfonos viejos) la vista usa un tinte aproximado
   (`AppFiltros.aproximacion`).
2. **Burbujas, en la GPU del servidor.** Cada 1,5 s un fotograma de 256 px va a
   `POST /api/vistas-previas` (WebFlux lo reenvía al GPU) y las burbujas del carrusel pasan a ser
   **las reales del kernel PyCUDA**. Nunca hay dos en vuelo.
3. **La foto, en PyCUDA.** Al disparar, la foto completa va al editor con el filtro ya enviado a
   `POST /procesamientos`. Ese resultado es el que se guarda en Storage, registra sus métricas
   (bloque, grid, hilos, tiempo de kernel) y se publica.

Por qué así: mandar cada cuadro al servidor (túnel + red + kernel) toma 200–500 ms, o sea 2–5
cuadros por segundo con retraso. El visor en el teléfono da la experiencia de Instagram y la
rúbrica se cumple igual, porque todo lo que se procesa, se mide y se publica sale de PyCUDA.

**Para Michael:** el endpoint `POST /api/v1/vistas-previas` del GPU ya responde el formato que consume
la app: una lista de objetos `{"filtro", "nombre", "imagen_base64"}` en el orden de los 8 filtros.
Las burbujas cambian a las miniaturas reales; si el servicio falla, la app sigue con la aproximación
y reintenta cada 10 s.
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

El backend ya cubre todas las rutas del contrato y los campos que consume la app.

## Integración en la app

Las llamadas pasan por `lib/services/repositorio_api.dart`; cada método documenta la ruta de WebFlux.
El backend ya implementa las rutas y campos del contrato. Los avisos en vivo están en
`lib/services/tiempo_real.dart` (Realtime en `comentarios` y `likes`).

## Campos que la app consume

El contrato usa `snake_case`:

- Publicación: `id, autor{id, usuario, nombre, avatar_url}, procesamiento_id, url_imagen, filtro,
  descripcion, creada, likes, comentarios, me_gusta`.
- Procesamiento: lo mismo que el servicio GPU (`id, estado, filtro, nivel, ancho, alto,
  metricas_gpu, url_resultado`) más `creado`.
- Comentario: `id, publicacion_id, autor{…}, texto, creado`.
- Procesamiento además: `url_original` (Antes/Después) y `publicacion_id` si se publicó.
- Perfil además: `bio, publicaciones, bloqueado`.
- Actividad: `id, tipo (like | comentario | procesamiento_listo | procesamiento_fallido), fecha,
  autor{…}?, texto?, publicacion_id?, procesamiento_id?, url_miniatura?`.
- Vistas previas (Michael): lista de 8 elementos `{"filtro", "nombre", "imagen_base64"}`.
