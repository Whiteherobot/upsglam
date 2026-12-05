"""Filtros con entradas pequeñas y resultado calculado a mano (validación V01).

Imágenes de 17×17: con bloques de 16×16 el grid es 2×2 y sobran 1024 − 289 = 735 hilos, así que
también se comprueba que esos hilos no escriben fuera de la imagen y que ningún píxel queda sin calcular.
Los valores elegidos no llegan a 0 ni a 255 por recorte, así que lo que se compara es el valor
calculado antes del recorte, solo redondeado a entero. Correr desde la raíz: .venv/bin/pytest -q pruebas
"""
import sys
from pathlib import Path

import numpy as np
import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "servicio_gpu"))
from app.gpu import MotorGPU, SinGPU  # noqa: E402

LADO, C = 17, 8  # imagen 17×17 y su píxel central


@pytest.fixture(scope="module")
def motor():
    try:
        m = MotorGPU()
    except SinGPU as e:
        pytest.skip(f"sin GPU: {e}")
    yield m
    m.cerrar()


def plana(valor: int) -> np.ndarray:
    return np.full((LADO, LADO, 3), valor, dtype=np.uint8)


def impulso(fondo: int, centro: int) -> np.ndarray:
    m = plana(fondo)
    m[C, C] = centro
    return m


def test_metricas_de_la_imagen_chica(motor):
    _, met = motor.procesar(plana(10), "media", "bajo")
    assert met.grid == (2, 2, 1)
    assert met.hilos_totales == 1024 and met.pixeles == 289  # 735 hilos sobrantes


def test_media_3x3_de_un_impulso(motor):
    # 90 en el centro y 0 alrededor: cada píxel del vecindario 3×3 promedia 90/9 = 10.
    gpu, _ = motor.procesar(impulso(0, 90), "media", "bajo")
    esperado = np.zeros((LADO, LADO, 3), dtype=np.uint8)
    esperado[C - 1:C + 2, C - 1:C + 2] = 10
    np.testing.assert_array_equal(gpu, esperado)


def test_media_conserva_una_imagen_plana(motor):
    # Los pesos suman 1: una imagen uniforme no cambia, ni siquiera en los bordes (clamp).
    gpu, _ = motor.procesar(plana(123), "media", "alto")
    assert np.abs(gpu.astype(int) - 123).max() <= 1


def test_nitidez_de_un_impulso(motor):
    # a = 1: centro 5, vecinos −1. Centro: 5·40 − 4·20 = 120. Sus 4 vecinos: 5·20 − (40 + 3·20) = 0.
    gpu, _ = motor.procesar(impulso(20, 40), "nitidez", "medio")
    esperado = np.full((LADO, LADO, 3), 20, dtype=np.uint8)
    esperado[C, C] = 120
    for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
        esperado[C + dy, C + dx] = 0
    np.testing.assert_array_equal(gpu, esperado)


def test_laplaciano_de_un_impulso(motor):
    # Gris: la luminancia es el mismo valor. Ganancia 2 (medio).
    # Centro: |4·50 − 4·60| · 2 = 80. Sus 4 vecinos: |60 + 3·50 − 4·50| · 2 = 20. Resto: 0.
    gpu, _ = motor.procesar(impulso(50, 60), "laplaciano", "medio")
    esperado = np.zeros((LADO, LADO, 3), dtype=np.uint8)
    esperado[C, C] = 80
    for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
        esperado[C + dy, C + dx] = 20
    assert np.abs(gpu.astype(int) - esperado).max() <= 1


def test_neon_de_una_imagen_plana_es_negro(motor):
    # Sin bordes el gradiente de Sobel es 0: no hay color ni halo.
    gpu, _ = motor.procesar(plana(140), "neon", "medio")
    assert gpu.max() <= 1


@pytest.mark.parametrize("valor,base", [(0, (0, 6, 18)), (255, (252, 238, 204))])
def test_graduacion_ups_regla_de_mezcla_y_region(motor, valor, base):
    # Fuera del confeti: 0.8·píxel + 0.2·(azul·(1 − t) + dorado·t), con t = luminancia/255.
    # Negro (t = 0): 0.2·(0, 32, 91) = (0, 6.4, 18.2). Blanco (t = 1): 0.8·255 + 0.2·(242, 169, 0).
    m = np.full((512, 512, 3), valor, dtype=np.uint8)
    gpu, _ = motor.procesar(m, "ups", "medio")
    es_base = np.all(np.abs(gpu.astype(int) - base) <= 1, axis=2)
    # La región sin figuras tiene exactamente el tono base y es la mayoría; el resto es confeti o birretes.
    assert 0.5 < es_base.mean() < 1.0
