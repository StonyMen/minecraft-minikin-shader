#include "/shader.h"

attribute vec4 mc_Entity;

varying float fogMix;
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

   ambient.rgb *= color.a;
   color.a = 1.0;

   if (mc_Entity.x == BLOCK_WATER) {
      float posRandom = random(floor(feetPos.xz) + floor(cameraPosition.xz));

      #if WATER_WAVE_SIZE > 0

         if (abs(normal.y) > 0.8) {
            normal = normalize(normal + getWaterWave(posRandom, feetPos));
         }

      #endif

      reflectivity = WATER_REFLECTIVITY;
      waterTexStrength = getWaterTextureStrength(posRandom);
   }

   normal = encodeNormal(normal);
}
