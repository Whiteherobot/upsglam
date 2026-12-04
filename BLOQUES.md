# Bloques finales: lo que hace única a UPSGlam

La rúbrica ya está cubierta. Estos bloques son para que el pitch no sea «otro Instagram con filtros»:

> **UPSGlam es la red social del campus: solo estudiantes verificados de la UPS, con filtros que
> corren en vivo en una GPU real y que te muestran cuánto tardó cada foto.**

Cada bloque dice quién lo hace y el contrato entre backend y app, para que nadie espere a nadie
(la app arranca con datos falsos que siguen el contrato, como antes). Una rama y un PR por bloque.

| Bloque | Qué | Quién | Esfuerzo |
|---|---|---|---|
| 1 | Sello GPU y Antes/Después en el feed | Jordy (poco) + Andrés | Bajo |
| 2 | Historias de 24 h | Jordy + Andrés | Medio |
| 3 | Comunidad UPS verificada | Jordy + Andrés | Medio |
| 4 | Configuración con identidad | Jordy (poco) + Andrés | Bajo |
| 5 | Carga, despliegue y demo | Michael | Medio |
| 6 | Pitch y ensayo | Los tres | — |

Orden sugerido: 1 y 4 primero (casi todo con datos que ya existen), luego 2 y 3. El 5 va en paralelo.

---

## Bloque 1: sello GPU y Antes/Después en el feed

**Idea:** las métricas dejan de estar escondidas en el modo desarrollador. Cada publicación muestra
un sello «⚡ GPU · 0,3 ms»; al tocarlo se ve el recorrido de la foto. Es la tecnología convertida en
confianza (como el «Verificado en Solana» de Pirwa).

**Jordy** (rama `backend/sello-gpu`)
- Agregar a `Publicacion` (feed, publicación sola, grilla del perfil) los campos `kernel_ms`,
  `gpu_total_ms` y `url_original` (firmada, igual que en Procesamiento). Salen de un join con
  `metricas` y `procesamientos`; no hay tablas nuevas.

**Andrés** (rama `app/sello-gpu`)
- Sello «⚡ GPU · {kernel_ms} ms» en la esquina de cada foto del feed y de la publicación sola.
- Al tocarlo, hoja inferior con el recorrido: tu foto → servicio GPU → bloques 16×16, grid, hilos →
  resultado, con los tiempos (subida, kernel, bajada, total). Reutiliza la pantalla de detalle de
  procesamiento que ya existe.
- **Antes/Después:** mantener presionada la foto (o un deslizador) muestra la original.

## Bloque 2: Historias de 24 h

**Idea:** la cámara en vivo ya se parece a las Historias de Instagram; falta poder publicarlas.
Se toma la foto con un filtro en vivo y va directo a «Tu historia», que desaparece a las 24 h.

**Jordy** (rama `backend/historias`)
- Migración `006_historias.sql` (que se pueda volver a correr):
  ```sql
  create table if not exists historias (
    id uuid primary key default gen_random_uuid(),
    usuario_id uuid not null references perfiles (id) on delete cascade,
    procesamiento_id uuid not null references procesamientos (id) on delete cascade,
    creada timestamptz not null default now(),
    expira timestamptz not null default now() + interval '24 hours'
  );
  create table if not exists historias_vistas (
    historia_id uuid references historias (id) on delete cascade,
    usuario_id uuid references perfiles (id) on delete cascade,
    vista timestamptz not null default now(),
    primary key (historia_id, usuario_id)
  );
  ```
  RLS por dueño, igual que `publicaciones`. La imagen es la del procesamiento (no se vuelve a subir).
- Rutas:

  | Método y ruta | Qué hace |
  |---|---|
  | `POST /historias` | `{procesamiento_id}` → la historia creada |
  | `GET /historias` | Historias vigentes (`expira > now()`), agrupadas por autor, sin bloqueados, las mías primero: `[{autor{…}, todas_vistas, historias:[{id, url_imagen, filtro, kernel_ms, creada}]}]` |
  | `POST /historias/{id}/vista` | Marca como vista (idempotente) |
  | `DELETE /historias/{id}` | Borrar la mía |
  | `GET /historias/{id}/vistas` | Solo el dueño: quién la vio |

- Las vencidas no se borran a mano: el `GET` las filtra. Opcional: un `pg_cron` diario que las limpie.

