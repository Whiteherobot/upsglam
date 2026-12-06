// Carga sobre UPSGlam. Ejemplo (k6 en Docker, red del anfitrión):
//   docker run --rm -i --network host -v "$PWD/pruebas/k6:/k6" grafana/k6:1.4.2 run \
//     -e BASE=http://localhost:8000 -e NIVEL=medio /k6/carga.js
// Con k6 instalado: k6 run -e NIVEL=medio -e FOTO=foto.jpg pruebas/k6/carga.js
//
// A través de WebFlux (lo que usa la app): -e MODO=backend -e BASE=http://localhost:8080
//   Cuentas: CUENTAS=cuentas.json (lista [{"correo","clave"}], al menos 2) más SUPABASE_URL y
//   SUPABASE_ANON_KEY. El setup inicia sesión con cada una y reparte los usuarios virtuales entre ellas.
//   Por cada procesamiento descarga el resultado de Storage (el tiempo completo = procesar + descargar),
//   verifica solicitud–usuario–resultado y que llegue un JPEG válido igual al de referencia (calculado en
//   el setup con la misma foto y filtro). Cada 5 iteraciones prueba el aislamiento: el dueño puede leer
//   su procesamiento y otra cuenta recibe 404.
//   Con TOKEN=<JWT> en vez de CUENTAS usa una sola cuenta y no prueba el aislamiento.
//
// NIVEL: bajo | medio | alto | estres. Cada uno arranca con 20 s de calentamiento que no se reporta.
// En estres, al bajar la carga sigue 1 min de recuperación con 2 usuarios: todas deben dar 200
// sin reiniciar el servicio (la cola acotada se vacía sola).
import http from "k6/http";
import encoding from "k6/encoding";
import crypto from "k6/crypto";
import { check } from "k6";
import exec from "k6/execution";
import { Trend, Counter, Rate } from "k6/metrics";

const BASE = __ENV.BASE || "http://localhost:8000";
const FILTRO = __ENV.FILTRO || "media";
const BACKEND = __ENV.MODO === "backend";
const foto = open(__ENV.FOTO || "/k6/foto.jpg", "b");
const cuentasArchivo = BACKEND && __ENV.CUENTAS ? JSON.parse(open(__ENV.CUENTAS)) : [];

const kernel = new Trend("gpu_kernel_ms", true);
const servicio = new Trend("servicio_ms", true);
// HTTP de la petición que procesa; en modo backend, además, el procesamiento completo con la descarga.
// Las GET de verificación de aislamiento no entran en estas latencias ni en el conteo.
const latencia = new Trend("lat_procesar_ms", true);
const completo = new Trend("lat_completo_ms", true);
const descarga = new Trend("lat_descarga_ms", true);
const imagenValida = new Rate("imagen_valida");
const igualReferencia = new Rate("igual_a_referencia");
const intentos = new Counter("intentos_procesar");
const rechazos = new Counter("rechazos_cola_503");
const errores = new Rate("errores_no_503");
const procesadas = new Counter("procesadas_200");
const verificacion = new Rate("verificacion_usuario_resultado");
const aislamiento = new Rate("aislamiento_entre_usuarios");

const niveles = {
  bajo:   [{ duration: "1m", target: 2 }],
  medio:  [{ duration: "1m", target: 8 }],
  alto:   [{ duration: "1m", target: 16 }],
  estres: [{ duration: "30s", target: 16 }, { duration: "1m", target: 48 }, { duration: "15s", target: 0 }],
};
const NIVEL = __ENV.NIVEL || "medio";
const ok_recuperacion = new Rate("ok_recuperacion");

