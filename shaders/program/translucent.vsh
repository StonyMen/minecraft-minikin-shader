#include "/shader.h"

// the translucent stage: water, glass, ice, stained glass, slime and the other
// see-through blocks. it runs before the composite pass, so it writes the same
// reflection buffers lit.fsh writes and common/ssr.glsl traces them later

attribute vec4 mc_Entity;

// everything here is constant across a face or comes from a lightmap lookup, so
// it is cheaper to interpolate than to recompute per fragment
varying float fogMix;
// 0-1, how much this surface reflects. water carries WATER_REFLECTIVITY, every
// other surface starts at 0 and, if it has a row in the table, is recomputed
// from the texture in the fragment stage. the strength option is applied once
// in ssr.glsl
varying float reflectivity;
// the table row this surface belongs to, if any. glass and ice are tuned in the
// same table as the opaque blocks, so the class means the same thing on both
// sides of the pipeline
varying vec3 reflectivityParams;
varying float hasReflectivity;
varying float waterTextureStrength;
varying vec2 lightUV;
varying vec2 texUV;
varying vec3 feetPos;
varying vec3 gradientFogColor;
varying vec3 normal;
varying vec4 ambient;
varying vec4 color;

#ifdef THE_END
   varying vec3 endTint;
#endif

// see program/translucent.fsh: the flash lights this stage too
#ifdef END_FLASH_SHADOWS
   varying float diffuse;
#endif

#include "/common/math.glsl"
#include "/common/transformations.glsl"
#include "/common/getFogMix.glsl"
#include "/common/getFogColor.glsl"
#include "/common/getAmbientColor.glsl"
#include "/common/getViewPosition.glsl"
#include "/common/getWaterTextureStrength.glsl"
#include "/common/getWaterWave.glsl"
#include "/common/blockReflectivity.glsl"

void main() {
   gl_Position = ftransform();

   float sunHeight = view2feet(sunPosition).y;

   color                = gl_Color;
   texUV                = (gl_TextureMatrix[0] * gl_MultiTexCoord0).st;
   lightUV              = (gl_TextureMatrix[1] * gl_MultiTexCoord1).st;
   normal               = gl_Normal;
   ambient              = getAmbientColor(lightUV.t, sunHeight);
   // same violet fill the opaque stage applies, so water and glass do not keep
   // the overworld's colour temperature in the end
   #ifdef THE_END
      endTint = END_AMBIENT_TINT + END_AMBIENT_TILT*(gl_NormalMatrix * gl_Normal).xyz;
   #endif
   reflectivity         = 0.0;
   waterTextureStrength = 0.0;

   // a surface with a row takes its strength from the fragment stage, where the
   // texture luma is available. one without a row keeps 0, so the table is the
   // only place a translucent surface can get a reflection from
   float tableOffset = mc_Entity.x - REFLECTIVITY_INDEX_BASE;
   bool inTable = tableOffset >= 1.0 && tableOffset <= float(REFLECTIVITY_COUNT - 1);
   hasReflectivity = inTable ? 1.0 : 0.0;
   reflectivityParams = inTable ? BLOCK_REFLECTIVITY[int(tableOffset)] : vec3(0.0);

   feetPos = view2feet(getViewPosition());
   fogMix = getFogMix(feetPos);
   gradientFogColor = getFogColor(fogMix, feetPos);

   #ifdef END_FLASH_SHADOWS
      diffuse = clamp(2.5*dot(normalize(gl_NormalMatrix * gl_Normal),
                              normalize(shadowLightPosition)),
                      -0.3333, 1.0)
              * (1.0 - fogMix)
              * endFlashIntensity;
   #endif

   // vanilla puts the block's transparency in the vertex alpha. that value is
   // folded into the light here and the alpha reset, because the fragment stage
   // rebuilds the opacity from WATER_MAX_OPACITY so the setting always has the last word
   ambient.rgb *= color.a;
   color.a = 1.0;

   if (mc_Entity.x == BLOCK_WATER) {
      // one noise per block, not per fragment: the waves and the still-water
      // glint have to stay attached to their block or they crawl when moving
      float blockNoise = hash2(floor(feetPos.xz) + floor(cameraPosition.xz));

      #if WATER_WAVE_SIZE > 0

         // only a horizontal surface gets the wave offset; the sides of a water
         // block are vertical and tilting their normal breaks the reflections
         if (abs(normal.y) > 0.8) {
            normal = normalize(normal + getWaterWave(blockNoise, feetPos));
         }

      #endif

      reflectivity = WATER_REFLECTIVITY;
      waterTextureStrength = getWaterTextureStrength(blockNoise);
   }

   normal = encodeNormal(normal);
}
