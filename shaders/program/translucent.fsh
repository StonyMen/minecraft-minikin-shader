#include "/shader.h"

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
#include "/common/getTorchColor.glsl"

void main() {
   if (fogMix > 0.999) {
      discard;
   }

   vec4 albedo      = texture2D(gtexture, texUV);
   vec4 ambientTint = ambient;
   vec4 tint        = color;

   if (reflectivity > WATER_REFLECTIVITY - 0.01) {
      albedo.rgb = rescale(albedo.rgb * waterTexStrength, vec3(WATER_GLINT_CUTOFF), vec3(1.0));
      albedo.rgb = vec3(WATER_BRIGHTNESS) + WATER_GLINT_BRIGHTNESS * albedo.rgb;

      // pull the biome tint towards its own luminance: 0 is colourless,
      // 1 keeps the vanilla biome colour
      tint.rgb = mix(vec3(luma(tint.rgb)), tint.rgb, WATER_SATURATION);

      tint.a = min(tint.a, WATER_A);
   }

   ambientTint.rgb += getTorchColor(lightUV.s, ambientTint.rgb, feetPos);

   albedo *= tint * ambientTint;

   albedo.rgb = mix(albedo.rgb, gradientFogColor, fogMix);

   /* DRAWBUFFERS:067 */
   gl_FragData[0] = albedo;
   gl_FragData[1] = vec4(normal, 1.0);
   gl_FragData[2] = vec4(reflectivity, 0.0, 0.5, 1.0);
}
