// Vista previa en vivo de "Película" (pelicula_luces + desenfoque gaussiano + pelicula_compone):
// curva cálida, halación en las luces, viñeta y grano. El halo se aproxima con 16 muestras
// en espiral en vez de las dos pasadas gaussianas del servidor.
#version 460 core
#include <flutter/runtime_effect.glsl>

precision highp float;

uniform vec2 uTam;
uniform float uParam;   // intensidad (0.5, 0.8, 1.0)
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

// Luces que "sangran": solo lo que pasa de 0.7 de luminancia, teñido de rojo.
vec3 luces(vec2 p) {
  float h = max(dot(pixel(p), vec3(0.299, 0.587, 0.114)) - 0.7, 0.0);
  return h * vec3(1.0, 0.35, 0.15);
}

void main() {
  vec2 p = FlutterFragCoord().xy;
  float escala = min(uTam.x, uTam.y);
  float s = max(2.0, 12.0 * escala / 512.0);

  vec3 halo = luces(p);
  float pesos = 1.0;
  for (int i = 0; i < 16; i++) {
    float fi = float(i) + 0.5;
    float r = sqrt(fi / 16.0) * 2.5 * s;
    float a = fi * 2.3999632;  // ángulo dorado
    float w = exp(-0.5 * (r * r) / (s * s));
    halo += w * luces(p + r * vec2(cos(a), sin(a)));
    pesos += w;
  }
  halo /= pesos;

  vec2 n = (p - 0.5 * uTam) / (0.5 * uTam);
  float vi = 1.0 - 0.35 * dot(n, n);
  float grano = hash01(floor(p), 1234.0 + floor(uTiempo * 24.0)) - 0.5;

  vec3 original = pixel(p);
  vec3 v = original * 0.9 + 0.06;
  v *= vec3(1.08, 1.0, 0.88);
  v += 0.25 * (v - v * v) * vec3(1.0, 0.6, 0.2);
  v += 1.2 * halo;
  v *= vi;
  v += 0.1 * grano;
  fragColor = vec4(clamp(original + uParam * (v - original), 0.0, 1.0), 1.0);
}
