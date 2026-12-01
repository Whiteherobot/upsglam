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

from app.filtros import AZUL_UPS, DORADO_UPS, FILTROS, mascara  # noqa: E402
from app.gpu import mascara_letras  # noqa: E402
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


def _kuwahara_ref(m: np.ndarray, radio: int) -> np.ndarray:
    pad = np.pad(m.astype(np.float64), ((radio, radio), (radio, radio), (0, 0)), mode="edge")
    alto, ancho, _ = m.shape
    medias, varianzas = [], []
    for y0, y1, x0, x1 in ((-radio, 0, -radio, 0), (-radio, 0, 0, radio),
                           (0, radio, -radio, 0), (0, radio, 0, radio)):
        rgb = np.zeros_like(m, dtype=np.float64)
        suma_l = np.zeros((alto, ancho), dtype=np.float64)
        suma_l2 = np.zeros_like(suma_l)
        for dy in range(y0, y1 + 1):
            for dx in range(x0, x1 + 1):
                pix = pad[radio + dy:radio + dy + alto, radio + dx:radio + dx + ancho]
                rgb += pix
                lum = _luminancia_ref(pix)
                suma_l += lum
                suma_l2 += lum * lum
        n = (radio + 1) ** 2
        medias.append(rgb / n)
        media_l = suma_l / n
        varianzas.append(suma_l2 / n - media_l * media_l)
    escogido = np.argmin(np.stack(varianzas), axis=0)
    salida = np.zeros_like(m, dtype=np.float64)
    for q, media in enumerate(medias):
        mascara = escogido == q
        salida[mascara] = media[mascara]
    return np.floor(np.clip(salida, 0, 255) + 0.5)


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


