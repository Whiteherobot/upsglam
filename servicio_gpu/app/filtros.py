"""Catálogo de filtros: nombre técnico, nombre en la app y parámetros por nivel.

La app muestra nombres amigables y tres niveles (bajo, medio, alto); aquí se traducen a
tamaños de máscara o ganancias. Cambiar el nivel NO es otro filtro (lo aclara la rúbrica).
"""
from dataclasses import dataclass

import numpy as np

NIVELES = ("bajo", "medio", "alto")
MAX_K_PERMITIDO = 15  # igual que MAX_K en kernels/filtros.cu (memoria constante)


@dataclass(frozen=True)
class Filtro:
    clave: str        # lo que viaja en la API
    nombre_app: str   # lo que ve el usuario
    kernel: str       # función en kernels/filtros.cu
    descripcion: str
    niveles: dict     # nivel -> parámetro (k de la máscara, ganancia o intensidad)


FILTROS: dict[str, Filtro] = {f.clave: f for f in (
    Filtro("media", "Suave", "convolucion_rgb",
           "Promedio k x k por canal; suaviza.", {"bajo": 3, "medio": 7, "alto": 15}),
    Filtro("nitidez", "Nítido", "convolucion_rgb",
           "Refuerza el píxel central frente a sus 4 vecinos.", {"bajo": 0.5, "medio": 1.0, "alto": 2.0}),
    Filtro("laplaciano", "Contornos", "laplaciano_gris",
           "Laplaciano 3x3 de la luminancia, en valor absoluto.", {"bajo": 1.0, "medio": 2.0, "alto": 4.0}),
    Filtro("sobel", "Bordes", "sobel",
           "Magnitud del gradiente de Sobel 3x3.", {"bajo": 0.5, "medio": 1.0, "alto": 2.0}),
    Filtro("relieve", "Relieve", "convolucion_rgb",
           "Emboss 3x3 en diagonal sobre el color.", {"bajo": 0.5, "medio": 1.0, "alto": 2.0}),
    Filtro("ups", "Efecto UPS", "efecto_ups",
           "Duotono azul/amarillo UPS, viñeta y sello UPS compuestos en la GPU.",
           {"bajo": 0.5, "medio": 0.8, "alto": 1.0}),
)}


def mascara(filtro: str, parametro: float) -> tuple[np.ndarray, float]:
    """Máscara float32 (k, k) y sesgo para los filtros que usan convolucion_rgb."""
    if filtro == "media":
        k = int(parametro)
        return np.full((k, k), 1.0 / (k * k), dtype=np.float32), 0.0
    if filtro == "nitidez":
        a = float(parametro)
        return np.array([[0, -a, 0], [-a, 1 + 4 * a, -a], [0, -a, 0]], dtype=np.float32), 0.0
    if filtro == "relieve":
        s = float(parametro)
        # Centro 1 y el resto suma 0: conserva el color y marca el relieve en diagonal.
        return np.array([[-s, -s, 0], [-s, 1, s], [0, s, s]], dtype=np.float32), 0.0
    raise ValueError(f"{filtro} no usa máscara")
