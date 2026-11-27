#ifndef COMMON_GET_WATER_WAVE_GLSL
#define COMMON_GET_WATER_WAVE_GLSL

#include "/shader.h"
#include "/common/math.glsl"

// a small travelling offset added to the water normal. the reach falls off with
// distance so the wave does not sparkle across the whole ocean
vec3 getWaterWave(float random, vec3 feetPos) {
   float v = (WATER_WAVE_REACH / (WATER_WAVE_SIZE - WATER_WAVE_REACH_BIAS))
            / max(1.0, length(feetPos.xz));

   v = min(1.0, v);

   return v * vec3(
      pow3(sin(random * WATER_WAVE_SPEED * frameTimeCounter)),
      0.0,
      pow3(cos(random * WATER_WAVE_SPEED * frameTimeCounter))
   );
}

#endif
