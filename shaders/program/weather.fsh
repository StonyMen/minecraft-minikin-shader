#include "/shader.h"

// the opacity option scales the alpha only, so the drops get thinner instead of
// darker - vanilla draws them with a blended colour, not a shaded one

varying vec2 texUV;
varying vec4 color;

void main() {
   vec4 albedo = texture2D(gtexture, texUV) * color;

   albedo.a *= WEATHER_OPACITY;

   gl_FragData[0] = albedo;
}
