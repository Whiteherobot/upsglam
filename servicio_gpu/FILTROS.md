# Filtros en la GPU: qué hace cada uno y cómo se reparte el trabajo

Código: [`app/kernels/filtros.cu`](app/kernels/filtros.cu) (kernels), [`app/gpu.py`](app/gpu.py) (memoria,
transferencias, lanzamientos y medición) y [`app/filtros.py`](app/filtros.py) (parámetros por nivel).
Validación: [`pruebas/test_valores_conocidos.py`](../pruebas/test_valores_conocidos.py) (resultados calculados a mano)
y [`pruebas/test_servicio.py`](../pruebas/test_servicio.py) (equivalencia con NumPy sobre imágenes aleatorias).

## Reparto común a los 8 filtros

| Aspecto | Decisión |
|---|---|
| Unidad de trabajo | **Un hilo calcula un píxel de salida** (sus 3 canales) |
| Bloque | 16 × 16 = **256 hilos** (múltiplo de 32: 8 warps completos) |
| Grid | 2D: `ceil(ancho/16) × ceil(alto/16)` bloques, lo justo para cubrir la imagen |
| Índice global | `x = blockIdx.x·16 + threadIdx.x`, `y = blockIdx.y·16 + threadIdx.y`; píxel en `3·(y·ancho + x)` |
| Hilos sobrantes | Si el ancho o el alto no son múltiplos de 16, el último bloque tiene hilos fuera de la imagen: salen con `if (x >= ancho \|\| y >= alto) return;` sin leer ni escribir |
| Bordes | *Clamp*: un vecino fuera de la imagen toma el píxel más cercano (`limitar()`) |
| Tipos | Entrada y salida `uint8` RGB intercalado. Cálculo en `float32`. Al final, `a_byte()` recorta a [0, 255] y redondea (+0,5) |
| Memoria constante | Máscaras de convolución (`c_mascara`, hasta 15 × 15) y pesos gaussianos (`c_gauss`, hasta 49): todos los hilos de un warp leen el mismo coeficiente a la vez, así que la lectura es un *broadcast* |
| Memoria compartida | Solo en `bilateral_compartida` (Acuarela): tile de 24 × 24 píxeles por bloque |
| Contexto CUDA | Uno solo, creado por el único hilo trabajador de la cola; los kernels se compilan una vez al iniciar |

### Hilos sobrantes en tamaños reales

| Imagen | Grid | Hilos lanzados | Píxeles | Sobrantes |
|---|---|---|---|---|
| 17 × 17 (prueba) | 2 × 2 | 1 024 | 289 | 735 (72 %) |
| 333 × 217 (prueba) | 21 × 14 | 75 264 | 72 261 | 3 003 (4,0 %) |
| 1200 × 900 | 75 × 57 | 1 094 400 | 1 080 000 | 14 400 (1,3 %) |
| 1080 × 1080 | 68 × 68 | 1 183 744 | 1 166 400 | 17 344 (1,5 %) |
| 4032 × 3024 (foto de celular) | 252 × 189 | 12 192 768 | 12 192 768 | 0 |

En fotos reales los sobrantes son pocos. Cada solicitud guarda `hilos_totales` y `pixeles` en sus métricas,
así que la diferencia se puede ver en el historial.

### Transferencias y medición

Por cada solicitud hay **una copia de ida y una de vuelta**, sin importar cuántos kernels use el filtro:

1. `memcpy_htod`: la imagen (`ancho·alto·3` bytes; 3,24 MB en 1200 × 900) y, según el filtro, la máscara
   (`k·k·4` bytes) o los pesos gaussianos (49 · 4 = 196 bytes) a memoria constante.
2. Los kernels: los resultados intermedios se quedan en la GPU, sin volver a la CPU entre etapas.
3. `memcpy_dtoh`: solo la imagen final (`ancho·alto·3` bytes).

Se mide con 4 **eventos CUDA**: `h2d_ms` (1), `kernel_ms` (2, todos los lanzamientos juntos), `d2h_ms` (3) y
`gpu_total_ms`. Se sincroniza con el último evento antes de leer los tiempos. Toda la memoria se libera en un
`finally`, aunque un kernel falle.

