#ifndef COMMON_GET_WATER_TEXTURE_STRENGTH_GLSL
#define COMMON_GET_WATER_TEXTURE_STRENGTH_GLSL

#include "/shader.h"

// how much of the water texture survives. flowing water keeps all of it, still
// water is damped down to WATER_MIN_GLINT (or hidden entirely when that is -1)
float getWaterTextureStrength(float random) {
   bool isMoving = abs(gl_Normal.x) >= 0.01 || abs(gl_Normal.z) >= 0.01;

   if (isMoving) {
      return 1.0;
   }

   #if WATER_MIN_GLINT >= 0
      return max(random, WATER_STILL_GLINT_SCALE*WATER_MIN_GLINT);
   #else
      return 0.0;
   #endif
}

#endif
