#ifndef COMMON_GET_DIFFUSE_GLSL
#define COMMON_GET_DIFFUSE_GLSL

#include "/shader.h"

// how much direct light reaches a surface, as a 0-1 factor. fogMix is passed in
// instead of being read from the caller's varying, so this file has no hidden
// dependency on who includes it
float getDiffuse(float sunHeight, float skyLight, bool isThin, float fogAmount) {
   // water, fog and rain all take the directional light away before it lands
   return (isEyeInWater == 0 ? 1.0 : DIFFUSE_UNDERWATER)
          * (1.0 - fogAmount)
          * (1.0 - rainStrength)
          // thin plants are lit from above whichever way the quad faces
          * (isThin ? DIFFUSE_THIN
                    : clamp(2.5*dot(normalize(gl_NormalMatrix * gl_Normal),
                                    normalize(shadowLightPosition)), -0.3333, 1.0))
          // and the whole term fades out around the horizon, so dawn and dusk
          // are a ramp rather than a switch
          * clamp(0.1*abs(sunHeight) - 0.4453, 0.0, 1.0);
}

#endif
