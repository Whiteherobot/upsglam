"""Arma resumen.csv, tabla.md y gráficas de una carpeta de campaña k6.
Uso: python resumen.py resultados/<fecha>-<modo>
Si la carpeta tiene repeticiones (rep1, rep2, ...), resume cada una y además arma
repeticiones.md con la media y la desviación estándar entre repeticiones.
"""
import csv
import json
import statistics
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
        # Las corridas nuevas separan la petición que procesa de las GET de verificación.
        nuevo = "intentos_procesar{fase:medicion}" in m
        total = metrica(m, "intentos_procesar{fase:medicion}" if nuevo else "http_reqs{fase:medicion}", "count")
        http_ms = "lat_procesar_ms{fase:medicion}" if nuevo else "http_req_duration{fase:medicion}"
        # Modo backend: la latencia principal es el procesamiento completo (procesar + descargar el resultado).
        lat = "lat_completo_ms{fase:medicion}" if "lat_completo_ms{fase:medicion}" in m else http_ms
        fila = {
            "nivel": nivel, "usuarios": USUARIOS[nivel],
            "solicitudes": int(total), "procesadas_200": int(ok),
            "rechazos_503": int(metrica(m, "rechazos_cola_503{fase:medicion}", "count")),
            "errores_pct": round(metrica(m, "errores_no_503{fase:medicion}", "value") * 100, 2),
            "procesadas_por_s": round(ok / DURACION_S[nivel], 1),
            "lat_mediana_ms": round(metrica(m, lat, "med"), 1),
            "lat_p95_ms": round(metrica(m, lat, "p(95)"), 1),
            "http_procesar_mediana_ms": round(metrica(m, http_ms, "med"), 1),
            "http_procesar_p95_ms": round(metrica(m, http_ms, "p(95)"), 1),
            "descarga_mediana_ms": round(metrica(m, "lat_descarga_ms{fase:medicion}", "med"), 1),
            "servicio_mediana_ms": round(metrica(m, "servicio_ms{fase:medicion}", "med"), 2),
            "kernel_mediana_ms": round(metrica(m, "gpu_kernel_ms{fase:medicion}", "med"), 3),
        }
        for nombre, columna in (("verificacion_usuario_resultado", "verificacion_ok_pct"),
                                ("aislamiento_entre_usuarios", "aislamiento_ok_pct"),
                                ("imagen_valida", "imagen_valida_pct"),
                                ("igual_a_referencia", "igual_referencia_pct")):
            if nombre in m:
                fila[columna] = round(metrica(m, nombre, "value") * 100, 2)
        if nivel == "estres":
            rec = "lat_procesar_ms{fase:recuperacion}" if nuevo else "http_req_duration{fase:recuperacion}"
            fila["recuperacion_ok_pct"] = round(metrica(m, "ok_recuperacion", "value") * 100, 2)
            fila["recuperacion_p95_ms"] = round(metrica(m, rec, "p(95)"), 1)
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
    if any("verificacion_ok_pct" in f for f in filas):
        lineas += ["", "Latencias de arriba: procesamiento completo (POST /api/procesamientos + descarga del resultado).",
                   "", "| Nivel | HTTP procesar mediana / p95 (ms) | Descarga mediana (ms) | Solicitud–usuario–resultado | "
                   "JPEG válido | Igual a la referencia | Aislamiento entre cuentas |",
                   "|---|---|---|---|---|---|---|"]
        for f in filas:
            ais = f"{f['aislamiento_ok_pct']} %" if "aislamiento_ok_pct" in f else "no probado"
            lineas.append(f"| {f['nivel']} | {f['http_procesar_mediana_ms']} / {f['http_procesar_p95_ms']} | "
                          f"{f['descarga_mediana_ms']} | {f.get('verificacion_ok_pct', '-')} % | "
                          f"{f.get('imagen_valida_pct', '-')} % | {f.get('igual_referencia_pct', '-')} % | {ais} |")
    estres = next((f for f in filas if f["nivel"] == "estres"), None)
    if estres and "recuperacion_ok_pct" in estres:
        lineas.append("")
        lineas.append(f"Recuperación después del estrés (2 usuarios, 1 min): {estres['recuperacion_ok_pct']} % "
                      f"de respuestas 200, p95 = {estres['recuperacion_p95_ms']} ms, sin reiniciar el servicio.")
    (carpeta / "tabla.md").write_text("\n".join(lineas) + "\n")
    guardar_tex(carpeta, filas)


