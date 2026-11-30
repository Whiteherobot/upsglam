"""Pruebas del servicio GPU (necesitan una GPU NVIDIA). Correr desde la raíz:
    .venv/bin/pytest -q pruebas
"""
import io
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
import pytest
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "servicio_gpu"))
from fastapi.testclient import TestClient  # noqa: E402

from app.filtros import FILTROS, mascara  # noqa: E402
from app.main import app, gestor  # noqa: E402

cliente = TestClient(app)
pytestmark = pytest.mark.skipif(not gestor.hay_gpu, reason=f"sin GPU: {gestor.diagnostico}")


def imagen(ancho=333, alto=217, formato="PNG") -> tuple[np.ndarray, bytes]:
    """Tamaño impar a propósito: el último bloque queda con hilos sobrantes."""
    rng = np.random.default_rng(7)
    m = rng.integers(0, 256, (alto, ancho, 3), dtype=np.uint8)
    buf = io.BytesIO()
    Image.fromarray(m).save(buf, format=formato)
    return m, buf.getvalue()


def procesar(datos: bytes, filtro: str, nivel="medio"):
    return cliente.post("/api/v1/solicitudes?esperar=true",
                        files={"imagen": ("f.png", datos)}, data={"filtro": filtro, "nivel": nivel})


def descargar(r) -> np.ndarray:
    return np.asarray(Image.open(io.BytesIO(cliente.get(r.json()["url_resultado"]).content)))


def conv_ref(m: np.ndarray, k: np.ndarray) -> np.ndarray:
    """Convolución de referencia en NumPy con bordes 'clamp', igual que el kernel."""
    r = k.shape[0] // 2
    p = np.pad(m.astype(np.float64), ((r, r), (r, r), (0, 0)), mode="edge")
    alto, ancho, _ = m.shape
    salida = sum(k[i, j] * p[i:i + alto, j:j + ancho] for i in range(k.shape[0]) for j in range(k.shape[1]))
    return np.clip(salida, 0, 255)


@pytest.mark.parametrize("filtro", list(FILTROS))
def test_cada_filtro_responde_con_metricas(filtro):
    _, datos = imagen()
    r = procesar(datos, filtro)
    assert r.status_code == 200, r.text
    d = r.json()
    assert d["estado"] == "completada"
    m = d["metricas_gpu"]
    assert m["bloque"] == [16, 16, 1]
    assert m["grid"] == [(333 + 15) // 16, (217 + 15) // 16, 1]
    assert m["hilos_totales"] >= m["pixeles"] == 333 * 217
    assert m["kernel_ms"] > 0
    assert descargar(r).shape == (217, 333, 3)


@pytest.fixture(scope="module")
def motor():
    """Motor propio en el hilo de pytest (otro contexto CUDA), para comparar sin JPEG."""
    from app.gpu import MotorGPU
    m = MotorGPU()
    yield m
    m.cerrar()


@pytest.mark.parametrize("filtro,nivel", [("media", "bajo"), ("media", "alto"), ("nitidez", "medio"),
                                          ("relieve", "medio")])
def test_equivalencia_con_numpy(motor, filtro, nivel):
    m, _ = imagen()
    gpu, _ = motor.procesar(m, filtro, nivel)
    ref = np.floor(conv_ref(m, mascara(filtro, FILTROS[filtro].niveles[nivel])[0]) + 0.5)
    # float32 en GPU vs float64 en NumPy: a lo sumo 1 nivel de gris por redondeo.
    assert np.abs(gpu.astype(np.int16) - ref).max() <= 1


@pytest.mark.parametrize("campos,codigo,error", [
    ({"filtro": "acuarela"}, 422, "filtro_no_permitido"),
    ({"filtro": "media", "nivel": "extremo"}, 422, "nivel_no_permitido"),
])
def test_parametros_no_permitidos(campos, codigo, error):
    _, datos = imagen()
    r = cliente.post("/api/v1/solicitudes", files={"imagen": ("f.png", datos)}, data=campos)
    assert r.status_code == codigo and r.json()["error"] == error


def test_archivo_que_no_es_imagen():
    r = cliente.post("/api/v1/solicitudes", files={"imagen": ("x.png", b"esto no es una imagen")},
                     data={"filtro": "media"})
    assert r.status_code == 415 and r.json()["error"] == "no_es_imagen"


def test_imagen_mas_grande_que_el_limite():
    _, datos = imagen(4100, 20)
    r = procesar(datos, "media")
    assert r.status_code == 413 and r.json()["max_lado"] == 4096


def test_imagen_muy_chica():
    _, datos = imagen(8, 8)
    assert procesar(datos, "media").json()["error"] == "imagen_muy_chica"


def test_id_inexistente():
    assert cliente.get("/api/v1/solicitudes/no-existe").status_code == 404


def test_rafaga_rechaza_con_503_y_sigue_vivo():
    """Política: cola acotada. Con más solicitudes que capacidad, algunas reciben 503 y ninguna falla."""
    _, datos = imagen(2000, 2000, "JPEG")
    with ThreadPoolExecutor(max_workers=24) as ex:
        codigos = list(ex.map(lambda _: procesar(datos, "media", "alto").status_code, range(24)))
    assert set(codigos) <= {200, 503}
    assert 200 in codigos
    assert cliente.get("/api/v1/salud").status_code == 200
