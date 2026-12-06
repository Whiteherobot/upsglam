// Vista previa en vivo de "Contornos" (laplaciano_gris en servicio_gpu/app/kernels/filtros.cu).
// Corre en la GPU del teléfono solo para el visor de la cámara; la foto la procesa PyCUDA.
#version 460 core
#include <flutter/runtime_effect.glsl>

precision highp float;

uniform vec2 uTam;       // tamaño de la vista en píxeles (lo pone el motor)
uniform float uParam;    // ganancia, igual que el nivel del servidor
uniform float uTiempo;   // segundos (no se usa en este filtro)
uniform sampler2D uEntrada;

out vec4 fragColor;

vec3 pixel(vec2 p) {
  // Bordes con "clamp", como limitar() en CUDA.
  vec2 uv = clamp(p, vec2(0.5), uTam - vec2(0.5)) / uTam;
#ifdef IMPELLER_TARGET_OPENGLES
  uv.y = 1.0 - uv.y;
#endif
  return texture(uEntrada, uv).rgb;
}

float lum(vec2 p) { return dot(pixel(p), vec3(0.299, 0.587, 0.114)); }

void main() {
  vec2 p = FlutterFragCoord().xy;
  float l = lum(p + vec2(0.0, -1.0)) + lum(p + vec2(0.0, 1.0))
          + lum(p + vec2(-1.0, 0.0)) + lum(p + vec2(1.0, 0.0))
          - 4.0 * lum(p);
  float v = clamp(abs(l) * uParam, 0.0, 1.0);
  fragColor = vec4(vec3(v), 1.0);
}
