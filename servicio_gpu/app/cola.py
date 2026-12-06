"""Solicitudes con ID y estado, y la cola que las lleva a la GPU.

Política de concurrencia: cola acotada (COLA_MAX) atendida por UN hilo trabajador que es dueño
del contexto CUDA. Si la cola está llena, la solicitud se rechaza de inmediato (503 + Retry-After)
en lugar de quedar esperando sin límite.
"""
import io
import logging
import queue
import threading
import time
import uuid
from dataclasses import dataclass, field

import numpy as np
from PIL import Image

from .filtros import FILTROS
from .gpu import MotorGPU, SinGPU

# Registro por solicitud: sale en los logs de uvicorn (y de `docker compose logs servicio-gpu`).
log = logging.getLogger("uvicorn.error")

ESTADOS = ("en_cola", "procesando", "completada", "fallida")


@dataclass
class Solicitud:
    id: str
    filtro: str
    nivel: str
    ancho: int
    alto: int
    imagen: np.ndarray | None
    tipo: str = "filtro"
    lado: int | None = None
    estado: str = "en_cola"
    creada: float = field(default_factory=time.time)
    t_encolada: float = field(default_factory=time.perf_counter)
    metricas: dict | None = None
    tiempos_ms: dict = field(default_factory=dict)
    error: str | None = None
    resultado_jpeg: bytes | None = None
    vistas: list[dict] | None = None
    terminada: threading.Event = field(default_factory=threading.Event)

    def vista(self) -> dict:
        datos = {"id": self.id, "estado": self.estado, "filtro": self.filtro, "nivel": self.nivel,
                 "ancho": self.ancho, "alto": self.alto,
                 "creada": time.strftime("%Y-%m-%dT%H:%M:%S%z", time.localtime(self.creada))}
        if self.metricas:
            datos["metricas_gpu"] = self.metricas
        if self.tiempos_ms:
            datos["tiempos_ms"] = self.tiempos_ms
        if self.error:
            datos["error"] = self.error
        if self.estado == "completada":
            datos["url_resultado"] = f"/api/v1/solicitudes/{self.id}/resultado"
        return datos


class ColaLlena(Exception):
    pass


