"""Servicio REST de filtros en GPU para UPSGlam (FastAPI).

Lo consume el backend WebFlux por nombre de servicio en Compose (http://servicio-gpu:8000).
Arranque: uvicorn app.main:app --host 0.0.0.0 --port 8000 --workers 1
(un solo proceso: el contexto CUDA vive en el hilo trabajador de la cola).
"""
import base64
import io
import os
import time
from pathlib import Path

import numpy as np
from fastapi import FastAPI, File, Form, Query, UploadFile
from fastapi.responses import FileResponse, JSONResponse, Response
from PIL import Image, ImageOps, UnidentifiedImageError

from .cola import ColaLlena, GestorGPU
from .filtros import FILTROS, NIVELES

MAX_MB = float(os.getenv("MAX_MB", "15"))
MAX_LADO = int(os.getenv("MAX_LADO", "4096"))
MIN_LADO = 16
COLA_MAX = int(os.getenv("COLA_MAX", "8"))
ESPERA_MAX_S = float(os.getenv("ESPERA_MAX_S", "30"))
FORMATOS = {"JPEG", "PNG", "WEBP"}
Image.MAX_IMAGE_PIXELS = MAX_LADO * MAX_LADO * 2  # corta "bombas" de descompresión

app = FastAPI(title="UPSGlam · servicio GPU", version="0.1.0")
gestor = GestorGPU(cola_max=COLA_MAX)


def error(codigo_http: int, codigo: str, mensaje: str, **extra) -> JSONResponse:
    return JSONResponse(status_code=codigo_http,
                        content={"error": codigo, "mensaje": mensaje, **extra})


def sin_gpu() -> JSONResponse:
    return error(503, "sin_gpu", "El servicio no tiene GPU disponible y no procesa en CPU.",
                 diagnostico=gestor.diagnostico)


def leer_imagen(datos: bytes) -> np.ndarray | JSONResponse:
    if not datos:
        return error(422, "imagen_vacia", "No llegó ninguna imagen.")
    if len(datos) > MAX_MB * 2**20:
        return error(413, "archivo_muy_grande", f"La imagen supera {MAX_MB:g} MB.", max_mb=MAX_MB)
    try:
        with Image.open(io.BytesIO(datos)) as img:
            if img.format not in FORMATOS:
                return error(415, "formato_no_soportado", f"Formato {img.format} no soportado.",
                             permitidos=sorted(FORMATOS))
            if max(img.size) > MAX_LADO:
                return error(413, "imagen_muy_grande",
                             f"La imagen mide {img.width}x{img.height}; el máximo es {MAX_LADO} px por lado.",
                             max_lado=MAX_LADO, ancho=img.width, alto=img.height)
            img = ImageOps.exif_transpose(img).convert("RGB")
            matriz = np.ascontiguousarray(np.asarray(img, dtype=np.uint8))
    except (UnidentifiedImageError, Image.DecompressionBombError, OSError, SyntaxError):
        return error(415, "no_es_imagen", "El archivo no es una imagen válida.")
    if min(matriz.shape[:2]) < MIN_LADO:
        return error(422, "imagen_muy_chica", f"La imagen debe medir al menos {MIN_LADO} px por lado.")
    return matriz


@app.get("/api/v1/salud")
def salud():
    if not gestor.hay_gpu:
        return sin_gpu()
    return {"estado": "ok", "gpu": gestor.info_gpu, "cola": gestor.estado_cola(),
            "limites": {"max_mb": MAX_MB, "max_lado": MAX_LADO, "min_lado": MIN_LADO,
                        "formatos": sorted(FORMATOS)}}


@app.get("/api/v1/filtros")
def filtros():
    return [{"clave": f.clave, "nombre": f.nombre_app, "descripcion": f.descripcion,
             "niveles": list(NIVELES), "parametros": f.niveles} for f in FILTROS.values()]


