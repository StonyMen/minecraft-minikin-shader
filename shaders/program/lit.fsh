#include "/shader.h"

// final shading for every lit surface. the light is assembled first - lightmap,
// then the directional light and its shadow, then the torch - and only then
// multiplies the texture, fog last, which is the order vanilla shades in. the
// reflection data is written to colortex6/7 on the way out instead of applied
// here, because the trace needs the finished frame to sample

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

   // nothing of a fully fogged surface would survive, so skip the work and keep
   // it out of the reflection buffers at the same time
   if (fogMix > 0.999) {
      discard;
   }

   vec4 albedo = texture2D(gtexture, texUV);
   vec4 tint   = color;

   // the terrain passes ambient occlusion in the vertex colour's alpha, so the
   // alpha is not a transparency here and has to be taken out before tinting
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

   // a glowing ore gets a warm fill light of its own, scaled by how bright its
   // texture is, so it reads as emitting rather than as painted bright
   #ifdef GLOWING_ORES
      ambient.rgb = mix(
         ambient.rgb,
         vec3(1.0, 0.9, 0.9),
         isOre * 0.3333*squaredLength(rescale(albedo.rgb, vec3(0.59), vec3(1.0)))
      );
   #endif

   albedo *= tint;

   // the lightning bolt is drawn as a solid quad, so a low alpha is what turns
   // it into a flash of light rather than a shape hanging in the sky
   albedo.a = entityId == ENTITY_LIGHTNING ? 0.15 : albedo.a;
   // damage tint and the like: a flat colour mixed over the texture
   albedo.rgb = mix(albedo.rgb, entityColor.rgb, entityColor.a);

   float albedoLuma = luma(albedo.rgb);

   #ifdef HAS_SHADOWS
      // bright surfaces glare in direct light, so the gain drops as the texture
      // approaches white. the end has neither sun nor moon to tell apart, so its
      // flash always takes the sun slider
      #ifdef END_FLASH_SHADOWS
         float directStrength = LIGHT_BRIGHTNESS;
      #else
         float directStrength = sunHeight > 0.01 ? LIGHT_BRIGHTNESS : MOON_LIGHT_BRIGHTNESS;
      #endif

      float lightBrightness = max(0.0, directStrength - 0.5*pow3(albedoLuma));
   #endif

   #ifdef ENABLE_SHADOWS
      // a colour, not a number: tinting and shadowing are the same operation
      vec3 lightStrength = getLightStrength(diffuse, lightUV.t, feetPos);

      // a block that emits light is never fully in shadow
      lightStrength = max(lightStrength, SHADOW_AMBIENT_FLOOR*lightSourceLevel);

      // fade the tint out as light arrives: 1.0 is untinted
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
      // tweakeroo's gamma override pushes screenBrightness far past 1 (iris
      // forwards options.gamma unclamped), which floods the lightmap and leaves
      // the end's violet tint as the only colour in the frame. desaturate once
      // the override is on. the ramp starts above 1.0, which the vanilla slider
      // cannot reach, so a normal session keeps the tint exactly as it is
      float overBright = clamp(screenBrightness - 1.0, 0.0, 1.0);

      ambient.rgb = mix(ambient.rgb, vec3(luma(ambient.rgb)), overBright);
   #endif

   ambient.rgb += getTorchColor(lightUV.s, ambient.rgb, feetPos);

   albedo.rgb *= ambientOcclusion;

   albedo *= ambient;

   // the nether's light is one flat red, so the surfaces that are dark or dull
   // lose saturation: 0 keeps the colour, 1 is fully grey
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

   // the digits are colortex indices: 0 is what the screen ends up showing, 6
   // the encoded normal, 7 the reflection data. gl_FragData[i] fills them in
   // that order
   /* DRAWBUFFERS:067 */
   gl_FragData[0] = albedo;

   #if BLOCK_REFLECTIONS > 0
      // the normal is packed into 0-1 because color buffers cannot hold
      // negatives. the flag in z lets common/ssr.glsl tell a surface this pass
      // shaded from a texel nothing ever drew to
      float reflectivity = max(0.0, (albedoLuma - blockReflectivity.y) * blockReflectivity.x
                                    * BLOCK_REFLECTION_SCALE*BLOCK_REFLECTIONS);

      gl_FragData[1] = vec4(normal, 1.0);
      gl_FragData[2] = vec4(reflectivity, blockReflectivity.z, 0.5, 1.0);
   #else
      // reflections off: the two buffers still have to exist for other passes
      gl_FragData[1] = vec4(vec3(0.0), 1.0);
      gl_FragData[2] = vec4(vec3(0.0), 1.0);
   #endif
}