class GestorGPU:
    def __init__(self, cola_max: int = 8, max_guardadas: int = 200) -> None:
        self.cola: queue.Queue[Solicitud] = queue.Queue(maxsize=cola_max)
        self.cola_max = cola_max
        self.max_guardadas = max_guardadas
        self.solicitudes: dict[str, Solicitud] = {}
        self.cerrojo = threading.Lock()
        self.info_gpu: dict | None = None
        self.diagnostico: str | None = None
        self.listo = threading.Event()
        self.procesadas = 0
        self.fallidas = 0
        self.hilo = threading.Thread(target=self._trabajador, name="trabajador-gpu", daemon=True)
        self.hilo.start()
        self.listo.wait(timeout=120)

    @property
    def hay_gpu(self) -> bool:
        return self.info_gpu is not None

    def encolar(self, imagen: np.ndarray, filtro: str, nivel: str, tipo: str = "filtro",
                lado: int | None = None) -> Solicitud:
        alto, ancho, _ = imagen.shape
        s = Solicitud(id=uuid.uuid4().hex, filtro=filtro, nivel=nivel, ancho=ancho, alto=alto,
                      imagen=imagen, tipo=tipo, lado=lado)
        try:
            self.cola.put_nowait(s)
        except queue.Full:
            raise ColaLlena() from None
        with self.cerrojo:
            self.solicitudes[s.id] = s
            self._recortar()
        return s

    def obtener(self, id_: str) -> Solicitud | None:
        with self.cerrojo:
            return self.solicitudes.get(id_)

    def estado_cola(self) -> dict:
        return {"en_cola": self.cola.qsize(), "capacidad": self.cola_max,
                "procesadas": self.procesadas, "fallidas": self.fallidas,
                "politica": "cola acotada FIFO; llena -> 503 con Retry-After"}

    def _recortar(self) -> None:
        """Olvida las solicitudes terminadas más viejas para no crecer en memoria."""
        if len(self.solicitudes) <= self.max_guardadas:
            return
        terminadas = sorted((s for s in self.solicitudes.values() if s.terminada.is_set()),
                            key=lambda s: s.creada)
        for s in terminadas[:len(self.solicitudes) - self.max_guardadas]:
            del self.solicitudes[s.id]

    def _trabajador(self) -> None:
        try:
            motor = MotorGPU()
            self.info_gpu = motor.info()
        except SinGPU as e:
            self.diagnostico = str(e)
            motor = None
        self.listo.set()
        if motor is None:
            return  # sin GPU no se atiende nada: la API responde 503 con el diagnóstico

        while True:
            s = self.cola.get()
            inicio = time.perf_counter()
            s.tiempos_ms["espera_cola"] = round((inicio - s.t_encolada) * 1000, 3)
            s.estado = "procesando"
            try:
                if s.tipo == "vistas_previas":
                    assert s.imagen is not None and s.lado is not None
                    imagen = Image.fromarray(s.imagen)
                    imagen.thumbnail((s.lado, s.lado), Image.Resampling.LANCZOS)
                    reducida = np.ascontiguousarray(np.asarray(imagen, dtype=np.uint8))
                    s.ancho, s.alto = imagen.size
                    s.vistas = []
                    por_filtro = {}
                    lanzamientos_total = 0
                    kernel_ms_total = 0.0
                    gpu_total_ms = 0.0
                    for clave, definicion in FILTROS.items():
                        salida, metricas = motor.procesar(reducida, clave, "medio")
                        por_filtro[clave] = metricas.kernel_ms
                        lanzamientos_total += metricas.lanzamientos
                        kernel_ms_total += metricas.kernel_ms
                        gpu_total_ms += metricas.gpu_total_ms
                        buf = io.BytesIO()
                        Image.fromarray(salida).save(buf, format="JPEG", quality=80)
                        s.vistas.append({"filtro": clave, "nombre_app": definicion.nombre_app,
                                         "jpeg": buf.getvalue()})
                    s.metricas = {"filtros": len(FILTROS), "lanzamientos_total": lanzamientos_total,
                                  "kernel_ms_total": round(kernel_ms_total, 4),
                                  "gpu_total_ms": round(gpu_total_ms, 4), "por_filtro": por_filtro}
                else:
                    assert s.imagen is not None
                    salida, metricas = motor.procesar(s.imagen, s.filtro, s.nivel)
                    s.metricas = metricas.dict()
                    t = time.perf_counter()
                    buf = io.BytesIO()
                    Image.fromarray(salida).save(buf, format="JPEG", quality=92)
                    s.resultado_jpeg = buf.getvalue()
                    s.tiempos_ms["codificacion"] = round((time.perf_counter() - t) * 1000, 3)
                s.tiempos_ms["servicio"] = round((time.perf_counter() - s.t_encolada) * 1000, 3)
                s.estado = "completada"
                self.procesadas += 1
                # Un registro por solicitud identificable con los kernels lanzados (cruzable por id).
                m = s.metricas or {}
                log.info("solicitud completada id=%s filtro=%s nivel=%s dim=%sx%s kernels=%s "
                         "bloque=%s grid=%s kernel_ms=%s gpu_total_ms=%s",
                         s.id, s.filtro, s.nivel, s.ancho, s.alto,
                         m.get("lanzamientos", m.get("lanzamientos_total")),
                         m.get("bloque"), m.get("grid"),
                         m.get("kernel_ms", m.get("kernel_ms_total")), m.get("gpu_total_ms"))
            except Exception as e:  # un error de una solicitud no tumba el trabajador
                s.estado = "fallida"
                s.error = f"Fallo en la GPU: {e}"
                self.fallidas += 1
                log.warning("solicitud fallida id=%s filtro=%s nivel=%s error=%s",
                            s.id, s.filtro, s.nivel, e)
            finally:
                s.imagen = None
                s.terminada.set()
                self.cola.task_done()
