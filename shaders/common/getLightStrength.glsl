#ifndef COMMON_GET_LIGHT_STRENGTH_GLSL
#define COMMON_GET_LIGHT_STRENGTH_GLSL

#include "/shader.h"
#include "/common/math.glsl"
#include "/common/transformations.glsl"
#include "/common/getShadowDistortion.glsl"

uniform sampler2D shadowtex0;
uniform sampler2D shadowtex1;
uniform sampler2D shadowcolor0;

// the light that reaches a surface, as a colour: shadowtex1 holds the opaque
// geometry, shadowtex0 all of it, shadowcolor0 the tint of a translucent caster
vec3 getLightStrength(float diffuse, float skyLight, vec3 feetPos) {
   // reduce diffuse with sky light: full shadow below the first threshold, none
   // above the second, linear in between
   diffuse *= rescale(skyLight, 0.3137, 0.6235);

   #ifdef GBUFFERS_HAND
      // the hand is not in the shadow map, and testing it against the map would
      // shadow it with whatever block the player is standing behind
      return vec3(0.5*diffuse);
   #endif

   // SHADOW_PIXEL_BANDS snaps the lookup position to a grid, which trades resolution
   // for a deliberate blocky shadow; 0 keeps the lookup smooth
   #if SHADOW_PIXEL_BANDS > 0
      vec3 pos = world2feet(bandify(feet2world(feetPos), SHADOW_PIXEL_BANDS));
   #else
      vec3 pos = feetPos;
   #endif

   float posDistance = squaredLength(pos);
   vec4 shadowView   = shadowModelView * vec4(pos, 1.0);
   vec4 shadowClip   = shadowProjection * shadowView;

   shadowClip.xyz = getShadowDistortion(shadowClip.xyz);

   vec3 shadowUV = clip2screen(shadowClip);

   if (posDistance < SHADOW_MAX_DIST_SQUARED &&
      diffuse    > 0.0 && shadowUV.z < 1.0 &&
      shadowUV.s > 0.0 && shadowUV.s < 1.0 &&
      shadowUV.t > 0.0 && shadowUV.t < 1.0)
   {
      float shadowFade  = 1.0 - posDistance * INV_SHADOW_MAX_DIST_SQUARED;
      float depthScale  = 3.0 / shadowProjection[2].z;

      // mode 0 ignores translucent casters, so only the opaque layer counts
      #if TRANSLUCENT_SHADOW_MODE > 0
         float casterDepth = texture2D(shadowtex0, shadowUV.st).x;
      #else
         float casterDepth = texture2D(shadowtex1, shadowUV.st).x;
      #endif

      float occlusion = clamp((casterDepth - shadowUV.z) * depthScale, 0.0, 1.0);

      // an opaque caster stops the light completely; shadowcolor0 is only trusted
      // when nothing opaque is there
      vec3 blocker = vec3(0.0);

      #if TRANSLUCENT_SHADOW_MODE > 0
         float opaqueDepth = texture2D(shadowtex1, shadowUV.st).x;
         float opaque = clamp((opaqueDepth - shadowUV.z) * depthScale, 0.0, 1.0);

         if (opaque <= 0.0) {
            // the caster's alpha is how much material is there (about 0.7 for
            // water, 0 for the empty middle of glass), so a transparent pixel
            // fades the shadow out instead of only tinting it
            vec4 caster = texture2D(shadowcolor0, shadowUV.st);

            // a fully opaque caster passes TRANSLUCENT_SHADOW_TRANSMIT of the
            // light; mode 2 keeps its tint, mode 1 its luminance
            #if TRANSLUCENT_SHADOW_MODE == 2
               vec3 tint = caster.rgb * TRANSLUCENT_SHADOW_TRANSMIT;
            #else
               vec3 tint = vec3(luma(caster.rgb) * TRANSLUCENT_SHADOW_TRANSMIT);
            #endif

            blocker = mix(vec3(1.0), tint, caster.a);
         }
      #endif

      return diffuse * mix(vec3(1.0), blocker, occlusion * shadowFade);
   }

   return vec3(diffuse);
}

#endif
