"""Pruebas del servicio GPU (necesitan una GPU NVIDIA). Correr desde la raíz:
    .venv/bin/pytest -q pruebas
"""
import base64
import io
import json
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
import pytest
from PIL import Image
from starlette.websockets import WebSocketDisconnect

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


@pytest.mark.parametrize("filtro,nivel", [("media", "bajo"), ("media", "alto"), ("nitidez", "medio")])
def test_equivalencia_con_numpy(motor, filtro, nivel):
    m, _ = imagen()
    gpu, _ = motor.procesar(m, filtro, nivel)
    ref = np.floor(conv_ref(m, mascara(filtro, FILTROS[filtro].niveles[nivel])[0]) + 0.5)
    # float32 en GPU vs float64 en NumPy: a lo sumo 1 nivel de gris por redondeo.
    assert np.abs(gpu.astype(np.int16) - ref).max() <= 1


def _luminancia_ref(m: np.ndarray) -> np.ndarray:
    m = m.astype(np.float64)
    return 0.299 * m[..., 0] + 0.587 * m[..., 1] + 0.114 * m[..., 2]


def _sobel_ref(m: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    l = _luminancia_ref(m)
    p = np.pad(l, 1, mode="edge")
    a, b, c = p[:-2, :-2], p[:-2, 1:-1], p[:-2, 2:]
    d, f = p[1:-1, :-2], p[1:-1, 2:]
    g, h, i = p[2:, :-2], p[2:, 1:-1], p[2:, 2:]
    return (c + 2 * f + i) - (a + 2 * d + g), (g + 2 * h + i) - (a + 2 * b + c)


def _gauss_ref(s: float) -> np.ndarray:
    radio = min(int(np.ceil(3 * s)), 24)
    x = np.arange(-radio, radio + 1, dtype=np.float64)
    w = np.exp(-(x * x) / (2 * s * s))
    return w / w.sum()


def _desenfoque_ref(m: np.ndarray, s: float) -> np.ndarray:
    w = _gauss_ref(s)
    radio = len(w) // 2
    p = np.pad(m, ((0, 0), (radio, radio), (0, 0)), mode="edge")
    h, ancho, _ = m.shape
    horizontal = sum(w[i] * p[:, i:i + ancho] for i in range(len(w)))
    p = np.pad(horizontal, ((radio, radio), (0, 0), (0, 0)), mode="edge")
    return sum(w[i] * p[i:i + h] for i in range(len(w)))


def _hash_grano(alto: int, ancho: int) -> np.ndarray:
    y, x = np.indices((alto, ancho), dtype=np.uint64)
    mask = np.uint64(0xFFFFFFFF)
    h = (x * 374761393 + y * 668265263 + 1234 * 2246822519) & mask
    h = (((h ^ (h >> 13)) * 1274126177) & mask)
    h ^= h >> 16
    return (h & 0xFFFFFF).astype(np.float64) / 16777216.0 - 0.5


def _pelicula_ref(m: np.ndarray, intensidad: float) -> np.ndarray:
    alto, ancho, _ = m.shape
    s = max(2.0, 12.0 * min(ancho, alto) / 512.0)
    luces = np.maximum(_luminancia_ref(m) / 255.0 - 0.7, 0.0)
    luces = np.stack((luces, luces * 0.35, luces * 0.15), axis=-1) * 255.0
    halo = _desenfoque_ref(luces, s)
    c = m.astype(np.float64) / 255.0
    c = c * 0.9 + 0.06
    c[..., 0] *= 1.08
    c[..., 2] *= 0.88
    c += 0.25 * (c - c * c) * np.array([1.0, 0.6, 0.2])
    c += 1.2 * halo / 255.0
    y, x = np.indices((alto, ancho), dtype=np.float64)
    nx, ny = (x - 0.5 * ancho) / (0.5 * ancho), (y - 0.5 * alto) / (0.5 * alto)
    c *= (1.0 - 0.35 * (nx * nx + ny * ny))[..., None]
    c += 0.1 * _hash_grano(alto, ancho)[..., None]
    original = m.astype(np.float64)
    return np.floor(np.clip(original + intensidad * (c * 255 - original), 0, 255) + 0.5)


def _bilateral_ref(m: np.ndarray) -> np.ndarray:
    entrada = m.astype(np.float64)
    alto, ancho, _ = m.shape
    pad = np.pad(entrada, ((4, 4), (4, 4), (0, 0)), mode="edge")
    centro = entrada
    suma = np.zeros_like(entrada)
    total = np.zeros((alto, ancho), dtype=np.float64)
    for dy in range(-4, 5):
        for dx in range(-4, 5):
            vecino = pad[4 + dy:4 + dy + alto, 4 + dx:4 + dx + ancho]
            dif = vecino - centro
            peso = np.exp(-(dx * dx + dy * dy) / 18.0 - np.sum(dif * dif, axis=2) / 1800.0)
            suma += vecino * peso[..., None]
            total += peso
    return np.floor(np.clip(suma / total[..., None], 0, 255) + 0.5).astype(np.uint8)


def _hash01_ref(x, y, semilla: int):
    """Hash uint32 idéntico al de los kernels CUDA, incluido el desbordamiento."""
    mask = np.uint64(0xFFFFFFFF)
    x = np.asarray(x, dtype=np.int64).astype(np.uint64)
    y = np.asarray(y, dtype=np.int64).astype(np.uint64)
    h = (x * np.uint64(374761393) + y * np.uint64(668265263)
         + np.uint64(semilla) * np.uint64(2246822519)) & mask
    h = (((h ^ (h >> np.uint64(13))) * np.uint64(1274126177)) & mask)
    h ^= h >> np.uint64(16)
    return (h & np.uint64(0xFFFFFF)).astype(np.float64) / 16777216.0


def _acuarela_ref(m: np.ndarray, iteraciones: int) -> np.ndarray:
    suave = m.copy()
    for _ in range(iteraciones):
        suave = _bilateral_ref(suave)
    gx, gy = _sobel_ref(suave)
    e = np.hypot(gx, gy) / 255.0
    x = suave.astype(np.float64) / 255.0
    x *= (1.0 - 0.5 * np.minimum(1.0, 2.0 * e))[..., None]
    x = 1.0 - (1.0 - x) * 0.85
    alto, ancho, _ = m.shape
    yy, xx = np.indices((alto, ancho), dtype=np.float64)
    fx, fy = xx / 7.0, yy / 7.0
    cx, cy = np.floor(fx).astype(np.int64), np.floor(fy).astype(np.int64)
    tx, ty = fx - cx, fy - cy
    tx, ty = tx * tx * (3.0 - 2.0 * tx), ty * ty * (3.0 - 2.0 * ty)
    n00, n10 = _hash01_ref(cx, cy, 77), _hash01_ref(cx + 1, cy, 77)
    n01, n11 = _hash01_ref(cx, cy + 1, 77), _hash01_ref(cx + 1, cy + 1, 77)
    ruido = ((n00 * (1.0 - tx) + n10 * tx) * (1.0 - ty)
             + (n01 * (1.0 - tx) + n11 * tx) * ty)
    x *= (1.0 + 0.16 * (ruido - 0.5))[..., None]
    return np.floor(np.clip(x * 255.0, 0, 255) + 0.5).astype(np.uint8)


def _graduacion_ups_ref(m: np.ndarray, densidad: float) -> np.ndarray:
    alto, ancho, _ = m.shape
    escala = min(ancho, alto)
    azul = np.array((0.0, 32.0, 91.0))
    dorado = np.array((242.0, 169.0, 0.0))
    blanco = np.full(3, 255.0)
    yy, xx = np.indices((alto, ancho), dtype=np.float64)
    lum = _luminancia_ref(m) / 255.0
    res = 0.8 * m.astype(np.float64) + 0.2 * (
        azul * (1.0 - lum[..., None]) + dorado * lum[..., None])

    for capa in range(3):
        tam = max(3.0, escala / (40.0 if capa == 0 else 16.0 if capa == 1 else 7.0))
        suav = 1.0 if capa == 0 else 2.0 if capa == 1 else tam * 0.35
        prob = min(0.9, (0.40 if capa == 0 else 0.30 if capa == 1 else 0.14) * densidad)
        celda = tam * 3.0
        cx, cy = np.floor(xx / celda).astype(np.int64), np.floor(yy / celda).astype(np.int64)
        semilla = 2026 + 101 * capa
        for oy in (-1, 0, 1):
            for ox in (-1, 0, 1):
                i, j = cx + ox, cy + oy
                presente = _hash01_ref(i, j, semilla) < prob
                centro_x = (i + 0.2 + 0.6 * _hash01_ref(i, j, semilla + 1)) * celda
                centro_y = (j + 0.2 + 0.6 * _hash01_ref(i, j, semilla + 2)) * celda
                k = _hash01_ref(i, j, semilla + 4)
                birrete = (capa < 2) & (k >= 0.80)
                h_ang = _hash01_ref(i, j, semilla + 3)
                angulo = np.where(birrete, (h_ang - 0.5) * 0.8727, h_ang * np.pi)
                dx, dy = xx - centro_x, yy - centro_y
                u = dx * np.cos(angulo) + dy * np.sin(angulo)
                v = -dx * np.sin(angulo) + dy * np.cos(angulo)
                if capa == 2:
                    sdf = np.hypot(u, v) - tam * 0.45
                else:
                    caja_x, caja_y = np.abs(u) - tam * 0.5, np.abs(v) - tam * 0.2
                    caja = (np.hypot(np.maximum(caja_x, 0), np.maximum(caja_y, 0))
                            + np.minimum(np.maximum(caja_x, caja_y), 0))
                    circulo = np.hypot(u, v) - tam * 0.32
                    tb = tam * 1.8
                    tapa = (np.abs(u) + 2.0 * np.abs(v) - tb * 0.6) * 0.4472136
                    base_x, base_y = np.abs(u) - tb * 0.28, np.abs(v - tb * 0.22) - tb * 0.14
                    base = (np.hypot(np.maximum(base_x, 0), np.maximum(base_y, 0))
                            + np.minimum(np.maximum(base_x, base_y), 0))
                    sdf = np.where(k < 0.45, caja, np.where(k < 0.80, circulo, np.minimum(tapa, base)))
                a = np.clip(0.5 - sdf / suav, 0, 1)
                if capa == 2:
                    a *= 0.45
                a *= presente

                c = _hash01_ref(i, j, semilla + 5)
                color_n = np.where((c < 0.55)[..., None], dorado * 1.05,
                                   np.where((c < 0.80)[..., None], azul + 40.0, blanco))
                brillo = 0.85 + 0.3 * _hash01_ref(i, j, semilla + 6)
                color_n *= brillo[..., None]
                color = np.where(birrete[..., None], azul + 30.0, color_n)
                tb = tam * 1.8
                bu, bv = u - tb * 0.5, v - tb * 0.45
                borla = presente & birrete & (((np.abs(bu) <= tb * 0.04) & (v >= 0) & (v <= tb * 0.45))
                                              | (bu * bu + bv * bv <= tb * tb * 0.0049))
                color = np.where(borla[..., None], dorado, color)
                a = np.where(borla, 1.0, a)
                res = res * (1.0 - a[..., None]) + color * a[..., None]
    return np.floor(np.clip(res, 0, 255) + 0.5).astype(np.uint8)


def _glitch_vhs_ref(m: np.ndarray, intensidad: float) -> np.ndarray:
    """Referencia NumPy float64 del kernel glitch_vhs, con el mismo hash uint32."""
    alto, ancho, _ = m.shape
    escala = min(ancho, alto)
    yy, xx = np.indices((alto, ancho), dtype=np.int64)
    hb = max(4, escala // 40)
    bandas = yy // hb
    desplaza = _hash01_ref(bandas, 0, 1985) < 0.22 * intensidad
    dx_banda = (_hash01_ref(bandas, 1, 1985) - 0.5) * 0.12 * ancho * intensidad
    dx_banda = np.where(dx_banda >= 0, np.floor(dx_banda + 0.5), np.ceil(dx_banda - 0.5))
    dx_banda = np.where(desplaza, dx_banda, 0)
    e = escala / 512.0
    xs = (xx + dx_banda
          + np.sin(yy * 0.045 / e + _hash01_ref(0, 0, 1985) * 6.283)
          * 2.5 * e * intensidad)

    bl = max(8, escala // 24)
    bx, by = xx // bl, yy // bl
    bloque = _hash01_ref(bx, by, 1992) < 0.05 * intensidad
    dx_bloque = np.trunc((_hash01_ref(bx, by, 1993) - 0.5) * 4.0 * bl)
    dy_bloque = np.trunc((_hash01_ref(bx, by, 1994) - 0.5) * 2.0 * bl)
    xs = xs + np.where(bloque, dx_bloque, 0)
    ys = yy + np.where(bloque, dy_bloque, 0)

    divisor = max(1, hb // 2)
    off_f = (3.0 + 4.0 * _hash01_ref(yy // divisor, 2, 1985)) * e * intensidad
    off = np.floor(off_f + 0.5).astype(np.int64)
    sy = np.clip(ys, 0, alto - 1).astype(np.int64)

    def canal(canal_idx: int, x_coord: np.ndarray) -> np.ndarray:
        sx = np.clip(np.trunc(x_coord), 0, ancho - 1).astype(np.int64)
        return m[sy, sx, canal_idx].astype(np.float64)

    centro_r, centro_g, centro_b = canal(0, xs + off), canal(1, xs), canal(2, xs - off)
    y_centro = 0.299 * centro_r + 0.587 * centro_g + 0.114 * centro_b
    suma_u, suma_v = np.zeros((alto, ancho)), np.zeros((alto, ancho))
    for dx in range(-4, 5):
        r, g, b = canal(0, xs + dx + off), canal(1, xs + dx), canal(2, xs + dx - off)
        lum = 0.299 * r + 0.587 * g + 0.114 * b
        suma_u += b - lum
        suma_v += r - lum
    u, v = suma_u / 9.0, suma_v / 9.0
    res = np.empty((alto, ancho, 3), dtype=np.float64)
    res[..., 0] = y_centro + v
    res[..., 2] = y_centro + u
    res[..., 1] = (y_centro - 0.299 * res[..., 0] - 0.114 * res[..., 2]) / 0.587

    ruido_fila = _hash01_ref(yy // 2, 3, 1985) < 0.015 * intensidad
    blanco = 255.0 * _hash01_ref(xx, yy, 1989)
    res = np.where(ruido_fila[..., None],
                   0.5 * res + 0.5 * blanco[..., None], res)
    periodo = max(2, escala // 256)
    res[yy % periodo == 0] *= 0.72
    res = np.where(bloque[..., None], np.trunc(res / 64.0) * 64.0 + 32.0, res)
    return np.floor(np.clip(res, 0, 255) + 0.5).astype(np.uint8)


def _neon_ref(m: np.ndarray, ganancia: float) -> np.ndarray:
    alto, ancho, _ = m.shape
    gx, gy = _sobel_ref(m)
    mag = np.minimum(1.0, np.hypot(gx, gy) / 255.0 * ganancia)
    h = (np.arctan2(gy, gx) + np.pi) / (2 * np.pi)
    z = h * 6.0
    f = z - np.floor(z)
    q, t = mag * (1.0 - f), mag * f
    sector = np.floor(z).astype(np.int32) % 6
    rgb = np.zeros((alto, ancho, 3), dtype=np.float64)
    vals = ((mag, t, np.zeros_like(mag)), (q, mag, np.zeros_like(mag)),
            (np.zeros_like(mag), mag, t), (np.zeros_like(mag), q, mag),
            (t, np.zeros_like(mag), mag), (mag, np.zeros_like(mag), q))
    for i, canales in enumerate(vals):
        sel = sector == i
        for c in range(3):
            rgb[..., c][sel] = canales[c][sel] * 255.0
    s = max(2.0, 6.0 * min(ancho, alto) / 512.0)
    glow = _desenfoque_ref(rgb, s)
    return np.floor(np.clip(rgb + 1.8 * glow, 0, 255) + 0.5)


def _assert_porcentaje_cercano(gpu: np.ndarray, ref: np.ndarray, tolerancia: int, porcentaje: float):
    cerca = np.abs(gpu.astype(np.int16) - ref.astype(np.int16)) <= tolerancia
    assert cerca.mean() >= porcentaje


def test_acuarela_equivalencia_con_numpy(motor):
    m, _ = imagen(53, 41)
    gpu, _ = motor.procesar(m, "acuarela", "medio")
    _assert_porcentaje_cercano(gpu, _acuarela_ref(m, 3), 2, 0.99)


def test_pelicula_equivalencia_con_numpy(motor):
    m, _ = imagen(53, 41)
    gpu, _ = motor.procesar(m, "pelicula", "medio")
    _assert_porcentaje_cercano(gpu, _pelicula_ref(m, 0.8), 2, 0.995)


@pytest.mark.parametrize("nivel,intensidad", [
    ("bajo", 0.5), ("medio", 1.0), ("alto", 1.6),
])
def test_glitch_vhs_equivalencia_con_numpy(motor, nivel, intensidad):
    m, _ = imagen(53, 41)
    gpu, _ = motor.procesar(m, "glitch", nivel)
    _assert_porcentaje_cercano(gpu, _glitch_vhs_ref(m, intensidad), 2, 0.99)


def test_neon_equivalencia_con_numpy(motor):
    m, _ = imagen(53, 41)
    gpu, _ = motor.procesar(m, "neon", "medio")
    _assert_porcentaje_cercano(gpu, _neon_ref(m, 2.5), 2, 0.995)


def test_graduacion_ups_equivalencia_con_numpy(motor):
    m, _ = imagen(53, 41)
    gpu, _ = motor.procesar(m, "ups", "medio")
    _assert_porcentaje_cercano(gpu, _graduacion_ups_ref(m, 1.0), 2, 0.99)


@pytest.mark.parametrize("filtro,lanzamientos", [
    ("acuarela", 4), ("pelicula", 4), ("neon", 4), ("glitch", 1), ("ups", 1),
])
def test_metricas_cuentan_lanzamientos(filtro, lanzamientos):
    _, datos = imagen(33, 25)
    respuesta = procesar(datos, filtro)
    assert respuesta.status_code == 200, respuesta.text
    assert respuesta.json()["metricas_gpu"]["lanzamientos"] == lanzamientos


@pytest.mark.parametrize("campos,codigo,error", [
    ({"filtro": "inexistente"}, 422, "filtro_no_permitido"),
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


def test_vistas_previas_y_lado():
    _, datos = imagen(333, 217, "JPEG")
    r = cliente.post("/api/v1/vistas-previas", files={"imagen": ("f.jpg", datos)})
    assert r.status_code == 200, r.text
    respuesta = r.json()
    assert max(respuesta["lado_real"]) == 256
    assert len(respuesta["vistas"]) == 8
    for vista in respuesta["vistas"]:
        jpeg = base64.b64decode(vista["imagen"].split(",", 1)[1])
        with Image.open(io.BytesIO(jpeg)) as miniatura:
            assert miniatura.format == "JPEG"
            assert max(miniatura.size) <= 256
    metricas = respuesta["metricas_gpu"]
    assert metricas["filtros"] == 8
    assert metricas["lanzamientos_total"] > 0
    assert metricas["kernel_ms_total"] >= 0
    assert metricas["gpu_total_ms"] >= 0
    assert len(metricas["por_filtro"]) == 8


def test_vistas_previas_rechaza_lado_fuera_de_rango():
    _, datos = imagen()
    r = cliente.post("/api/v1/vistas-previas", files={"imagen": ("f.jpg", datos)},
                     data={"lado": "1000"})
    assert r.status_code == 422 and r.json()["error"] == "lado_no_permitido"


def _jpeg_para_camara(ancho=333, alto=217):
    m, _ = imagen(ancho, alto, "JPEG")
    buf = io.BytesIO()
    Image.fromarray(m).save(buf, format="JPEG")
    return buf.getvalue()


def test_camara_filtra_y_cambia_filtro():
    with cliente.websocket_connect("/api/v1/camara?filtro=media&nivel=medio") as ws:
        ws.send_bytes(_jpeg_para_camara())
        salida = ws.receive_bytes()
        with Image.open(io.BytesIO(salida)) as filtrada:
            assert filtrada.format == "JPEG"
            assert filtrada.size == (333, 217)
        ws.send_text(json.dumps({"filtro": "glitch", "nivel": "alto"}))
        ws.send_bytes(_jpeg_para_camara())
        salida = ws.receive_bytes()
        with Image.open(io.BytesIO(salida)) as filtrada:
            assert filtrada.format == "JPEG"
            assert filtrada.size == (333, 217)


def test_camara_rechaza_filtro_invalido_en_url():
    with pytest.raises(WebSocketDisconnect) as exc:
        with cliente.websocket_connect("/api/v1/camara?filtro=desconocido&nivel=medio") as ws:
            ws.receive_bytes()  # el cierre 1008 llega al intentar leer
    assert getattr(exc.value, "code", None) == 1008


def test_limite_de_camaras():
    from app.main import CAMARAS_MAX, admitir_camara, liberar_camara

    admitidas = 0
    try:
        while admitir_camara():
            admitidas += 1
        assert admitidas == CAMARAS_MAX
        assert not admitir_camara()
    finally:
        for _ in range(admitidas):
            liberar_camara()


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