## Cada filtro

**Convolución**: el valor de salida es una suma ponderada de los vecinos con una máscara fija.
**Composición**: una fórmula por píxel que mezcla el píxel con algo calculado (color, ruido, figuras, halo),
a veces encadenando varios kernels. En los pipelines, cada etapa usa un lanzamiento con el mismo grid.

| Filtro (app) | Tipo | Kernels (lanzamientos) | Memoria extra en la GPU | Parámetro bajo / medio / alto |
|---|---|---|---|---|
| Suave (`media`) | Convolución k × k | `convolucion_rgb` (1) | máscara en constante | k = 3 / 7 / 15 |
| Nítido (`nitidez`) | Convolución 3 × 3 | `convolucion_rgb` (1) | máscara en constante | a = 0,5 / 1 / 2 |
| Contornos (`laplaciano`) | Convolución 3 × 3 sobre la luminancia | `laplaciano_gris` (1) | — | ganancia 1 / 2 / 4 |
| Graduación UPS (`ups`) | Composición | `graduacion_ups` (1) | — | densidad 0,6 / 1 / 1,5 |
| Acuarela (`acuarela`) | Convolución no lineal (bilateral) iterada + composición | `bilateral_compartida` (n) + `acuarela_compone` (1) | 2 buffers `uint8` | n = 2 / 3 / 5 iteraciones |
| Película (`pelicula`) | Composición con convolución separable | `pelicula_luces`, `desenfoque_h`, `desenfoque_v`, `pelicula_compone` (4) | 3 buffers `float32` | intensidad 0,5 / 0,8 / 1 |
| Glitch VHS (`glitch`) | Composición (muestreo desplazado) | `glitch_vhs` (1) | — | intensidad 0,5 / 1 / 1,6 |
| Neón (`neon`) | Convolución (Sobel) + separable + composición | `neon_bordes`, `desenfoque_h`, `desenfoque_v`, `neon_compone` (4) | 3 buffers `float32` | ganancia 1,5 / 2,5 / 4 |

### Suave (`media`): convolución

- **Fórmula:** cada canal es el promedio de los k × k vecinos (máscara de 1/k² en memoria constante).
- **Resultado esperado:** la imagen se suaviza; una imagen uniforme no cambia (los pesos suman 1).
  Un punto de 90 sobre negro, con k = 3, queda como un cuadrado 3 × 3 de valor 90/9 = **10** (probado).
- **Costo por hilo:** k² lecturas × 3 canales: 9 con k = 3 y 225 con k = 15. Es el filtro que más crece con el nivel.

### Nítido (`nitidez`): convolución

- **Fórmula:** máscara 3 × 3 con centro 1 + 4a y los 4 vecinos −a; los pesos suman 1.
- **Resultado esperado:** resalta los cambios. Un punto de 40 sobre fondo 20 con a = 1 da
  5·40 − 4·20 = **120** en el centro y 5·20 − (40 + 3·20) = **0** en sus 4 vecinos (probado).
  Con valores más extremos el resultado se recorta a [0, 255].

### Contornos (`laplaciano`): convolución sobre la luminancia

- **Fórmula:** |4 vecinos − 4·centro| de la luminancia BT.601 (0,299 R + 0,587 G + 0,114 B), por la ganancia.
  La salida es gris (los 3 canales iguales).
- **Resultado esperado:** negro donde la imagen es uniforme y blanco en los bordes. Un punto de 60 sobre fondo 50
  con ganancia 2 da **80** en el centro y **20** en sus 4 vecinos (probado).

### Graduación UPS (`ups`): composición

- **Fórmula:** primero un tono base: `0,8·píxel + 0,2·(azul·(1 − t) + dorado·t)`, con t = luminancia/255
  (azul UPS Pantone 281 = (0, 32, 91), dorado Pantone 130 = (242, 169, 0)). Encima se mezclan tres capas de figuras:
  confeti, birretes y bokeh. Cada una se dibuja con una función de distancia (SDF) y se mezcla con
  `res·(1 − α) + color·α`.
