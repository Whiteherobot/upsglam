// Vista previa en vivo de "Acuarela" (bilateral_compartida iterado + acuarela_compone):
// manchas suaves, pigmento oscuro en los bordes y textura de papel. En el visor se hace una
// sola pasada bilateral de 25 muestras (el servidor repite la de 81 varias veces).
#version 460 core
#include <flutter/runtime_effect.glsl>

precision highp float;

uniform vec2 uTam;
uniform float uParam;   // iteraciones del servidor (2, 3, 5): aquí, cuánto suaviza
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

float lum(vec2 p) { return dot(pixel(p), vec3(0.299, 0.587, 0.114)); }

float hash01(vec2 c, float s) {
  vec3 p3 = fract(vec3(c.x, c.y, s) * vec3(0.1031, 0.1030, 0.0973));
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

void main() {
  vec2 p = FlutterFragCoord().xy;
  vec3 centro = pixel(p);

  // Bilateral: pesa por distancia y por parecido de color (sigma de rango crece con uParam).
  float rangoS = 1800.0 * uParam / (255.0 * 255.0);
  vec3 suma = vec3(0.0);
  float total = 0.0;
  for (int dy = -2; dy <= 2; dy++) {
    for (int dx = -2; dx <= 2; dx++) {
      vec2 d = vec2(float(dx), float(dy)) * 2.0;
      vec3 c = pixel(p + d);
      vec3 dc = c - centro;
      float w = exp(-dot(d, d) / 18.0 - dot(dc, dc) / rangoS);
      suma += w * c;
      total += w;
    }
  }
  vec3 suave = suma / total;

  // Bordes (Sobel de la luminancia): ahí se acumula el pigmento.
  float a = lum(p + vec2(-1.0, -1.0)), b = lum(p + vec2(0.0, -1.0)), c = lum(p + vec2(1.0, -1.0));
  float d = lum(p + vec2(-1.0, 0.0)), f = lum(p + vec2(1.0, 0.0));
  float g = lum(p + vec2(-1.0, 1.0)), h = lum(p + vec2(0.0, 1.0)), i = lum(p + vec2(1.0, 1.0));
  float gx = (c + 2.0 * f + i) - (a + 2.0 * d + g);
  float gy = (g + 2.0 * h + i) - (a + 2.0 * b + c);
  float e = length(vec2(gx, gy));

  // Papel: ruido de valor suavizado en celdas de 7 px.
  vec2 fp = p / 7.0;
  vec2 cel = floor(fp);
  vec2 tt = fp - cel;
  tt = tt * tt * (3.0 - 2.0 * tt);
  float n00 = hash01(cel, 77.0), n10 = hash01(cel + vec2(1.0, 0.0), 77.0);
  float n01 = hash01(cel + vec2(0.0, 1.0), 77.0), n11 = hash01(cel + vec2(1.0), 77.0);
  float ruido = mix(mix(n00, n10, tt.x), mix(n01, n11, tt.x), tt.y);

  float factorBorde = 1.0 - 0.5 * min(1.0, 2.0 * e);
  float papel = 1.0 + 0.16 * (ruido - 0.5);
  vec3 v = suave * factorBorde;
  v = 1.0 - (1.0 - v) * 0.85;
  v *= papel;
  fragColor = vec4(clamp(v, 0.0, 1.0), 1.0);
}
