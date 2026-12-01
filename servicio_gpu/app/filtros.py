"""Catálogo de filtros: nombre técnico, nombre en la app y parámetros por nivel.

La app muestra nombres amigables y tres niveles (bajo, medio, alto); aquí se traducen a
tamaños de máscara o ganancias. Cambiar el nivel NO es otro filtro (lo aclara la rúbrica).
"""
from dataclasses import dataclass

import numpy as np

NIVELES = ("bajo", "medio", "alto")
MAX_K_PERMITIDO = 15  # igual que MAX_K en kernels/filtros.cu (memoria constante)
AZUL_UPS = (0, 32, 91)  # Pantone 281
DORADO_UPS = (242, 169, 0)  # Pantone 130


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
    Filtro("ups", "Letras UPS", "letras_ups",
           "Letras UPS 3D (manual de marca: acrónimo solo en letras 3D) con la foto adentro, "
           "extrusión iluminada por la foto, fondo en semitono azul y sombra. En bajo es un sello en la esquina sobre la foto a color.",
           {"bajo": 0.22, "medio": 0.32, "alto": 0.62}),
    Filtro("oleo", "Óleo", "oleo_kuwahara",
           "Kuwahara: en cada píxel elige la media del cuadrante con menor varianza; parece pintado.",
           {"bajo": 3, "medio": 5, "alto": 7}),
    Filtro("pelicula", "Película", "pelicula",
           "Película analógica: curva cálida, halación en las luces, viñeta y grano.",
           {"bajo": 0.5, "medio": 0.8, "alto": 1.0}),
    Filtro("comic", "Cómic", "comic",
           "Bilateral iterado + posterizado + líneas negras de Sobel.",
           {"bajo": 1, "medio": 2, "alto": 3}),
    Filtro("neon", "Neón", "neon",
           "Bordes de Sobel coloreados por su dirección con brillo difuso sobre negro.",
           {"bajo": 1.5, "medio": 2.5, "alto": 4.0}),
)}


def mascara(filtro: str, parametro: float) -> tuple[np.ndarray, float]:
    """Máscara float32 (k, k) y sesgo para los filtros que usan convolucion_rgb."""
    if filtro == "media":
        k = int(parametro)
        return np.full((k, k), 1.0 / (k * k), dtype=np.float32), 0.0
    if filtro == "nitidez":
        a = float(parametro)
        return np.array([[0, -a, 0], [-a, 1 + 4 * a, -a], [0, -a, 0]], dtype=np.float32), 0.0
    raise ValueError(f"{filtro} no usa máscara")