- **Región afectada:** la imagen se divide en celdas, y un *hash* determinista de la celda decide si tiene figura,
  dónde va y de qué color es. Cada hilo revisa su celda y las 8 vecinas (3 × 3), así que una figura puede cruzar
  el borde de la celda sin cortarse. La misma foto da siempre el mismo resultado.
- **Resultado esperado:** sobre una imagen negra de 512 × 512 en nivel medio, el **93 %** de los píxeles queda
  con el tono base exacto (0, 6, 18) y el resto son figuras; sobre una blanca el tono base es (252, 238, 204)
  (probado). Más densidad, más figuras.

### Acuarela (`acuarela`): bilateral iterado y composición

- **Etapa 1, `bilateral_compartida` (n veces):** promedio 9 × 9 con pesos que bajan con la distancia y con la
  diferencia de color. Suaviza las zonas parejas y conserva los bordes. Cada bloque copia a **memoria compartida**
  su tile de 16 × 16 más un halo de 4 píxeles (24 × 24 × 3 = 1 728 bytes): los 256 hilos cargan los 576 píxeles
  en 3 vueltas, esperan en `__syncthreads()` y cada uno hace sus 81 lecturas desde la memoria compartida. Los hilos
  sobrantes **ayudan a cargar el tile antes de salir**: si salieran antes de `__syncthreads()`, el bloque quedaría
  con datos sin cargar.
- **Etapa 2, `acuarela_compone`:** oscurece donde hay borde (Sobel) para simular pigmento acumulado, aclara el
  resto y multiplica por una textura de papel (ruido interpolado).
- **Resultado esperado:** manchas planas de color con bordes más oscuros y textura de papel.

### Película (`pelicula`): composición con convolución separable

- **Etapas:** `pelicula_luces` saca las luces de más del 70 % de luminancia → `desenfoque_h` y `desenfoque_v`
  (gaussiana separable, pesos en memoria constante, σ proporcional al tamaño de la foto) → `pelicula_compone`
  aplica curva cálida, el halo naranja (halación), viñeta y grano determinista, mezclados con la intensidad.
- **Por qué separable:** una gaussiana de radio r cuesta 2·(2r + 1) lecturas por píxel en vez de (2r + 1)².
  Con r = 24 son 98 lecturas en vez de 2 401.
- **Resultado esperado:** tonos cálidos, bordes de la foto más oscuros, brillo naranja alrededor de las luces y grano.

### Glitch VHS (`glitch`): composición

- **Fórmula:** cada hilo decide de dónde leer: franjas horizontales desplazadas, una ondulación y bloques corridos.
  Lee R, G y B desde posiciones distintas (aberración cromática) y mezcla el color a lo largo de 9 píxeles.
  Después agrega estática, *scanlines* (filas al 72 %) y bloques con color cuantizado. Todo sale de un *hash*
  determinista con semilla fija.
- **Resultado esperado:** cinta VHS dañada; con intensidad alta hay más franjas y más bloques.

### Neón (`neon`): Sobel, desenfoque separable y composición

- **Etapas:** `neon_bordes` calcula el gradiente de Sobel 3 × 3 y lo convierte a un color según su dirección
  (tono HSV) y a un brillo según su magnitud → `desenfoque_h` y `desenfoque_v` sacan el halo → `neon_compone`
  suma el color y 1,8 veces el halo.
- **Resultado esperado:** fondo negro y bordes de colores que brillan. Una imagen uniforme sale **negra** (probado).

## Pruebas de lo anterior

| Qué se comprueba | Prueba |
|---|---|
| Valores calculados a mano (Suave, Nítido, Contornos, Neón, regla de mezcla y región de UPS) | `test_valores_conocidos.py` |
| Grid, hilos sobrantes y que no quede píxel sin calcular (imagen 17 × 17, grid 2 × 2) | `test_valores_conocidos.py` |
| Los 8 filtros contra una referencia NumPy en imágenes aleatorias de tamaño impar | `test_servicio.py` |
| Número de lanzamientos por filtro (`acuarela` 4 en nivel medio, `pelicula` 4, `neon` 4, `glitch` 1, `ups` 1) | `test_servicio.py` |

```bash
.venv/bin/pytest -q pruebas     # necesita la GPU; sin ella las pruebas se saltan con el diagnóstico
```
