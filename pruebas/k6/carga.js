// Carga sobre el servicio GPU. Ejemplo (k6 en Docker, red del anfitrión):
//   docker run --rm -i --network host -v "$PWD/pruebas/k6:/k6" grafana/k6:1.4.2 run \
//     -e BASE=http://localhost:8000 -e NIVEL=medio /k6/carga.js
// NIVEL: bajo | medio | alto | estres. Cada uno arranca con 20 s de calentamiento que no se reporta.
import http from "k6/http";
import { check } from "k6";
import { Trend, Counter, Rate } from "k6/metrics";

const BASE = __ENV.BASE || "http://localhost:8000";
const FILTRO = __ENV.FILTRO || "media";
const foto = open(__ENV.FOTO || "/k6/foto.jpg", "b");

const kernel = new Trend("gpu_kernel_ms", true);
const servicio = new Trend("servicio_ms", true);
const rechazos = new Counter("rechazos_cola_503");
const errores = new Rate("errores_no_503");

const niveles = {
  bajo:   [{ duration: "1m", target: 2 }],
  medio:  [{ duration: "1m", target: 8 }],
  alto:   [{ duration: "1m", target: 16 }],
  estres: [{ duration: "30s", target: 16 }, { duration: "1m", target: 48 }, { duration: "30s", target: 2 }, { duration: "1m", target: 2 }],
};

export const options = {
  scenarios: {
    calentamiento: { executor: "constant-vus", vus: 1, duration: "20s", tags: { fase: "calentamiento" } },
    carga: { executor: "ramping-vus", startTime: "20s", startVUs: 1, stages: niveles[__ENV.NIVEL || "medio"], tags: { fase: "medicion" } },
  },
  summaryTrendStats: ["med", "p(95)", "avg", "min", "max"],
  thresholds: { "http_req_duration{fase:medicion}": ["p(95)<5000"], "errores_no_503{fase:medicion}": ["rate<0.01"] },
};

export default function () {
  const r = http.post(`${BASE}/api/v1/solicitudes?esperar=true`, {
    imagen: http.file(foto, "foto.jpg", "image/jpeg"), filtro: FILTRO, nivel: "medio",
  });
  if (r.status === 503) { rechazos.add(1); errores.add(false); return; }
  errores.add(r.status !== 200);
  if (check(r, { "200 completada": (x) => x.status === 200 })) {
    const d = r.json();
    kernel.add(d.metricas_gpu.kernel_ms);
    servicio.add(d.tiempos_ms.servicio);
  }
}
