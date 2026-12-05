// Vista previa en vivo de "Nítido" (convolucion_rgb con [[0,-a,0],[-a,1+4a,-a],[0,-a,0]]).
// Corre en la GPU del teléfono solo para el visor; la foto la procesa PyCUDA.
#version 460 core
#include <flutter/runtime_effect.glsl>

precision highp float;

uniform vec2 uTam;
uniform float uParam;   // a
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
  float a = uParam;
  vec3 v = (1.0 + 4.0 * a) * pixel(p)
         - a * (pixel(p + vec2(0.0, -1.0)) + pixel(p + vec2(0.0, 1.0))
              + pixel(p + vec2(-1.0, 0.0)) + pixel(p + vec2(1.0, 0.0)));
  fragColor = vec4(clamp(v, 0.0, 1.0), 1.0);
}