def _letras_ups_ref(m: np.ndarray, parametro: float) -> np.ndarray:
    """Referencia float64 por píxel del pipeline letras_sombra + desenfoques + composición."""
    alto, ancho, _ = m.shape
    alto_texto = int(parametro * min(ancho, alto))
    letras = mascara_letras(alto_texto)
    while letras.shape[1] > 0.9 * ancho and alto_texto > 1:
        alto_texto = max(1, int(alto_texto * (0.9 * ancho / letras.shape[1])))
        letras = mascara_letras(alto_texto)
    lh, lw = letras.shape
    margen = max(8, min(ancho, alto) // 40)
    if parametro < 0.3:
        lx, ly = ancho - lw - margen, alto - lh - margen
    else:
        lx, ly = (ancho - lw) // 2, (alto - lh) // 2
    prof = max(3, int(0.16 * lh))
    paso = max(5, min(ancho, alto) // 70)
    yy, xx = np.indices((alto, ancho), dtype=np.int32)

    def alfa_en(x: np.ndarray, y: np.ndarray) -> np.ndarray:
        mx, my = x - lx, y - ly
        valido = (mx >= 0) & (my >= 0) & (mx < lw) & (my < lh)
        alfa = np.zeros((alto, ancho), dtype=np.float64)
        alfa[valido] = letras[my[valido], mx[valido]]
        return alfa

    desp_x, desp_y = int(prof * 1.6), int(prof * 1.4)
    sombra = np.repeat(alfa_en(xx - desp_x, yy - desp_y)[..., None], 3, axis=2)
    sombra = _desenfoque_ref(sombra, max(2.0, prof * 0.6))

    lum = _luminancia_ref(m) / 255.0
    u, v = (xx + yy) / np.sqrt(2.0), (yy - xx) / np.sqrt(2.0)
    du = 2.0 * (u / paso - np.floor(u / paso) - 0.5)
    dv = 2.0 * (v / paso - np.floor(v / paso) - 0.5)
    puntos = np.hypot(du, dv) < np.sqrt(lum) * 1.1
    azul = np.array(AZUL_UPS, dtype=np.float64)
    dorado = np.array(DORADO_UPS, dtype=np.float64)
    fondo = np.where(puntos[..., None], azul + (255.0 - azul) * 0.55, azul * 0.8)
    if parametro < 0.3:  # modo sello: la foto original de fondo
        fondo = m.astype(np.float64)
    fondo *= 1.0 - 0.55 * sombra / 255.0

    extrusion = np.zeros((alto, ancho, 3), dtype=np.float64)
    cubierto = np.zeros((alto, ancho), dtype=bool)
    for k in range(1, prof + 1):
        sx = np.rint(xx - 0.75 * k).astype(np.int32)
        sy = np.rint(yy - 0.66 * k).astype(np.int32)
        alfa_lateral = alfa_en(sx, sy)
        nuevo = (alfa_lateral > 127) & ~cubierto
        lateral = (dorado * (1.0 - k / prof) + azul * (k / prof)) * (0.55 + 0.6 * lum[..., None])
        extrusion[nuevo] = lateral[nuevo]
        cubierto |= nuevo
    resultado = np.where(cubierto[..., None], extrusion, fondo)

    alfa_propio_byte = alfa_en(xx, yy)
    alfa_propio = alfa_propio_byte / 255.0
    resultado = resultado * (1.0 - alfa_propio[..., None]) + (m * 1.05 + 12.0) * alfa_propio[..., None]
    max_alfa = np.zeros((alto, ancho), dtype=np.float64)
    for dy in range(-2, 3):
        for dx in range(-2, 3):
            max_alfa = np.maximum(max_alfa, alfa_en(xx + dx, yy + dy))
    borde = np.maximum(0.0, max_alfa - alfa_propio_byte) / 255.0
    resultado = resultado * (1.0 - borde[..., None]) + dorado * borde[..., None]
    return np.floor(np.clip(resultado, 0.0, 255.0) + 0.5).astype(np.uint8)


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


def _comic_ref(m: np.ndarray, iteraciones: int) -> np.ndarray:
    suave = m.copy()
    for _ in range(iteraciones):
        suave = _bilateral_ref(suave)
    gx, gy = _sobel_ref(suave)
    bordes = np.hypot(gx, gy) > 120.0
    poster = (suave // 43) * 43 + 21
    poster = np.minimum(poster, 255)
    poster[bordes] = 20
    return poster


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


def test_oleo_equivalencia_con_numpy(motor):
    m, _ = imagen(53, 41)
    gpu, _ = motor.procesar(m, "oleo", "medio")
    _assert_porcentaje_cercano(gpu, _kuwahara_ref(m, 5), 1, 0.999)


def test_pelicula_equivalencia_con_numpy(motor):
    m, _ = imagen(53, 41)
    gpu, _ = motor.procesar(m, "pelicula", "medio")
    _assert_porcentaje_cercano(gpu, _pelicula_ref(m, 0.8), 2, 0.995)


def test_comic_equivalencia_con_numpy(motor):
    m, _ = imagen(53, 41)
    gpu, _ = motor.procesar(m, "comic", "medio")
    _assert_porcentaje_cercano(gpu, _comic_ref(m, 2), 2, 0.99)


def test_neon_equivalencia_con_numpy(motor):
    m, _ = imagen(53, 41)
    gpu, _ = motor.procesar(m, "neon", "medio")
    _assert_porcentaje_cercano(gpu, _neon_ref(m, 2.5), 2, 0.995)


@pytest.mark.parametrize("nivel", ("bajo", "medio", "alto"))
def test_letras_ups_equivalencia_con_numpy(motor, nivel):
    m, _ = imagen()
    gpu, _ = motor.procesar(m, "ups", nivel)
    parametro = FILTROS["ups"].niveles[nivel]
    _assert_porcentaje_cercano(gpu, _letras_ups_ref(m, parametro), 2, 0.99)


@pytest.mark.parametrize("filtro,lanzamientos", [
    ("oleo", 1), ("pelicula", 4), ("neon", 4), ("comic", 3), ("ups", 4),
])
def test_metricas_cuentan_lanzamientos(filtro, lanzamientos):
    _, datos = imagen(33, 25)
    respuesta = procesar(datos, filtro)
    assert respuesta.status_code == 200, respuesta.text
    assert respuesta.json()["metricas_gpu"]["lanzamientos"] == lanzamientos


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
