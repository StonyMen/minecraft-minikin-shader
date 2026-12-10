#include "/shader.h"

// see program/translucent.vsh for the stage itself. the water keeps its own fixed
// value while glass and ice take theirs from the reflectivity table, so the two
// paths meet again here only because they share the same buffers

varying float fogMix;
varying float reflectivity;
// the table row this surface belongs to, carried over from the vertex stage: the
// strength itself can only be computed here, where the texture is sampled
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

// the flash is the end's only directional light, so the half transparent stage
// takes the same one the opaque stage does
#ifdef END_FLASH_SHADOWS
   varying float diffuse;

   #include "/common/transformations.glsl"
   #include "/common/getLightStrength.glsl"
#endif

#include "/common/math.glsl"
#include "/common/getTorchColor.glsl"

void main() {
   if (fogMix > 0.999) {
      discard;
   }

   vec4 albedo      = texture2D(gtexture, texUV);
   vec4 ambientTint = ambient;
   vec4 tint        = color;

   float reflectionStrength  = reflectivity;
   float reflectionRoughness = 0.0;

   // water is the only surface whose texture is not drawn as-is: vanilla's
   // water texture is a glint layer with the body colour coming from the tint,
   // so the texture is first cut at its own threshold to keep just the bright
   // streaks, then rebuilt as a flat base plus that glint
   if (reflectivity > WATER_REFLECTIVITY - 0.01) {
      albedo.rgb = rescale(albedo.rgb * waterTextureStrength, vec3(WATER_GLINT_CUTOFF), vec3(1.0));
      albedo.rgb = vec3(WATER_BRIGHTNESS) + WATER_GLINT_BRIGHTNESS * albedo.rgb;

      // pull the biome tint towards its own luminance: 0 is colourless,
      // 1 keeps the vanilla biome colour
      tint.rgb = mix(vec3(luma(tint.rgb)), tint.rgb, WATER_SATURATION);

      tint.a = min(tint.a, WATER_MAX_OPACITY);
   } else if (hasReflectivity > 0.5) {
      // the opaque stage reads the texture luma for this, and glass and ice only
      // have it once the texture is sampled, so the same rule is repeated here.
      // the result is capped below the water value because ssr.glsl treats
      // anything above it as water and scales it with the water slider
      reflectionStrength = min(0.9, max(0.0, (luma(albedo.rgb) - reflectivityParams.y)
                                          * reflectivityParams.x * BLOCK_REFLECTION_SCALE*BLOCK_REFLECTION_STRENGTH));
      reflectionRoughness = reflectivityParams.z;
   }

   #ifdef THE_END
      ambientTint.rgb *= endTint;
   #endif

   // added, never multiplied, exactly like lit.fsh: with no flash the term is
   // zero and a surface keeps the brightness it had before
   #ifdef END_FLASH_SHADOWS
      float albedoLuma = luma(albedo.rgb * tint.rgb);
      float lightBrightness = max(0.0, SUN_LIGHT_BRIGHTNESS - 0.5*pow3(albedoLuma));
      vec3 flashLight = getLightStrength(diffuse, lightUV.t, feetPos);

      ambientTint.rgb += flashLight * lightBrightness * END_FLASH_LIGHT_COLOR * END_FLASH_LIGHT_STRENGTH;
   #endif

   ambientTint.rgb += getTorchColor(lightUV.s, ambientTint.rgb, feetPos);

   albedo *= tint * ambientTint;

   albedo.rgb = mix(albedo.rgb, gradientFogColor, fogMix);

   // same layout as lit.fsh: colour, encoded normal, reflection data. roughness
   // jitters the traced normal, so glass stays a window and ice stays frosted
   /* DRAWBUFFERS:067 */
   gl_FragData[0] = albedo;
   gl_FragData[1] = vec4(normal, 1.0);
   gl_FragData[2] = vec4(reflectionStrength, reflectionRoughness, 0.5, 1.0);
}