// Bloque 1 - Escenarios y umbrales
// Recuperación: empieza cuando termina el estrés (20 s + 1 min 45 s) y deja 5 s de pausa.
const escenarios = {
  calentamiento: { executor: "constant-vus", vus: 1, duration: "20s", tags: { fase: "calentamiento" } },
  carga: { executor: "ramping-vus", startTime: "20s", startVUs: 1, stages: niveles[NIVEL], tags: { fase: "medicion" } },
};
const umbrales = { "lat_procesar_ms{fase:medicion}": ["p(95)<5000"], "errores_no_503{fase:medicion}": ["rate<0.01"],
  // Sin límite real: solo para que el resumen exportado traiga estas cifras separadas por fase.
  "procesadas_200{fase:medicion}": ["count>=0"], "rechazos_cola_503{fase:medicion}": ["count>=0"],
  "intentos_procesar{fase:medicion}": ["count>=0"], "gpu_kernel_ms{fase:medicion}": ["med>=0"],
  "servicio_ms{fase:medicion}": ["med>=0"] };
if (BACKEND) {
  umbrales["lat_completo_ms{fase:medicion}"] = ["p(95)<5000"];
  umbrales["lat_descarga_ms{fase:medicion}"] = ["med>=0"];
  umbrales["imagen_valida"] = ["rate>0.999"];
  umbrales["igual_a_referencia"] = ["rate>=0"];   // se reporta, no se exige
  umbrales["verificacion_usuario_resultado"] = ["rate>0.999"];
  if (cuentasArchivo.length >= 2) umbrales["aislamiento_entre_usuarios"] = ["rate>0.999"];
}
if (NIVEL === "estres") {
  escenarios.recuperacion = { executor: "constant-vus", vus: 2, duration: "1m", startTime: "130s",
                              tags: { fase: "recuperacion" } };
  umbrales["ok_recuperacion"] = ["rate>0.99"];
  umbrales["lat_procesar_ms{fase:recuperacion}"] = ["p(95)<5000"];
}

export const options = {
  scenarios: escenarios,
  summaryTrendStats: ["med", "p(95)", "avg", "min", "max"],
  thresholds: umbrales,
};

// Bloque 2 - Sesiones (solo modo backend): un JWT por cuenta y el id de usuario que trae dentro
export function setup() {
  if (!BACKEND) return { cuentas: [] };
  if (cuentasArchivo.length === 0) {
    if (!__ENV.TOKEN) throw new Error("Modo backend: falta CUENTAS=cuentas.json o TOKEN=<JWT>");
    const id = JSON.parse(encoding.b64decode(__ENV.TOKEN.split(".")[1], "rawurl", "s")).sub;
    return referencia([{ token: __ENV.TOKEN, id }]);
  }
  const cuentas = cuentasArchivo.map((c) => {
    const r = http.post(`${__ENV.SUPABASE_URL}/auth/v1/token?grant_type=password`,
      JSON.stringify({ email: c.correo, password: c.clave }),
      { headers: { apikey: __ENV.SUPABASE_ANON_KEY, "Content-Type": "application/json" }, tags: { tipo: "sesion" } });
    if (r.status !== 200) throw new Error(`No se pudo iniciar sesión con ${c.correo}: HTTP ${r.status} ${r.body}`);
    return { token: r.json("access_token"), id: r.json("user.id") };
  });
  return referencia(cuentas);
}

// Resultado validado del mismo escenario: un procesamiento fuera de la medición cuyo JPEG sirve de referencia.
function referencia(cuentas) {
  const r = http.post(`${BASE}/api/procesamientos`,
    { imagen: http.file(foto, "foto.jpg", "image/jpeg"), filtro: FILTRO, nivel: "medio" },
    { headers: { Authorization: `Bearer ${cuentas[0].token}` }, tags: { tipo: "referencia" } });
  if (r.status !== 200) throw new Error(`El procesamiento de referencia falló: HTTP ${r.status} ${r.body}`);
  const img = http.get(r.json("url_resultado"), { responseType: "binary", tags: { tipo: "referencia" } });
  if (img.status !== 200) throw new Error(`No se pudo descargar la referencia: HTTP ${img.status}`);
  return { cuentas, hashReferencia: crypto.sha256(img.body, "hex") };
}

