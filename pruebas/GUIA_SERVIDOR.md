# Lo que hay que correr en el servidor (laptop de Michael)

Todo se corre en la laptop con la GPU, con `docker compose` levantado. Las pruebas de carga van contra
`localhost`, no por el túnel: así se mide el sistema y no el internet. Tiempo total: alrededor de 1 h,
casi todo esperando. Antes de la campaña va un cambio chico de código (al final de esta guía).

**Mientras corre la campaña nadie usa la app**, porque cada uso entra en la medición.

## 0. Preparar (una vez, ~5 min)

```bash
git fetch && git checkout docs/despliegue-reproducible && git pull
docker compose up --build -d && docker compose ps            # los dos servicios en "healthy"
curl -s localhost:8080/api/salud                              # estado ok, GPU y base de datos ok

sudo pacman -S k6                                             # o: yay -S k6-bin
.venv/bin/pip install matplotlib                              # para tablas y gráficas
export PYTHON=$PWD/.venv/bin/python
```

`app/config/dev.json` debe existir: de ahí salen `SUPABASE_URL` y la clave publicable para iniciar sesión.

Cuentas para la carga por WebFlux: dos cuentas reales de la app, de dos personas distintas.

```bash
cp pruebas/k6/cuentas.example.json pruebas/k6/cuentas.json   # está en .gitignore: no se sube
# completar correo y contraseña de las dos cuentas
```

## 1. Ficha del equipo (1 min)

```bash
scripts/info_entorno.sh > resultados/entorno.txt
```

Con esto se completa la fila de Docker y NVIDIA Container Toolkit en `DESPLIEGUE.md`.

## 1b. Pruebas de los filtros (2 min)

```bash
.venv/bin/pytest -q pruebas 2>&1 | tee resultados/pytest.txt
```

Incluye `test_valores_conocidos.py`: valores calculados a mano para Suave, Nítido, Contornos, Neón y UPS, con una
imagen de 17×17 que deja hilos sobrantes. Si alguna falla, mandar `resultados/pytest.txt`.

## 2. Prueba corta por WebFlux antes de la campaña (2 min)

```bash
REPETICIONES=1 NIVELES=bajo pruebas/k6/campana.sh backend
```

Revisar en `resultados/<fecha>-backend/rep1/bajo.txt` que todos los `checks` estén en 100 % y que
`resultados/<fecha>-backend/rep1/tabla.md` tenga procesadas/s mayores que cero. Si el setup falla al iniciar
sesión, el mensaje dice con qué cuenta.

Anotar las **procesadas/s** de esa prueba. Cada procesamiento por WebFlux sube a Supabase Storage la foto de
prueba (320 px, 23 KB) y su resultado: unos **45 KB**. La campaña completa por backend tiene unos 1 275 s de
carga (3 repeticiones de ~425 s), así que deja aproximadamente:

```text
MB ≈ procesadas/s × 1275 × 0,045        (por ejemplo, 10/s → ~570 MB)
```

El plan gratis de Supabase tiene **1 GB** de Storage. Mirar en el panel (Settings → Usage) cuánto hay ya
ocupado: si lo ocupado más la estimación pasa de ~900 MB, correr el paso 4 con `REPETICIONES=2` y avisar.

## 3. Campaña directa al servicio GPU, repetida (~25 min)

```bash
pruebas/k6/campana.sh directo          # 3 repeticiones de bajo, medio, alto y estrés
```

## 4. Campaña a través de WebFlux, repetida (~25 min)

Es la que pide la rúbrica: usuarios autenticados por la API que usa la app. Por cada procesamiento descarga el
resultado, verifica que sea de quien lo pidió y que sea un JPEG igual al de referencia, y cada 5 iteraciones
comprueba que la otra cuenta no pueda verlo (404).

```bash
pruebas/k6/campana.sh backend
```

Al terminar, cada campaña imprime su tabla por repetición y `repeticiones.md`, con la media ± la desviación
estándar.

## 5. Evidencias del servicio (1 min)

```bash
docker compose logs --no-color servicio-gpu > resultados/logs_servicio_gpu.txt
docker compose logs --no-color backend      > resultados/logs_backend.txt
```

## 6. Devolver los resultados

`resultados/` está en `.gitignore`, así que hay que forzar el `add`:

```bash
git checkout -b pruebas/campanas
git add -f resultados/entorno.txt resultados/pytest.txt resultados/*-directo resultados/*-backend resultados/logs_*.txt
git commit -m "test: campañas k6 directa y por WebFlux con 3 repeticiones"
git push -u origin pruebas/campanas
```

## Antes del paso 3: cambio de código pendiente en el servicio GPU

La rúbrica pide "registros por solicitud identificable que prueben el lanzamiento de los kernels propios".
Hoy `servicio_gpu/app/cola.py` no escribe nada por solicitud. Basta una línea de log en `_trabajador`
cuando la solicitud pasa a `completada` (y otra cuando pasa a `fallida`), con: `id`, filtro, nivel, ancho×alto,
kernels lanzados, bloque, grid, `kernel_ms` y `gpu_total_ms`. Después, `docker compose up --build -d`.
Así los logs del paso 5 traen cada solicitud de la campaña y se pueden cruzar por `id` con el historial.
