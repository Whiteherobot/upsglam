#!/usr/bin/env bash
# Campaña de carga completa: bajo, medio, alto y estrés con recuperación, repetida.
# Uso: pruebas/k6/campana.sh directo          (servicio GPU en :8000)
#      pruebas/k6/campana.sh backend          (a través de WebFlux en :8080, lo que usa la app)
# Variables:
#   REPETICIONES  cuántas veces se repite la campaña completa (por defecto 3)
#   NIVELES       qué niveles correr (por defecto "bajo medio alto estres")
#   Modo backend: CUENTAS (por defecto pruebas/k6/cuentas.json, al menos 2 cuentas), SUPABASE_URL y
#   SUPABASE_ANON_KEY. Si no se dan, se leen de app/config/dev.json. Con TOKEN=<JWT> usa una sola cuenta.
# Deja todo en resultados/<fecha>-<modo>/rep<N>/ y al final arma tablas, gráficas y repeticiones.md.
set -euo pipefail
cd "$(dirname "$0")"
MODO="${1:-directo}"
REPETICIONES="${REPETICIONES:-3}"
NIVELES="${NIVELES:-bajo medio alto estres}"
if [ "$MODO" = "backend" ]; then
  BASE="${BASE:-http://localhost:8080}"; SALUD="$BASE/api/salud"
  # Foto chica: cada procesamiento sube original y resultado a Supabase Storage (plan Free, 1 GB).
  FOTO="${FOTO:-foto_backend.jpg}"
  if [ -z "${TOKEN:-}" ]; then
    CUENTAS="${CUENTAS:-cuentas.json}"
    [ -f "$CUENTAS" ] || { echo "Falta pruebas/k6/$CUENTAS (copiar cuentas.example.json y completar)"; exit 1; }
    CONFIG=../../app/config/dev.json
    leer() { python3 -c "import json;print(json.load(open('$CONFIG'))['$1'])"; }
    SUPABASE_URL="${SUPABASE_URL:-$(leer SUPABASE_URL)}"
    SUPABASE_ANON_KEY="${SUPABASE_ANON_KEY:-$(leer SUPABASE_ANON_KEY)}"
  fi
else
  BASE="${BASE:-http://localhost:8000}"; SALUD="$BASE/api/v1/salud"; FOTO="${FOTO:-foto.jpg}"
fi
RAIZ="../../resultados/$(date +%Y%m%d-%H%M%S)-$MODO"

# Bloque 1 - El servicio tiene que estar sano antes de empezar
curl -fs "$SALUD" > /dev/null || { echo "El servicio no responde en $SALUD"; exit 1; }

for rep in $(seq 1 "$REPETICIONES"); do
  SALIDA="$RAIZ/rep$rep"
  mkdir -p "$SALIDA"
  echo "#### Repetición $rep de $REPETICIONES -> $SALIDA"

  # Bloque 2 - Condiciones de la corrida
  {
    echo "fecha: $(date -Iseconds)"; echo "modo: $MODO"; echo "base: $BASE"; echo "foto: $FOTO"
    echo "repeticion: $rep de $REPETICIONES"; echo "commit: $(git rev-parse --short HEAD 2>/dev/null || echo '?')"
    nvidia-smi --query-gpu=name,driver_version,memory.used,utilization.gpu --format=csv,noheader || true
    nvidia-smi --query-compute-apps=process_name,used_memory --format=csv,noheader || true
  } > "$SALIDA/condiciones.txt"
  # La GPU debe estar libre: nvidia-smi mide el uso de todo el dispositivo, no por proceso.
  OTRAS=$(nvidia-smi --query-compute-apps=process_name --format=csv,noheader 2>/dev/null | grep -v python || true)
  [ -n "$OTRAS" ] && echo "  AVISO: otras apps usan la GPU, ciérralas antes de medir:" && echo "$OTRAS"
  curl -s "$SALUD" > "$SALIDA/salud.json" || true

  # Bloque 3 - Un nivel por corrida, con 10 s de pausa para que la cola se vacíe.
  # Mientras tanto se guarda el uso de la GPU cada segundo (evidencia y relación GPU vs tiempo completo).
  nvidia-smi --query-gpu=timestamp,utilization.gpu,memory.used --format=csv -l 1 > "$SALIDA/gpu_uso.csv" 2>/dev/null &
  MONITOR=$!
  for nivel in $NIVELES; do
    echo "== $nivel"
    k6 run -q -e NIVEL="$nivel" -e MODO="$MODO" -e BASE="$BASE" -e FOTO="$FOTO" -e TOKEN="${TOKEN:-}" \
      -e CUENTAS="${CUENTAS:-}" -e SUPABASE_URL="${SUPABASE_URL:-}" -e SUPABASE_ANON_KEY="${SUPABASE_ANON_KEY:-}" \
      --summary-export "$SALIDA/$nivel.json" carga.js > "$SALIDA/$nivel.txt" 2>&1 \
      || echo "  (algún umbral no se cumplió, ver $nivel.txt)"
    # k6 exporta setup_data (tokens de las cuentas de prueba): no deben quedar en el repo.
    "${PYTHON:-python3}" -c 'import json,sys; f=sys.argv[1]; d=json.load(open(f)); d.pop("setup_data",None); json.dump(d,open(f,"w"),indent=4)' "$SALIDA/$nivel.json" || true
    sleep 10
  done
  kill "$MONITOR" 2>/dev/null || true
done

# Bloque 4 - Tablas y gráficas de cada repetición y la tabla con media ± desviación
"${PYTHON:-python3}" resumen.py "$RAIZ"   # necesita matplotlib
# Enlace fijo que usa el informe: resultados/ultima-directo o resultados/ultima-backend
ln -sfn "$(basename "$RAIZ")" "../../resultados/ultima-$MODO"
