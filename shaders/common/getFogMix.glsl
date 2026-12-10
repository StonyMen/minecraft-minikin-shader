#ifndef COMMON_GET_FOG_MIX_GLSL
#define COMMON_GET_FOG_MIX_GLSL

#include "/shader.h"
#include "/common/math.glsl"

// fogStartMult scales the vanilla start distance: 1.0 keeps it, smaller values
// start the fog farther out
float getFogMixAt(vec3 feetPos, float fogStartMult, float farDist) {
   float len = length(feetPos);
   float cylinderLen = max(length(feetPos.xz), abs(feetPos.y));

   return max(
      rescale(len, fogStartMult * fogStart, fogEnd),
      rescale(cylinderLen, fogStartMult * (farDist - clamp(0.1 * farDist, 4.0, 64.0)), farDist)
   );
}

float getFogMix(vec3 feetPos) {
   #if defined GBUFFERS_SKYTEXTURED
      // the sun and moon sit at a fixed 100 blocks and the sky behind them is
      // fogged with them in view, so under water they must go with it. rain and
      // blindness only pull the terrain fog in closer, and vanilla never fogs the
      // celestial bodies for those, so leave them alone there
      return isEyeInWater > 0 ? rescale(length(feetPos), fogStart, fogEnd) : 0.0;
   #else

   #ifndef ENABLE_FOG
      // with the option off there is no fog, unless an effect such as blindness
      // has pulled fogEnd below the render distance
      if (fogEnd >= far) {
         return 0.0;
      }
   #endif

   if (fogEnd < far) {
      // a fog effect (like blindness) is active
      return getFogMixAt(feetPos, 1.0, far);
   }

   #if defined GBUFFERS_SKYBASIC
      return 0.0;
   #elif defined GBUFFERS_CLOUDS
      // the cloud layer sits beyond the far plane once the camera is low enough,
      // so it fades with distance instead of clipping against it
      return clamp((length(feetPos) - far) * (near * 0.01), 0.0, 1.0);
   #else
      #ifdef OVERWORLD
         // worldTime folded to 0-1 over one day, then turned into a distance
         // from sunset. a larger value starts the fog farther out, so the air is
         // clear at noon and closes in after dark
         float x = worldTime * DAY_FRACTION_PER_TICK;

         x = clamp(25.0*(x < MIDNIGHT ? SUNSET - x : x - SUNRISE) + 0.3,
                  OVERWORLD_FOG_MIN,
                  OVERWORLD_FOG_MAX);

         // rain pulls the fog in whatever the time is
         x = min(x, 1.0 - rainStrength);
      #else
         float x = 1.0;
      #endif

      return getFogMixAt(feetPos, x, far);
   #endif
   #endif
}

#endif
