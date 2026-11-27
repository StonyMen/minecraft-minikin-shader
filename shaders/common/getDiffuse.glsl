#ifndef COMMON_GET_DIFFUSE_GLSL
#define COMMON_GET_DIFFUSE_GLSL

#include "/shader.h"

// how much direct light reaches a surface, as a 0-1 factor. fogMix is passed in
// instead of being read from the caller's varying, so this file has no hidden
// dependency on who includes it
float getDiffuse(float sunHeight, float skyLight, bool isThin, float fogAmount) {
        //  reduce under water
  return (isEyeInWater == 0 ? 1.0 : DIFFUSE_UNDERWATER)
        //  reduce with fog
          * (1.0 - fogAmount)
        //  reduce with rain strength
          * (1.0 - rainStrength)
        //  thin objects have constant diffuse
          * (isThin ? DIFFUSE_THIN
                    : clamp(2.5*dot(normalize(gl_NormalMatrix * gl_Normal),
                                    normalize(shadowLightPosition)), -0.3333, 1.0))
        // fade transition between night and day
          * clamp(0.1*abs(sunHeight) - 0.4453, 0.0, 1.0);
}

#endif
