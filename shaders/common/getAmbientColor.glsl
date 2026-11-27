#ifndef COMMON_GET_AMBIENT_COLOR_GLSL
#define COMMON_GET_AMBIENT_COLOR_GLSL

#include "/shader.h"

// ambient light taken from the vanilla lightmap, plus a brightness boost while
// the sun is up so daylight does not read as flat grey
vec4 getAmbientColor(float skyLight, float sunHeight) {
   vec4 ambient = texture2D(lightmap, vec2(AMBIENT_UV.s, skyLight));

   #ifdef OVERWORLD
      float brightness = clamp(screenBrightness, 0.0, 1.0);
      float x = ambient.g;
      // fitted curve over the lightmap's green channel: 0 in deep shadow, about
      // 1 in full daylight. the coefficients are a fit, not tunables
      float boost = (((0.8494 * x + 0.9687) * x - 5.238) * x + 3.711) * x - 0.2864;

      boost = max(0.0, boost);

      // the boost fades out as the brightness setting rises: at full brightness
      // the lightmap is already bright, and adding to it only washes the scene
      // out
      ambient.rgb = mix(
         min(vec3(1.0), ambient.rgb + vec3(boost) * clamp(0.2*sunHeight, 0.0, 1.0)),
         ambient.rgb,
         brightness
      );
   #endif

   return ambient;
}

#endif
