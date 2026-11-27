#ifndef COMMON_GET_LIGHT_COLOR_GLSL
#define COMMON_GET_LIGHT_COLOR_GLSL

#include "/shader.h"
#include "/common/math.glsl"

// the colour of the directional light: warm and slightly red near the horizon,
// white overhead, cool blue once only the moon is left
vec3 getLightColor(float sunHeight, float skyLight) {
   // 1 at the horizon, falling to 0 as the sun climbs: the reddening is only
   // meant for the low sun, not for noon
   float sunRedness = 1.0 - clamp(0.2*sunHeight - 3.929, 0.0, 1.0);

   vec3 lightColor = sunHeight > 0.01
      ? normalize(vec3(1.0 + clamp(sunRedness, 0.12, 1.0), 1.06, 1.0))
      : MOON_LIGHT_COLOR;

   // in a dark spot the light loses its tint, which keeps a coloured light from
   // burning into the only colour there is
   return mix(vec3(luma(lightColor)), lightColor, skyLight);
}

#endif
