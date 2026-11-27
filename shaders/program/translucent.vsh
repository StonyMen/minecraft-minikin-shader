#include "/shader.h"

// the translucent stage: water, glass, ice, stained glass, slime and the other
// see-through blocks. it runs before the composite pass, so it writes the same
// reflection buffers lit.fsh writes and common/ssr.glsl traces them later

attribute vec4 mc_Entity;

// everything here is constant across a face or comes from a lightmap lookup, so
// it is cheaper to interpolate than to recompute per fragment
varying float fogMix;
// 0-1, how much this surface reflects. water carries WATER_REFLECTIVITY, glass
// GLASS_REFLECTIVITY, and the strength option is applied once in ssr.glsl
varying float reflectivity;
varying float waterTexStrength;
varying vec2 lightUV;
varying vec2 texUV;
varying vec3 feetPos;
varying vec3 gradientFogColor;
varying vec3 normal;
varying vec4 ambient;
varying vec4 color;

#include "/common/math.glsl"
#include "/common/transformations.glsl"
#include "/common/getFogMix.glsl"
#include "/common/getFogColor.glsl"
#include "/common/getAmbientColor.glsl"
#include "/common/getViewPosition.glsl"
#include "/common/getWaterTextureStrength.glsl"
#include "/common/getWaterWave.glsl"

void main() {
   gl_Position = ftransform();

   float sunHeight = view2feet(sunPosition).y;

   color            = gl_Color;
   texUV            = (gl_TextureMatrix[0] * gl_MultiTexCoord0).st;
   lightUV          = (gl_TextureMatrix[1] * gl_MultiTexCoord1).st;
   normal           = gl_Normal;
   ambient          = getAmbientColor(lightUV.t, sunHeight);
   reflectivity     = GLASS_REFLECTIVITY;
   waterTexStrength = 0.0;

   feetPos = view2feet(getViewPosition());
   fogMix = getFogMix(feetPos);
   gradientFogColor = getFogColor(fogMix, feetPos);

   // vanilla puts the block's transparency in the vertex alpha. that value is
   // folded into the light here and the alpha reset, because the fragment stage
   // rebuilds the opacity from WATER_A so the setting always has the last word
   ambient.rgb *= color.a;
   color.a = 1.0;

   if (mc_Entity.x == BLOCK_WATER) {
      // one random per block, not per fragment: the waves and the still-water
      // glint have to stay attached to their block or they crawl when moving
      float posRandom = random(floor(feetPos.xz) + floor(cameraPosition.xz));

      #if WATER_WAVE_SIZE > 0

         // only a horizontal surface gets the wave offset; the sides of a water
         // block are vertical and tilting their normal breaks the reflections
         if (abs(normal.y) > 0.8) {
            normal = normalize(normal + getWaterWave(posRandom, feetPos));
         }

      #endif

      reflectivity = WATER_REFLECTIVITY;
      waterTexStrength = getWaterTextureStrength(posRandom);
   }

   normal = encodeNormal(normal);
}
