#!/usr/bin/env bash
# Campaña de carga completa: bajo, medio, alto y estrés con recuperación.
# Uso: pruebas/k6/campana.sh directo                      (servicio GPU en :8000)
#      TOKEN=<JWT> pruebas/k6/campana.sh backend          (a través de WebFlux en :8080)
# Deja todo en resultados/<fecha>-<modo>/ y al final arma tablas y gráficas.
set -euo pipefail
cd "$(dirname "$0")"
MODO="${1:-directo}"
if [ "$MODO" = "backend" ]; then BASE="${BASE:-http://localhost:8080}"; else BASE="${BASE:-http://localhost:8000}"; fi
SALIDA="../../resultados/$(date +%Y%m%d-%H%M%S)-$MODO"
mkdir -p "$SALIDA"

# Bloque 1 - Condiciones de la corrida
{
  echo "fecha: $(date -Iseconds)"; echo "modo: $MODO"; echo "base: $BASE"
  nvidia-smi --query-gpu=name,driver_version,memory.used,utilization.gpu --format=csv,noheader
  nvidia-smi --query-compute-apps=process_name,used_memory --format=csv,noheader
} > "$SALIDA/condiciones.txt"
curl -s "${BASE}/api/$([ "$MODO" = backend ] && echo salud || echo v1/salud)" > "$SALIDA/salud.json" || true

# Bloque 2 - Un nivel por corrida, con 10 s de pausa para que la cola se vacíe
for nivel in bajo medio alto estres; do
  echo "== $nivel"
  k6 run -q -e NIVEL="$nivel" -e MODO="$MODO" -e BASE="$BASE" -e TOKEN="${TOKEN:-}" -e FOTO=foto.jpg \
    --summary-export "$SALIDA/$nivel.json" carga.js > "$SALIDA/$nivel.txt" 2>&1 || echo "  (algún umbral no se cumplió, ver $nivel.txt)"
  sleep 10
done

# Bloque 3 - Tablas y gráficas
"${PYTHON:-python3}" resumen.py "$SALIDA"   # necesita matplotlib
