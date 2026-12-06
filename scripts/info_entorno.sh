#!/usr/bin/env sh
# Ficha del equipo donde se despliega UPSGlam (para DESPLIEGUE.md y el informe).
# Uso: scripts/info_entorno.sh > resultados/entorno.txt
sec() { printf '\n== %s ==\n' "$1"; }
ver() { command -v "$1" >/dev/null 2>&1 && "$@" 2>&1 | head -n 1 || echo "$1: no instalado"; }

sec Fecha;              date '+%Y-%m-%d %H:%M:%S %z'
sec "Sistema operativo"; grep PRETTY_NAME /etc/os-release 2>/dev/null; uname -srm
sec CPU;                lscpu 2>/dev/null | grep -E 'Model name|^CPU\(s\)|Thread\(s\) per core|Core\(s\) per socket'
sec RAM;                free -h 2>/dev/null | head -n 2
sec GPU;                nvidia-smi --query-gpu=name,memory.total,driver_version,compute_cap --format=csv,noheader 2>&1
                        nvidia-smi 2>/dev/null | grep -o 'CUDA Version: [0-9.]*'
sec "CUDA del anfitrión"; command -v nvcc >/dev/null 2>&1 && nvcc --version | grep release || echo "nvcc: no instalado"
sec Docker;             ver docker --version; ver docker compose version
sec "NVIDIA Container Toolkit"; ver nvidia-ctk --version
sec cloudflared;        ver cloudflared --version
sec "Dentro de los contenedores"
docker compose exec -T servicio-gpu sh -c 'python3 --version; python3 -c "import pycuda, numpy; print(\"PyCUDA\", pycuda.VERSION_TEXT, \"| NumPy\", numpy.__version__)"' 2>&1
docker compose exec -T backend java -version 2>&1 | head -n 1
sec Commit;             git rev-parse --short HEAD 2>/dev/null
