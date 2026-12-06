// Vista previa en vivo de "Neón" (neon_bordes + desenfoque gaussiano + neon_compone):
// bordes de Sobel coloreados según su dirección, con brillo difuso sobre negro.
// El brillo se aproxima con 16 muestras en vez de las dos pasadas gaussianas del servidor.
#version 460 core
#include <flutter/runtime_effect.glsl>

precision highp float;

uniform vec2 uTam;
uniform float uParam;   // ganancia (1.5, 2.5, 4.0)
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

// Color HSV del gradiente: el tono sale de la dirección y el brillo de la magnitud.
vec3 colorBorde(float gx, float gy) {
  float mag = min(1.0, length(vec2(gx, gy)) * uParam);
  if (mag <= 0.0) return vec3(0.0);  // atan(0, 0) no está definido en GLSL
  float h = (atan(gy, gx) + 3.14159265) / 6.28318531;
  vec3 k = clamp(abs(fract(h + vec3(0.0, 2.0, 1.0) / 3.0) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
  return mag * k;
}

vec3 sobel(vec2 p) {
  float a = lum(p + vec2(-1.0, -1.0)), b = lum(p + vec2(0.0, -1.0)), c = lum(p + vec2(1.0, -1.0));
  float d = lum(p + vec2(-1.0, 0.0)), f = lum(p + vec2(1.0, 0.0));
  float g = lum(p + vec2(-1.0, 1.0)), h = lum(p + vec2(0.0, 1.0)), i = lum(p + vec2(1.0, 1.0));
  return colorBorde((c + 2.0 * f + i) - (a + 2.0 * d + g), (g + 2.0 * h + i) - (a + 2.0 * b + c));
}

// Versión barata (diferencias centrales x2 ≈ Sobel) para las muestras del brillo.
vec3 bordeRapido(vec2 p) {
  float gx = 2.0 * (lum(p + vec2(1.0, 0.0)) - lum(p - vec2(1.0, 0.0)));
  float gy = 2.0 * (lum(p + vec2(0.0, 1.0)) - lum(p - vec2(0.0, 1.0)));
  return colorBorde(2.0 * gx, 2.0 * gy);
}

void main() {
  vec2 p = FlutterFragCoord().xy;
  float escala = min(uTam.x, uTam.y);
  float s = max(2.0, 6.0 * escala / 512.0);
  vec3 col = sobel(p);

  vec3 glow = col;
  float pesos = 1.0;
  for (int i = 0; i < 16; i++) {
    float fi = float(i) + 0.5;
    float r = sqrt(fi / 16.0) * 2.5 * s;
    float a = fi * 2.3999632;
    float w = exp(-0.5 * (r * r) / (s * s));
    glow += w * bordeRapido(p + r * vec2(cos(a), sin(a)));
    pesos += w;
  }
  glow /= pesos;
  fragColor = vec4(clamp(col + 1.8 * glow, 0.0, 1.0), 1.0);
}