@app.post("/api/v1/solicitudes")
def crear_solicitud(imagen: UploadFile = File(...), filtro: str = Form(...),
                    nivel: str = Form("medio"),
                    esperar: bool = Query(False, description="true: responde cuando termina")):
    t0 = time.perf_counter()
    if not gestor.hay_gpu:
        return sin_gpu()
    if filtro not in FILTROS:
        return error(422, "filtro_no_permitido", f"Filtro '{filtro}' no existe.",
                     permitidos=list(FILTROS))
    if nivel not in NIVELES:
        return error(422, "nivel_no_permitido", f"Nivel '{nivel}' no existe.", permitidos=list(NIVELES))

    datos = imagen.file.read(int(MAX_MB * 2**20) + 1)
    matriz = leer_imagen(datos)
    if isinstance(matriz, JSONResponse):
        return matriz
    t_decod = (time.perf_counter() - t0) * 1000

    try:
        s = gestor.encolar(matriz, filtro, nivel)
    except ColaLlena:
        return JSONResponse(status_code=503, headers={"Retry-After": "2"},
                            content={"error": "cola_llena",
                                     "mensaje": "La GPU está ocupada; reintentar en unos segundos.",
                                     "cola": gestor.estado_cola()})
    s.tiempos_ms["recepcion_validacion"] = round(t_decod, 3)

    if esperar:
        if not s.terminada.wait(ESPERA_MAX_S):
            return JSONResponse(status_code=202, content=s.vista())  # sigue en curso: consultar por ID
        return JSONResponse(status_code=200 if s.estado == "completada" else 500, content=s.vista())
    return JSONResponse(status_code=202, content=s.vista(),
                        headers={"Location": f"/api/v1/solicitudes/{s.id}"})


@app.post("/api/v1/vistas-previas")
def vistas_previas(imagen: UploadFile = File(...), lado: int = Form(256)):
    if not gestor.hay_gpu:
        return sin_gpu()
    if not 64 <= lado <= 512:
        return error(422, "lado_no_permitido", "El lado debe estar entre 64 y 512 px.",
                     lado_minimo=64, lado_maximo=512)
    datos = imagen.file.read(int(MAX_MB * 2**20) + 1)
    matriz = leer_imagen(datos)
    if isinstance(matriz, JSONResponse):
        return matriz
    try:
        s = gestor.encolar(matriz, "media", "medio", tipo="vistas_previas", lado=lado)
    except ColaLlena:
        return JSONResponse(status_code=503, headers={"Retry-After": "2"},
                            content={"error": "cola_llena",
                                     "mensaje": "La GPU está ocupada; reintentar en unos segundos.",
                                     "cola": gestor.estado_cola()})
    if not s.terminada.wait(ESPERA_MAX_S):
        return error(504, "tiempo_agotado", "La GPU no terminó de procesar las vistas previas a tiempo.")
    if s.estado != "completada":
        return error(500, "fallo_gpu", s.error or "Falló el procesamiento en la GPU.")
    vistas = [{"filtro": v["filtro"], "nombre": v["nombre_app"],
               "imagen_base64": base64.b64encode(v["jpeg"]).decode("ascii")}
              for v in s.vistas or []]
    metricas = s.metricas or {}
    cabeceras = {
        "X-Kernel-ms": str(metricas["kernel_ms_total"]),
        "X-GPU-Total-ms": str(metricas["gpu_total_ms"]),
    }
    if "servicio" in s.tiempos_ms:
        cabeceras["X-Servicio-ms"] = str(s.tiempos_ms["servicio"])
    return JSONResponse(status_code=200, content=vistas, headers=cabeceras)


@app.get("/api/v1/solicitudes/{id_}")
def ver_solicitud(id_: str):
    s = gestor.obtener(id_)
    if s is None:
        return error(404, "no_encontrada", "No existe una solicitud con ese ID (o ya se descartó).")
    return s.vista()


@app.get("/api/v1/solicitudes/{id_}/resultado")
def resultado(id_: str, descargar: bool = False):
    s = gestor.obtener(id_)
    if s is None:
        return error(404, "no_encontrada", "No existe una solicitud con ese ID (o ya se descartó).")
    if s.estado != "completada":
        return error(409, "no_terminada", f"La solicitud está '{s.estado}'.", estado=s.estado)
    cabeceras = {"Content-Disposition": f'attachment; filename="upsglam-{s.filtro}-{s.id[:8]}.jpg"'} \
        if descargar else {}
    return Response(s.resultado_jpeg, media_type="image/jpeg", headers=cabeceras)


@app.get("/", include_in_schema=False)
def demo():
    return FileResponse(Path(__file__).parent / "static" / "index.html")
