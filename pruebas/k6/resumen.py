"""Arma resumen.csv, tabla.md y gráficas de una carpeta de campaña k6.
Uso: python resumen.py resultados/<fecha>-<modo>
"""
import csv
import json
import sys
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

NIVELES = ["bajo", "medio", "alto", "estres"]
USUARIOS = {"bajo": "2", "medio": "8", "alto": "16", "estres": "16 → 48"}
DURACION_S = {"bajo": 60, "medio": 60, "alto": 60, "estres": 105}  # fase de medición
AZUL, DORADO = "#0B2D5B", "#F2A900"


# Bloque 1 - Leer los resúmenes de k6
def metrica(m: dict, nombre: str, campo: str, defecto=0.0):
    return m.get(nombre, {}).get(campo, defecto)


def leer(carpeta: Path) -> list[dict]:
    filas = []
    for nivel in NIVELES:
        archivo = carpeta / f"{nivel}.json"
        if not archivo.exists():
            continue
        m = json.loads(archivo.read_text())["metrics"]
        ok = metrica(m, "procesadas_200{fase:medicion}", "count")
        total = metrica(m, "http_reqs{fase:medicion}", "count")
        fila = {
            "nivel": nivel, "usuarios": USUARIOS[nivel],
            "solicitudes": int(total), "procesadas_200": int(ok),
            "rechazos_503": int(metrica(m, "rechazos_cola_503{fase:medicion}", "count")),
            "errores_pct": round(metrica(m, "errores_no_503{fase:medicion}", "value") * 100, 2),
            "procesadas_por_s": round(ok / DURACION_S[nivel], 1),
            "lat_mediana_ms": round(metrica(m, "http_req_duration{fase:medicion}", "med"), 1),
            "lat_p95_ms": round(metrica(m, "http_req_duration{fase:medicion}", "p(95)"), 1),
            "servicio_mediana_ms": round(metrica(m, "servicio_ms{fase:medicion}", "med"), 2),
            "kernel_mediana_ms": round(metrica(m, "gpu_kernel_ms{fase:medicion}", "med"), 3),
        }
        if nivel == "estres":
            fila["recuperacion_ok_pct"] = round(metrica(m, "ok_recuperacion", "value") * 100, 2)
            fila["recuperacion_p95_ms"] = round(metrica(m, "http_req_duration{fase:recuperacion}", "p(95)"), 1)
        filas.append(fila)
    return filas


# Bloque 2 - Tablas
def guardar_tablas(carpeta: Path, filas: list[dict]) -> None:
    columnas = list(dict.fromkeys(k for f in filas for k in f))
    with open(carpeta / "resumen.csv", "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=columnas)
        w.writeheader()
        w.writerows(filas)
    lineas = ["| Nivel | Usuarios | Procesadas/s | Mediana (ms) | p95 (ms) | Rechazos 503 | Errores | Kernel (ms) |",
              "|---|---|---|---|---|---|---|---|"]
    for f in filas:
        lineas.append(f"| {f['nivel']} | {f['usuarios']} | {f['procesadas_por_s']} | {f['lat_mediana_ms']} | "
                      f"{f['lat_p95_ms']} | {f['rechazos_503']} | {f['errores_pct']} % | {f['kernel_mediana_ms']} |")
    estres = next((f for f in filas if f["nivel"] == "estres"), None)
    if estres and "recuperacion_ok_pct" in estres:
        lineas.append("")
        lineas.append(f"Recuperación después del estrés (2 usuarios, 1 min): {estres['recuperacion_ok_pct']} % "
                      f"de respuestas 200, p95 = {estres['recuperacion_p95_ms']} ms, sin reiniciar el servicio.")
    (carpeta / "tabla.md").write_text("\n".join(lineas) + "\n")


# Bloque 3 - Gráficas
def guardar_graficas(carpeta: Path, filas: list[dict]) -> None:
    niveles = [f["nivel"] for f in filas]
    x = range(len(niveles))

    fig, ax = plt.subplots(figsize=(7, 4))
    ax.bar([i - 0.2 for i in x], [f["lat_mediana_ms"] for f in filas], 0.4, label="Mediana", color=AZUL)
    ax.bar([i + 0.2 for i in x], [f["lat_p95_ms"] for f in filas], 0.4, label="p95", color=DORADO)
    ax.set_xticks(list(x), niveles)
    ax.set_ylabel("Latencia (ms)")
    ax.set_title("Latencia por nivel de carga")
    ax.legend()
    fig.tight_layout()
    fig.savefig(carpeta / "latencia.png", dpi=150)
    plt.close(fig)

    fig, ax1 = plt.subplots(figsize=(7, 4))
    ax1.bar(list(x), [f["procesadas_por_s"] for f in filas], 0.5, color=AZUL, label="Procesadas/s")
    ax1.set_ylabel("Procesadas por segundo")
    ax1.set_xticks(list(x), niveles)
    ax2 = ax1.twinx()
    ax2.plot(list(x), [f["rechazos_503"] for f in filas], "o-", color=DORADO, label="Rechazos 503")
    ax2.set_ylabel("Rechazos 503 (total)")
    ax1.set_title("Rendimiento y rechazos de la cola acotada")
    fig.legend(loc="upper left", bbox_to_anchor=(0.1, 0.88))
    fig.tight_layout()
    fig.savefig(carpeta / "rendimiento.png", dpi=150)
    plt.close(fig)


if __name__ == "__main__":
    carpeta = Path(sys.argv[1])
    filas = leer(carpeta)
    guardar_tablas(carpeta, filas)
    guardar_graficas(carpeta, filas)
    print((carpeta / "tabla.md").read_text())
