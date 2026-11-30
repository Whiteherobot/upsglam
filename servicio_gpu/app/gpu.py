"""Motor PyCUDA: contexto, compilación de los kernels y ejecución con eventos CUDA.

El contexto CUDA pertenece al hilo que lo crea, así que MotorGPU se construye y se usa
siempre desde el único hilo trabajador de la cola (ver cola.py).
"""
import time
from dataclasses import dataclass, asdict
from functools import lru_cache
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

from .filtros import FILTROS, mascara, MAX_K_PERMITIDO

RUTA_KERNELS = Path(__file__).resolve().parent / "kernels" / "filtros.cu"
BLOQUE = (16, 16, 1)  # 256 hilos por bloque
FUENTES = ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
           "/usr/share/fonts/TTF/DejaVuSans-Bold.ttf")


class SinGPU(RuntimeError):
    """No hay GPU NVIDIA utilizable. El servicio lo informa; nunca procesa en CPU."""


@dataclass
class Metricas:
    bloque: tuple
    grid: tuple
    hilos_por_bloque: int
    hilos_totales: int
    pixeles: int
    h2d_ms: float
    kernel_ms: float
    d2h_ms: float
    gpu_total_ms: float

    def dict(self) -> dict:
        return asdict(self)


def diagnostico_sin_gpu(error: Exception) -> str:
    texto = str(error)
    if "pycuda" in texto.lower() and "module" in texto.lower():
        return "PyCUDA no está instalado en la imagen."
    if "no CUDA-capable device" in texto or "CUDA_ERROR_NO_DEVICE" in texto:
        return ("No se detecta una GPU NVIDIA. Si es Docker, iniciar con acceso a GPU "
                "(deploy.resources.reservations.devices en Compose o --gpus all) y revisar "
                "NVIDIA Container Toolkit.")
    if "nvcc" in texto:
        return "No se encontró nvcc: la imagen necesita el CUDA Toolkit (devel) para compilar los kernels."
    return f"No se pudo iniciar CUDA: {texto}"


@lru_cache(maxsize=32)
def mascara_logo(alto_texto: int) -> np.ndarray:
    """Máscara alfa del texto 'UPS' (uint8). Se dibuja en CPU una vez por tamaño y se compone en GPU."""
    fuente = None
    for ruta in FUENTES:
        if Path(ruta).exists():
            fuente = ImageFont.truetype(ruta, alto_texto)
            break
    if fuente is None:
        fuente = ImageFont.load_default(size=alto_texto)
    caja = fuente.getbbox("UPS")
    lienzo = Image.new("L", (caja[2] - caja[0] + 4, caja[3] - caja[1] + 4), 0)
    ImageDraw.Draw(lienzo).text((2 - caja[0], 2 - caja[1]), "UPS", font=fuente, fill=255)
    return np.ascontiguousarray(np.asarray(lienzo, dtype=np.uint8))


class MotorGPU:
    def __init__(self) -> None:
        try:
            import pycuda.driver as cuda
            from pycuda.compiler import SourceModule
        except ImportError as e:
            raise SinGPU(diagnostico_sin_gpu(e)) from e
        self.cuda = cuda
        try:
            inicio = time.perf_counter()
            cuda.init()
            if cuda.Device.count() == 0:
                raise SinGPU(diagnostico_sin_gpu(RuntimeError("no CUDA-capable device")))
            self.dispositivo = cuda.Device(0)
            self.contexto = self.dispositivo.make_context()
            self.contexto_ms = (time.perf_counter() - inicio) * 1000

            inicio = time.perf_counter()
            self.modulo = SourceModule(RUTA_KERNELS.read_text())
            self.compilacion_ms = (time.perf_counter() - inicio) * 1000
        except SinGPU:
            raise
        except Exception as e:  # cuda.Error, nvcc ausente, etc.
            raise SinGPU(diagnostico_sin_gpu(e)) from e

        self.kernels = {n: self.modulo.get_function(n) for n in
                        ("convolucion_rgb", "laplaciano_gris", "sobel", "efecto_ups")}
        self.c_mascara, _ = self.modulo.get_global("c_mascara")

    def info(self) -> dict:
        libre, total = self.cuda.mem_get_info()
        cc = self.dispositivo.compute_capability()
        return {
            "nombre": self.dispositivo.name(),
            "capacidad_computo": f"{cc[0]}.{cc[1]}",
            "multiprocesadores": self.dispositivo.get_attribute(
                self.cuda.device_attribute.MULTIPROCESSOR_COUNT),
            "memoria_total_mb": round(total / 2**20),
            "memoria_libre_mb": round(libre / 2**20),
            "version_driver_cuda": self.cuda.get_driver_version(),
            "contexto_ms": round(self.contexto_ms, 2),
            "compilacion_ms": round(self.compilacion_ms, 2),
        }

    def procesar(self, imagen: np.ndarray, filtro: str, nivel: str) -> tuple[np.ndarray, Metricas]:
        """imagen: uint8 (alto, ancho, 3) C-contigua. Devuelve la salida del mismo tamaño."""
        cuda = self.cuda
        f = FILTROS[filtro]
        parametro = f.niveles[nivel]
        alto, ancho, _ = imagen.shape
        grid = ((ancho + BLOQUE[0] - 1) // BLOQUE[0], (alto + BLOQUE[1] - 1) // BLOQUE[1], 1)
        salida = np.empty_like(imagen)

        d_entrada = cuda.mem_alloc(imagen.nbytes)
        d_salida = cuda.mem_alloc(salida.nbytes)
        d_logo = None
        extra = ()
        ev = [cuda.Event() for _ in range(4)]
        try:
            ev[0].record()
            cuda.memcpy_htod(d_entrada, imagen)
            if f.kernel == "convolucion_rgb":
                m, sesgo = mascara(filtro, parametro)
                k = m.shape[0]
                assert k <= MAX_K_PERMITIDO
                cuda.memcpy_htod(self.c_mascara, m)  # memoria constante
                extra = (np.int32(k), np.float32(sesgo))
            elif f.kernel == "efecto_ups":
                logo = mascara_logo(max(16, min(ancho, alto) // 10))
                lh, lw = logo.shape
                margen = max(8, min(ancho, alto) // 40)
                d_logo = cuda.mem_alloc(logo.nbytes)
                cuda.memcpy_htod(d_logo, logo)
                extra = (np.float32(parametro), d_logo, np.int32(lw), np.int32(lh),
                         np.int32(ancho - lw - margen), np.int32(alto - lh - margen))
            else:
                extra = (np.float32(parametro),)
            ev[1].record()

            self.kernels[f.kernel](d_entrada, d_salida, np.int32(ancho), np.int32(alto), *extra,
                                   block=BLOQUE, grid=grid)
            ev[2].record()

            cuda.memcpy_dtoh(salida, d_salida)
            ev[3].record()
            ev[3].synchronize()
        finally:
            d_entrada.free()
            d_salida.free()
            if d_logo is not None:
                d_logo.free()

        hilos_bloque = BLOQUE[0] * BLOQUE[1]
        return salida, Metricas(
            bloque=BLOQUE, grid=grid, hilos_por_bloque=hilos_bloque,
            hilos_totales=grid[0] * grid[1] * hilos_bloque, pixeles=ancho * alto,
            h2d_ms=round(ev[0].time_till(ev[1]), 4), kernel_ms=round(ev[1].time_till(ev[2]), 4),
            d2h_ms=round(ev[2].time_till(ev[3]), 4), gpu_total_ms=round(ev[0].time_till(ev[3]), 4))

    def cerrar(self) -> None:
        try:
            self.contexto.pop()
        except Exception:
            pass
