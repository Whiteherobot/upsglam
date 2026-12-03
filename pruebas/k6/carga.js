// Carga sobre el servicio GPU. Ejemplo (k6 en Docker, red del anfitrión):
//   docker run --rm -i --network host -v "$PWD/pruebas/k6:/k6" grafana/k6:1.4.2 run \
//     -e BASE=http://localhost:8000 -e NIVEL=medio /k6/carga.js
// Con k6 instalado: k6 run -e NIVEL=medio -e FOTO=foto.jpg pruebas/k6/carga.js
// A través de WebFlux: -e MODO=backend -e BASE=http://localhost:8080 -e TOKEN=<JWT de Supabase>
// NIVEL: bajo | medio | alto | estres. Cada uno arranca con 20 s de calentamiento que no se reporta.
// En estres, al bajar la carga sigue 1 min de recuperación con 2 usuarios: todas deben dar 200
// sin reiniciar el servicio (la cola acotada se vacía sola).
import http from "k6/http";
import { check } from "k6";
import exec from "k6/execution";
import { Trend, Counter, Rate } from "k6/metrics";

const BASE = __ENV.BASE || "http://localhost:8000";
const FILTRO = __ENV.FILTRO || "media";
const BACKEND = __ENV.MODO === "backend";
const foto = open(__ENV.FOTO || "/k6/foto.jpg", "b");

const kernel = new Trend("gpu_kernel_ms", true);
const servicio = new Trend("servicio_ms", true);
const rechazos = new Counter("rechazos_cola_503");
const errores = new Rate("errores_no_503");
const procesadas = new Counter("procesadas_200");

const niveles = {
  bajo:   [{ duration: "1m", target: 2 }],
  medio:  [{ duration: "1m", target: 8 }],
  alto:   [{ duration: "1m", target: 16 }],
  estres: [{ duration: "30s", target: 16 }, { duration: "1m", target: 48 }, { duration: "15s", target: 0 }],
};
const NIVEL = __ENV.NIVEL || "medio";
const ok_recuperacion = new Rate("ok_recuperacion");

// Bloque - Recuperación: empieza cuando termina el estrés (20 s + 1 min 45 s) y deja 5 s de pausa.
const escenarios = {
  calentamiento: { executor: "constant-vus", vus: 1, duration: "20s", tags: { fase: "calentamiento" } },
  carga: { executor: "ramping-vus", startTime: "20s", startVUs: 1, stages: niveles[NIVEL], tags: { fase: "medicion" } },
};
const umbrales = { "http_req_duration{fase:medicion}": ["p(95)<5000"], "errores_no_503{fase:medicion}": ["rate<0.01"],
  // Sin límite real: solo para que el resumen exportado traiga estas cifras separadas por fase.
  "procesadas_200{fase:medicion}": ["count>=0"], "rechazos_cola_503{fase:medicion}": ["count>=0"],
  "http_reqs{fase:medicion}": ["count>=0"], "gpu_kernel_ms{fase:medicion}": ["med>=0"],
  "servicio_ms{fase:medicion}": ["med>=0"] };
if (NIVEL === "estres") {
  escenarios.recuperacion = { executor: "constant-vus", vus: 2, duration: "1m", startTime: "130s",
                              tags: { fase: "recuperacion" } };
  umbrales["ok_recuperacion"] = ["rate>0.99"];
  umbrales["http_req_duration{fase:recuperacion}"] = ["p(95)<5000"];
}

export const options = {
  scenarios: escenarios,
  summaryTrendStats: ["med", "p(95)", "avg", "min", "max"],
  thresholds: umbrales,
};

export default function () {
  const cuerpo = { imagen: http.file(foto, "foto.jpg", "image/jpeg"), filtro: FILTRO, nivel: "medio" };
  const r = BACKEND
    ? http.post(`${BASE}/api/procesamientos`, cuerpo, { headers: { Authorization: `Bearer ${__ENV.TOKEN}` } })
    : http.post(`${BASE}/api/v1/solicitudes?esperar=true`, cuerpo);
  if (exec.scenario.name === "recuperacion") ok_recuperacion.add(r.status === 200);
  if (r.status === 503) { rechazos.add(1); errores.add(false); return; }
  errores.add(r.status !== 200);
  if (check(r, { "200 completada": (x) => x.status === 200 })) {
    procesadas.add(1);
    const d = r.json();
    kernel.add(d.metricas_gpu.kernel_ms);
    servicio.add(BACKEND ? d.metricas_gpu.servicio_ms : d.tiempos_ms.servicio);
  }
}
