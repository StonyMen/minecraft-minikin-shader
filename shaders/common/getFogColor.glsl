#ifndef COMMON_GET_FOG_COLOR_GLSL
#define COMMON_GET_FOG_COLOR_GLSL

#include "/common/transformations.glsl"

// over the overworld the fog picks up sky colour with height, so a horizon seen
// from a mountain is not the same flat colour as one seen from sea level
vec3 getFogColor(float fogAmount, vec3 feetPos) {
   #ifdef OVERWORLD
      return mix(fogColor, skyColor, fogAmount * clamp(0.006*feetPos.y, 0.0, 1.0));
   #else
      return fogColor;
   #endif
}

#endif
