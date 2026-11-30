# Servicio GPU de UPSGlam. Imagen "devel" porque PyCUDA compila los kernels con nvcc al iniciar.
FROM nvidia/cuda:12.8.1-devel-ubuntu24.04

ENV DEBIAN_FRONTEND=noninteractive PYTHONUNBUFFERED=1 PIP_NO_CACHE_DIR=1
RUN apt-get update && apt-get install -y --no-install-recommends \
        python3 python3-venv python3-dev fonts-dejavu-core curl \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /srv
RUN python3 -m venv /opt/venv
ENV PATH="/opt/venv/bin:$PATH"
COPY requirements.txt .
RUN pip install -r requirements.txt

COPY app ./app
EXPOSE 8000
HEALTHCHECK --interval=15s --timeout=5s --start-period=40s \
    CMD curl -fs http://localhost:8000/api/v1/salud || exit 1
# Un solo proceso: el contexto CUDA vive en el hilo trabajador de la cola.
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000", "--workers", "1"]
