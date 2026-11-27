#include "/shader.h"

flat varying float lightSourceLevel;
varying float fogMix;
varying float sunHeight;
varying vec2 lightUV;
varying vec2 texUV;
varying vec3 feetPos;
varying vec3 gradientFogColor;

#ifdef GBUFFERS_TERRAIN
   varying vec4 color;
#else
   flat varying vec4 color;
#endif

#ifdef THE_END
   varying vec3 endTint;
#endif

#if BLOCK_REFLECTIONS > 0
   flat varying vec3 blockReflectivity;
   varying vec3 normal;
#endif

#ifdef GLOWING_ORES
   flat varying float isOre;
#endif

#include "/common/math.glsl"
#include "/common/getTorchColor.glsl"
#include "/common/getAmbientColor.glsl"

// not guarded by THE_END: the portal frame is player built, so the block is
// drawn in the overworld (and anywhere else someone puts it), not only in the end
#include "/common/endPortal.glsl"

#ifdef HAS_SHADOWS
   varying vec3 lightColor;
   varying float diffuse;

   #include "/common/transformations.glsl"
   #include "/common/getLightStrength.glsl"
#endif

void main() {
   #ifdef END_PORTAL
      // cross of the world space derivatives gives the normal of whatever face
      // this fragment belongs to, without spending a varying on it
      vec3 faceNormal = abs(cross(dFdx(feetPos), dFdy(feetPos)));
   #endif

   // the portal blocks share one flat vertex colour, and the generic path below
   // would shade them like a dark block. they are drawn here and never reach the
   // lighting below. this has to run in every dimension - see the include above
   if (isPortalTint(color.rgb)) {
      #ifdef END_PORTAL
         // Iris gives every face the same 0..0.2 uv window, so neighbouring
         // blocks repeat instead of joining up. rebuild the coordinate from
         // world position on the face plane, which coplanar faces then share
         vec3 worldPos = feetPos + cameraPosition;

         vec2 base = (faceNormal.z > max(faceNormal.x, faceNormal.y) ? worldPos.xy
                   : faceNormal.x > faceNormal.y ? worldPos.zy : worldPos.xz)
                   * PORTAL_TEXELS_PER_BLOCK;
      #else
         // vanilla's texProj0 is the screen position, so the same layer stack
         // keeps its camera locked look and no block can seam
         vec2 base = gl_FragCoord.xy / vec2(viewWidth, viewHeight);
      #endif

      gl_FragData[0] = vec4(getPortalColor(base), 1.0);
      gl_FragData[1] = vec4(vec3(0.0), 1.0);
      gl_FragData[2] = vec4(vec3(0.0), 1.0);

      return;
   }

   if (fogMix > 0.999) {
      discard;
   }

   vec4 albedo = texture2D(gtexture, texUV);
   vec4 tint   = color;

   #ifdef GBUFFERS_TERRAIN
      float ambientOcclusion = tint.a;
      tint.a = 1.0;
   #else
      float ambientOcclusion = 1.0;
   #endif

   vec4 ambient = getAmbientColor(lightUV.t, sunHeight);

   #ifdef THE_END
      ambient.rgb *= endTint;
   #endif

   #ifdef GLOWING_ORES
      ambient.rgb = mix(
         ambient.rgb,
         vec3(1.0, 0.9, 0.9),
         isOre * 0.3333*squaredLength(rescale(albedo.rgb, vec3(0.59), vec3(1.0)))
      );
   #endif

   albedo *= tint;

   // render thunder
   albedo.a = entityId == ENTITY_LIGHTNING ? 0.15 : albedo.a;
   // render entity color changes (e.g taking damage)
   albedo.rgb = mix(albedo.rgb, entityColor.rgb, entityColor.a);

   float albedoLuma = luma(albedo.rgb);

   #ifdef HAS_SHADOWS
      float lightBrightness = max(0.0, LIGHT_BRIGHTNESS - 0.5*pow3(albedoLuma));
   #endif

   #ifdef ENABLE_SHADOWS
      // a colour, not a number: tinting and shadowing are the same operation
      vec3 lightStrength = getLightStrength(diffuse, lightUV.t, feetPos);

      lightStrength = max(lightStrength, SHADOW_AMBIENT_FLOOR*lightSourceLevel);

      // raise g/b for bluer shadows, 1.0 for none
      ambient.rgb *= mix(SHADOW_TINT, vec3(1.0), lightStrength);
      ambient.rgb *= SHADOW_AMBIENT_FLOOR + (lightBrightness * lightStrength) * lightColor;
   #endif

   #ifdef END_FLASH_SHADOWS
      // added, never multiplied: with no flash the term is exactly zero, so the
      // end keeps the brightness it has today and the flash is the only thing
      // that ever changes. the shadow lookup is the overworld one, so the light
      // disappears where the flash is blocked
      vec3 flashLight = getLightStrength(diffuse, lightUV.t, feetPos);

      ambient.rgb += flashLight * lightBrightness * END_FLASH_LIGHT_COLOR * END_FLASH_LIGHT_STRENGTH;
   #endif

   #ifdef THE_END
      // the end is the only dimension whose fill light carries a hue: endTint
      // leans violet and the lightmap turns violet as the flash charges. at the
      // normal exposure that is the end's ambience, but tweakeroo's gamma
      // override drives the brightness setting far past 1 (Iris forwards
      // options.gamma unclamped), which floods the lightmap and leaves that hue
      // as the only colour left in the frame. drop it to neutral once the
      // override is on, so the end matches the other two dimensions. the ramp
      // starts above 1.0, which the vanilla slider never reaches, so anyone
      // playing without the override keeps the tint exactly as it is
      float overBright = clamp(screenBrightness - 1.0, 0.0, 1.0);

      ambient.rgb = mix(ambient.rgb, vec3(luma(ambient.rgb)), overBright);
   #endif

   ambient.rgb += getTorchColor(lightUV.s, ambient.rgb, feetPos);

   albedo.rgb *= ambientOcclusion;

   albedo *= ambient;

   #if defined THE_NETHER && defined NETHER_COLOR_GRADING
      albedo.rgb = mix(
         vec3(luma(albedo.rgb)),
         albedo.rgb,
         max(rescale(luma(ambient.rgb), 0.2, 0.6), rescale(albedoLuma, 0.15, 0.4))
      );
   #endif

   // enchantment glint: Iris no longer draws the glint as a pass of its own, the
   // glint sampler rides along with the item/entity draw, so it has to be added
   // here or enchanted items and worn armor lose the effect entirely. vanilla
   // squares the modulated sample (its "Matches BlendFunction.GLINT" curve) and
   // applies it after the lightmap, before fog - same place as this
   #ifdef IRIS_INLINE_GLINT
      if (mc_hasGlint()) {
         vec3 glint = mc_sampleGlint();

         albedo.rgb += glint * glint;
      }
   #endif

   albedo.rgb = mix(albedo.rgb, gradientFogColor, fogMix);

   /* DRAWBUFFERS:067 */
   gl_FragData[0] = albedo;

   #if BLOCK_REFLECTIONS > 0
      float reflectivity = max(0.0, (albedoLuma - blockReflectivity.y) * blockReflectivity.x
                                    * BLOCK_REFLECTION_SCALE*BLOCK_REFLECTIONS);

      gl_FragData[1] = vec4(normal, 1.0);
      gl_FragData[2] = vec4(reflectivity, blockReflectivity.z, 0.5, 1.0);
   #else
      gl_FragData[1] = vec4(vec3(0.0), 1.0);
      gl_FragData[2] = vec4(vec3(0.0), 1.0);
   #endif
}