function esJpeg(cuerpo) {
  const b = new Uint8Array(cuerpo);
  return b.length > 4 && b[0] === 0xff && b[1] === 0xd8 && b[b.length - 2] === 0xff && b[b.length - 1] === 0xd9;
}

// Bloque 3 - Una iteración: procesar y, en modo backend, verificar
export default function (datos) {
  const cuerpo = { imagen: http.file(foto, "foto.jpg", "image/jpeg"), filtro: FILTRO, nivel: "medio" };
  const n = datos.cuentas.length;
  const cuenta = n ? datos.cuentas[(exec.vu.idInTest - 1) % n] : null;
  const r = BACKEND
    ? http.post(`${BASE}/api/procesamientos`, cuerpo,
        { headers: { Authorization: `Bearer ${cuenta.token}` }, tags: { tipo: "procesar" } })
    : http.post(`${BASE}/api/v1/solicitudes?esperar=true`, cuerpo, { tags: { tipo: "procesar" } });
  intentos.add(1);
  if (exec.scenario.name === "recuperacion") ok_recuperacion.add(r.status === 200);
  if (r.status === 503) { rechazos.add(1); errores.add(false); return; }
  errores.add(r.status !== 200);
  if (!check(r, { "200 completada": (x) => x.status === 200 })) return;
  // La latencia es solo de respuestas 200: los 503 vuelven al instante y bajarían la mediana.
  latencia.add(r.timings.duration);

  procesadas.add(1);
  const d = r.json();
  kernel.add(d.metricas_gpu.kernel_ms);
  servicio.add(BACKEND ? d.metricas_gpu.servicio_ms : d.tiempos_ms.servicio);
  if (!BACKEND) return;

  // Descarga del resultado: sin esto la tarea no está completa para el usuario.
  const img = http.get(d.url_resultado, { responseType: "binary", tags: { tipo: "descarga" } });
  descarga.add(img.timings.duration);
  completo.add(r.timings.duration + img.timings.duration);
  const valida = img.status === 200 && esJpeg(img.body);
  imagenValida.add(check(img, { "resultado descargado y es JPEG": () => valida }));
  if (valida) igualReferencia.add(crypto.sha256(img.body, "hex") === datos.hashReferencia);

  // Solicitud–usuario–resultado: lo que volvió es de esta solicitud y quedó guardado a nombre de quien la pidió.
  verificacion.add(check(d, {
    "resultado completado con el filtro pedido": (x) => x.estado === "completada" && x.filtro === FILTRO && x.nivel === "medio",
    "resultado guardado en la carpeta del usuario": (x) =>
      typeof x.url_resultado === "string" && x.url_resultado.includes(`/resultados/${cuenta.id}/${x.id}`),
    "métricas GPU presentes": (x) => !!x.metricas_gpu && x.metricas_gpu.hilos_totales >= x.metricas_gpu.pixeles,
  }));

  // Aislamiento: cada 5 iteraciones, el dueño lee su procesamiento y otra cuenta no puede verlo.
  if (n >= 2 && exec.vu.iterationInScenario % 5 === 0) {
    const otra = datos.cuentas[((exec.vu.idInTest - 1) % n + 1) % n];
    const propio = http.get(`${BASE}/api/procesamientos/${d.id}`,
      { headers: { Authorization: `Bearer ${cuenta.token}` }, tags: { tipo: "verificacion" } });
    const ajeno = http.get(`${BASE}/api/procesamientos/${d.id}`,
      { headers: { Authorization: `Bearer ${otra.token}` }, tags: { tipo: "verificacion" } });
    aislamiento.add(check(null, {
      "el dueño ve su procesamiento": () => propio.status === 200 && propio.json("id") === d.id,
      "otra cuenta recibe 404": () => ajeno.status === 404,
    }));
  }
}