def num(v) -> str:
    """Número con coma decimal para el informe."""
    return str(v).replace(".", ",")


def guardar_tex(carpeta: Path, filas: list[dict]) -> None:
    """Cuerpo de tabla booktabs para \\input en el informe (sin entorno table)."""
    lineas = [r"\begin{tabular}{lrrrrrrr}", r"\toprule",
              r"Nivel & Usuarios & Solicitudes & Procesadas/s & Mediana (ms) & p95 (ms) & Rechazos 503 & Errores \\",
              r"\midrule"]
    for f in filas:
        usuarios = f["usuarios"].replace("→", r"$\to$")
        lineas.append(f"{f['nivel']} & {usuarios} & {f['solicitudes']} & {num(f['procesadas_por_s'])} & "
                      f"{num(f['lat_mediana_ms'])} & {num(f['lat_p95_ms'])} & {f['rechazos_503']} & "
                      f"{num(f['errores_pct'])}\\,\\% \\\\")
    lineas += [r"\bottomrule", r"\end{tabular}"]
    (carpeta / "tabla.tex").write_text("\n".join(lineas) + "\n")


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


# Bloque 4 - Varias repeticiones: media ± desviación estándar por nivel
def guardar_repeticiones(carpeta: Path, por_rep: list[list[dict]]) -> None:
    def ms(valores):
        if len(valores) < 2:
            return f"{valores[0]}" if valores else "-"
        return f"{statistics.mean(valores):.1f} ± {statistics.stdev(valores):.1f}"
    lineas = [f"Media ± desviación estándar de {len(por_rep)} repeticiones.", "",
              "| Nivel | Procesadas/s | Mediana (ms) | p95 (ms) | Rechazos 503 | Errores (%) |",
              "|---|---|---|---|---|---|"]
    for nivel in NIVELES:
        filas = [f for rep in por_rep for f in rep if f["nivel"] == nivel]
        if not filas:
            continue
        col = lambda k: [f[k] for f in filas]
        lineas.append(f"| {nivel} | {ms(col('procesadas_por_s'))} | {ms(col('lat_mediana_ms'))} | "
                      f"{ms(col('lat_p95_ms'))} | {ms(col('rechazos_503'))} | {ms(col('errores_pct'))} |")
    (carpeta / "repeticiones.md").write_text("\n".join(lineas) + "\n")
    tex = [r"\begin{tabular}{lrrrrr}", r"\toprule",
           r"Nivel & Procesadas/s & Mediana (ms) & p95 (ms) & Rechazos 503 & Errores (\%) \\", r"\midrule"]
    for linea in lineas[4:]:
        celdas = [c.strip().replace("±", r"$\pm$").replace(".", ",") for c in linea.strip("|").split("|")]
        tex.append(" & ".join(celdas) + r" \\")
    tex += [r"\bottomrule", r"\end{tabular}"]
    (carpeta / "repeticiones.tex").write_text("\n".join(tex) + "\n")


def resumir(carpeta: Path) -> list[dict]:
    filas = leer(carpeta)
    guardar_tablas(carpeta, filas)
    guardar_graficas(carpeta, filas)
    print(f"== {carpeta}")
    print((carpeta / "tabla.md").read_text())
    return filas


if __name__ == "__main__":
    carpeta = Path(sys.argv[1])
    reps = sorted(p for p in carpeta.glob("rep*") if p.is_dir())
    if reps:
        guardar_repeticiones(carpeta, [resumir(r) for r in reps])
        print((carpeta / "repeticiones.md").read_text())
    else:
        resumir(carpeta)
