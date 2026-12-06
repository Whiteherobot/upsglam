// Vista previa en vivo de "Glitch VHS" (glitch_vhs en servicio_gpu/app/kernels/filtros.cu):
// franjas corridas, bloques corruptos, canales RGB separados, color corrido, estática y scanlines.
// En el visor la "semilla" cambia unas veces por segundo para que la cinta tiemble.
#version 460 core
#include <flutter/runtime_effect.glsl>

precision highp float;

uniform vec2 uTam;
uniform float uParam;   // intensidad (0.5, 1.0, 1.6)
uniform float uTiempo;
uniform sampler2D uEntrada;

out vec4 fragColor;

vec3 pixel(vec2 p) {
  vec2 uv = clamp(p, vec2(0.5), uTam - vec2(0.5)) / uTam;
#ifdef IMPELLER_TARGET_OPENGLES
  uv.y = 1.0 - uv.y;
#endif
  return texture(uEntrada, uv).rgb;
}

float hash01(vec2 c, float s) {
  vec3 p3 = fract(vec3(c.x, c.y, s) * vec3(0.1031, 0.1030, 0.0973));
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  float x = floor(pos.x);
  float y = floor(pos.y);
  float intensidad = uParam;
  float escala = min(uTam.x, uTam.y);
  float semilla = 1985.0 + floor(uTiempo * 6.0);

  float e = escala / 512.0;
  float hb = max(4.0, floor(escala / 40.0));
  float b = floor(y / hb);
  float dxBanda = 0.0;
  if (hash01(vec2(b, 0.0), semilla) < 0.22 * intensidad) {
    dxBanda = floor((hash01(vec2(b, 1.0), semilla) - 0.5) * 0.12 * uTam.x * intensidad + 0.5);
  }
  float xs = x + dxBanda
           + sin(y * 0.045 / e + hash01(vec2(0.0), semilla) * 6.283) * 2.5 * e * intensidad;

  float bl = max(8.0, floor(escala / 24.0));
  vec2 bxy = floor(vec2(x, y) / bl);
  bool bloque = hash01(bxy, semilla + 7.0) < 0.05 * intensidad;
  float ys = y;
  if (bloque) {
    xs += floor((hash01(bxy, semilla + 8.0) - 0.5) * 4.0 * bl);
    ys += floor((hash01(bxy, semilla + 9.0) - 0.5) * 2.0 * bl);
  }

  float divisor = max(1.0, floor(hb / 2.0));
  float off = floor((3.0 + 4.0 * hash01(vec2(floor(y / divisor), 2.0), semilla)) * e * intensidad + 0.5);

  // Canales corridos: R a la derecha, B a la izquierda.
  float rC = pixel(vec2(xs + off, ys) + 0.5).r;
  float gC = pixel(vec2(xs, ys) + 0.5).g;
  float bC = pixel(vec2(xs - off, ys) + 0.5).b;
  float yC = 0.299 * rC + 0.587 * gC + 0.114 * bC;

  // Color corrido: el croma se promedia en 9 muestras horizontales (como la cinta).
  float sumaU = 0.0;
  float sumaV = 0.0;
  for (int i = -4; i <= 4; i++) {
    float dx = float(i);
    float r = pixel(vec2(xs + dx + off, ys) + 0.5).r;
    float g = pixel(vec2(xs + dx, ys) + 0.5).g;
    float bv = pixel(vec2(xs + dx - off, ys) + 0.5).b;
    float lum = 0.299 * r + 0.587 * g + 0.114 * bv;
    sumaU += bv - lum;
    sumaV += r - lum;
  }
  vec3 res;
  res.r = yC + sumaV / 9.0;
  res.b = yC + sumaU / 9.0;
  res.g = (yC - 0.299 * res.r - 0.114 * res.b) / 0.587;

  if (hash01(vec2(floor(y / 2.0), 3.0), semilla) < 0.015 * intensidad) {
    res = 0.5 * res + 0.5 * hash01(vec2(x, y), semilla + 4.0);
  }
  float periodo = max(2.0, floor(escala / 256.0));
  if (mod(y, periodo) < 0.5) res *= 0.72;
  if (bloque) res = (floor(res * 255.0 / 64.0) * 64.0 + 32.0) / 255.0;

  fragColor = vec4(clamp(res, 0.0, 1.0), 1.0);
}
