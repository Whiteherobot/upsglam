// Vista previa en vivo de "Graduación UPS" (graduacion_ups en servicio_gpu/app/kernels/filtros.cu):
// tono azul/dorado UPS + tres capas de confeti, bokeh y birretes. En el visor el confeti cae;
// la foto final la procesa PyCUDA (allí queda quieto).
#version 460 core
#include <flutter/runtime_effect.glsl>

precision highp float;

uniform vec2 uTam;
uniform float uParam;   // densidad (0.6, 1.0, 1.5)
uniform float uTiempo;  // segundos
uniform sampler2D uEntrada;

out vec4 fragColor;

const vec3 AZUL = vec3(0.0, 32.0, 91.0) / 255.0;      // Pantone 281
const vec3 DORADO = vec3(242.0, 169.0, 0.0) / 255.0;  // Pantone 130
const float PI = 3.14159265;

vec3 pixel(vec2 p) {
  vec2 uv = clamp(p, vec2(0.5), uTam - vec2(0.5)) / uTam;
#ifdef IMPELLER_TARGET_OPENGLES
  uv.y = 1.0 - uv.y;
#endif
  return texture(uEntrada, uv).rgb;
}

// Hash en flotantes (en CUDA es entero); mismo papel: un valor 0..1 estable por celda.
float hash01(vec2 c, float s) {
  vec3 p3 = fract(vec3(c.x, c.y, s) * vec3(0.1031, 0.1030, 0.0973));
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

float caja(vec2 q, vec2 b) {
  vec2 d = abs(q) - b;
  return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec3 base = pixel(pos);
  float t = dot(base, vec3(0.299, 0.587, 0.114));
  vec3 res = 0.8 * base + 0.2 * mix(AZUL, DORADO, t);

  float escala = min(uTam.x, uTam.y);
  for (int capa = 0; capa < 3; capa++) {
    float fc = float(capa);
    float tam = max(3.0, escala / (capa == 0 ? 40.0 : (capa == 1 ? 16.0 : 7.0)));
    float suav = capa == 0 ? 1.0 : (capa == 1 ? 2.0 : tam * 0.35);
    float prob = min(0.9, (capa == 0 ? 0.40 : (capa == 1 ? 0.30 : 0.14)) * uParam);
    float celda = tam * 3.0;
    // Cada capa cae a su ritmo (la de adelante, más rápido).
    vec2 p = pos - vec2(0.0, uTiempo * escala * (0.05 + 0.04 * fc));
    vec2 c = floor(p / celda);
    float s = 2026.0 + 101.0 * fc;
    for (int oy = -1; oy <= 1; oy++) {
      for (int ox = -1; ox <= 1; ox++) {
        vec2 ij = c + vec2(float(ox), float(oy));
        if (hash01(ij, s) >= prob) continue;
        vec2 centro = (ij + 0.2 + 0.6 * vec2(hash01(ij, s + 1.0), hash01(ij, s + 2.0))) * celda;
        float k = hash01(ij, s + 4.0);
        bool birrete = capa < 2 && k >= 0.80;
        float hAng = hash01(ij, s + 3.0);
        // Los birretes casi no giran (±25°); el confeti gira libre y además rota al caer.
        float ang = birrete ? (hAng - 0.5) * 0.8727 : hAng * PI + uTiempo * (hAng - 0.5) * 2.0;
        vec2 d = p - centro;
        float u = d.x * cos(ang) + d.y * sin(ang);
        float v = -d.x * sin(ang) + d.y * cos(ang);
        float sdf;
        bool borla = false;
        if (capa == 2) {
          sdf = length(vec2(u, v)) - tam * 0.45;
        } else if (k < 0.45) {
          sdf = caja(vec2(u, v), vec2(tam * 0.5, tam * 0.2));
        } else if (k < 0.80) {
          sdf = length(vec2(u, v)) - tam * 0.32;
        } else {
          // Birrete de frente: tapa (rombo aplanado) + copa debajo + borla dorada.
          float tb = tam * 1.8;
          float tapa = (abs(u) + 2.0 * abs(v) - tb * 0.6) * 0.4472136;
          float copa = caja(vec2(u, v - tb * 0.22), vec2(tb * 0.28, tb * 0.14));
          sdf = min(tapa, copa);
          float bu = u - tb * 0.5;
          float bv = v - tb * 0.45;
          borla = (abs(bu) <= tb * 0.04 && v >= 0.0 && v <= tb * 0.45)
               || (bu * bu + bv * bv <= tb * tb * 0.0049);
        }
        float a = clamp(0.5 - sdf / suav, 0.0, 1.0);
        if (capa == 2) a *= 0.45;
        vec3 color;
        if (birrete) {
          color = AZUL + 30.0 / 255.0;
        } else {
          float h = hash01(ij, s + 5.0);
          color = h < 0.55 ? DORADO * 1.05 : (h < 0.80 ? AZUL + 40.0 / 255.0 : vec3(1.0));
          color *= 0.85 + 0.3 * hash01(ij, s + 6.0);
        }
        if (borla) {
          color = DORADO;
          a = 1.0;
        }
        res = mix(res, color, a);
      }
    }
  }
  fragColor = vec4(clamp(res, 0.0, 1.0), 1.0);
}