**Andrés** (rama `app/historias`)
- Fila de círculos arriba del feed: «Tu historia» primero; aro amarillo UPS si hay sin ver y gris si
  ya se vieron.
- Visor a pantalla completa: barras de progreso arriba, 5 s por historia, tocar a la derecha o a la
  izquierda para avanzar o retroceder, mantener para pausar, deslizar hacia abajo para cerrar. Abajo,
  el nombre del filtro y el sello GPU del bloque 1.
- En la cámara en vivo, al disparar: elegir «Tu historia» o «Publicación».
- En mi historia: «Visto por N» con la lista.

## Bloque 3: comunidad UPS verificada

**Idea:** Instagram no sabe quién es estudiante de la U; UPSGlam sí. Es lo que nadie puede copiar.

**Jordy** (rama `backend/comunidad-ups`)
- Solo se registran correos institucionales. **Confirmar el dominio** (estudiantes y docentes de la
  UPS) y validarlo en el trigger `crear_perfil` o en un hook de Auth: otro dominio → error claro.
  Para la demo, dejar una lista de correos permitidos de prueba en una variable de entorno.
- Migración `007_comunidad.sql`: en `perfiles`, `carrera text` y `sede text` (Cuenca, Quito,
  Guayaquil) y una tabla `carreras (clave, nombre, sede)` con las carreras de la UPS.
- `PATCH /me/perfil` acepta `carrera` y `sede`. `GET /feed?alcance=carrera|sede|todos` (por defecto
  `todos`). `Perfil` y `autor` devuelven `carrera` y `sede`.

**Andrés** (rama `app/comunidad-ups`)
- Registro: el campo de correo avisa al momento si el dominio no es de la UPS. Después del registro,
  elegir carrera y sede.
- Insignia en el perfil y junto al nombre en el feed (por ejemplo «Computación · Cuenca»).
- Arriba del feed, selector «Toda la UPS / Mi sede / Mi carrera».

## Bloque 4: configuración con identidad

**Idea:** la pantalla de Configuración hoy solo tiene lo obligatorio. Se suma lo que hace sentir que
la app es tuya y que debajo hay una GPU.

**Jordy** (dentro de cualquiera de sus ramas)
- `GET /me/estadisticas` → `{procesadas, publicadas, kernel_ms_total, gpu_total_ms_total,
  filtro_favorito, likes_recibidos}` (agregados sobre `procesamientos` y `metricas`).

**Andrés** (rama `app/configuracion`)
- Sección **«Tu GPU»**: «Has procesado 42 fotos · 12 ms de GPU en total · tu filtro favorito: Neón».
- **Filtro predeterminado** con el que abre la cámara (guardado en el teléfono).
- **Tema oscuro** (claro / oscuro / del sistema), con la paleta UPS.
- **«Cómo funciona»**: tres pasos ilustrados (tu foto viaja al servidor → la GPU la parte en bloques
  de 16×16 y cada hilo calcula un píxel → vuelve en milisegundos). Sirve también para la defensa.

## Bloque 5: carga, despliegue y demo (Michael)

1. Campaña k6 directa al servicio GPU: bajo, medio, alto y estrés con recuperación. Tablas y gráficas
   en `resultados/`.
2. Compose completo (GPU + backend) con las claves de Jordy y la misma campaña pasando por WebFlux.
3. Demo en la red local: IP fija, firewall abierto y la app en `http://<IP>:8080`.
4. README final con la arquitectura, cómo levantar todo y los resultados.
5. Revisar y fusionar los PR de los bloques 1 a 4.

## Bloque 6: pitch y ensayo (los tres)

Guion de unos 5 minutos:

1. **Problema (30 s):** Instagram no es de la U; no sabes quién es de tu carrera y los filtros son
   cajas negras.
2. **Qué es (30 s):** la frase de arriba.
3. **Demo (2 min):** cámara en vivo con los 8 filtros de la GPU → disparar → historia → otro celular
   la ve y da like en vivo → tocar el sello «⚡ GPU» y mostrar el recorrido.
4. **Ingeniería (1 min):** un hilo por píxel en bloques de 16×16, la cola acotada y k6 **en vivo** con
   48 usuarios mientras la app sigue funcionando: 503 y recuperación sola.
5. **Por qué nosotros (30 s):** comunidad verificada + GPU real + transparencia. Cierre con los
   números de carga.

Ensayo completo con dos celulares (un Android y un iPhone) antes de la presentación.
