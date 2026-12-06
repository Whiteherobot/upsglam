// Vista previa en vivo de "Suave" (convolucion_rgb con máscara de promedio k x k).
// Corre en la GPU del teléfono solo para el visor; la foto la procesa PyCUDA.
#version 460 core
#include <flutter/runtime_effect.glsl>

precision highp float;

uniform vec2 uTam;
uniform float uParam;   // k: lado de la máscara (3, 7 o 15)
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

void main() {
  vec2 p = FlutterFragCoord().xy;
  // 8 x 8 muestras repartidas sobre la ventana k x k: mismo promedio con costo fijo.
  vec3 suma = vec3(0.0);
  for (int i = 0; i < 8; i++) {
    for (int j = 0; j < 8; j++) {
      vec2 d = (vec2(float(j), float(i)) + 0.5) / 8.0 * uParam - 0.5 * uParam;
      suma += pixel(p + d);
    }
  }
  fragColor = vec4(suma / 64.0, 1.0);
}
