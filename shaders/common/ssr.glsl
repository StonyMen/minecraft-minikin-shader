#ifndef COMMON_SSR_GLSL
#define COMMON_SSR_GLSL

// screen space reflections, resolved in final.fsh: march the reflected ray in
// view space, project each step to the screen, and stop at the first step that
// lands behind the depth already in the buffer. everything it needs is a depth
// and a colour, so it never has to know which pass produced them

#include "/shader.h"
#include "/common/math.glsl"
#include "/common/transformations.glsl"

// the buffers this file reads back
uniform sampler2D colortex0;
uniform sampler2D colortex6;
uniform sampler2D colortex7;
uniform sampler2D depthtex0;

// past this depth difference the first hit is trusted as-is instead of being
// bisected: the step was too coarse for a refinement to say anything useful
#define SSR_BINARY_Z_CUTOFF 16.0

// lit.fsh and translucent.fsh write this into colortex7.z for every fragment
// they shade, and nothing else writes that buffer, so it tells a shaded surface
// apart from a texel that was never drawn to
#define SSR_SURFACE_FLAG 0.5

// darkens a reflection towards the screen edge, where the trace has less
// information to work with
float getReflectionVignette(vec2 uv) {
   uv.y = min(uv.y, 1.0 - uv.y);
   uv.x *= 1.0 - uv.x;
   uv.y *= uv.y;

   return 1.0 - pow(1.0 - uv.x, 50.0*uv.y);
}

vec4 getReflectionColor(float depth, vec3 normal, vec3 viewPos) {
   vec3 V = normalize(viewPos);
   vec3 R = normalize(reflect(V, normal));

   // a ray pointing back at the camera leaves the screen immediately, so there
   // is nothing to march through
   if (R.z >= -0.05) return vec4(0.0);

   // fresnel: more reflection at grazing angles. under water the normal faces
   // away from the viewer and this term runs past 1, which the mix() below then
   // clamps - that is what makes an underwater surface read as a mirror
   float fresnel = 1.0 - dot(normal, -V);
   // at a grazing angle the ray runs almost parallel to the surface, so the
   // depth test needs a wider tolerance or it reports false hits
   float grazingEpsilon = rescale(1.0 - abs(dot(R, normal)), 0.95, 1.0);
   float invR = 1.0 / abs(R.z);
   float invFar = 1.0 / (2.0*far);
   float lengthR = 1.0;
   vec3 oldPos = viewPos;

   for (int i = 0; i < SSR_MAX_STEPS; i++) {
      vec3 curPos = viewPos + R * lengthR;
      vec2 curUV  = view2screen(curPos).st;

      if (curUV.s < 0.0 || curUV.s > 1.0 || curUV.t < 0.0 || curUV.t > 1.0)
         break;

      float sceneDepth = texture2D(depthtex0, curUV).x;
      float sceneZ = screen2view(curUV, sceneDepth).z;
      float distanceEpsilon = clamp(abs(sceneZ) * invFar, 0.0, 1.0);
      float epsilon = 1.0 + 0.1*max(distanceEpsilon, grazingEpsilon);
      float diffZ = curPos.z - sceneZ * epsilon;

      if (diffZ < 0.0) {
         vec3 a = oldPos;
         vec3 b = curPos;

         if (diffZ > -SSR_BINARY_Z_CUTOFF) {
            for (int j = 0; j < SSR_BINARY_STEPS; j++) {
               curPos = (a + b) * 0.5;
               curUV = view2screen(curPos).st;
               sceneDepth = texture2D(depthtex0, curUV).x;
               sceneZ = screen2view(curUV, sceneDepth).z;

               if (-curPos.z < -sceneZ) { a = curPos; }
               else                     { b = curPos; }
            }
         }

         return sceneDepth + 0.0001 <= depth
               ? vec4(0.0)
               : vec4(texture2D(colortex0, curUV).rgb,
                      getReflectionVignette(curUV) * fresnel);
      }

      oldPos = curPos;
      lengthR += max(SSR_STEP_SIZE * abs(diffZ) * invR, 1.0);
   }

   return vec4(0.0);
}

// screen space reflection resolve for one fragment: returns the colour to show,
// or the input colour unchanged when the surface is not reflective or nothing
// was hit
vec3 applyReflections(vec3 color, vec2 uv) {
   vec4 reflectivityAndRoughness = texture2D(colortex7, uv);
   float reflectivity = reflectivityAndRoughness.x;
   float roughness = reflectivityAndRoughness.y;

   if (reflectivity <= MIN_REFLECTIVITY ||
       abs(reflectivityAndRoughness.z - SSR_SURFACE_FLAG) > 0.01) {
      return color;
   }

   // the normal is stored unpremultiplied: premultiplying it makes view
   // bobbing show up as heavy artifacts when moving
   vec3 prenormal = decodeNormal(texture2D(colortex6, uv).xyz);

   #if WATER_WAVE_SIZE > 0

      if ((abs(prenormal.x) > 0.0 || abs(prenormal.z) > 0.0) && abs(prenormal.y) > 0.3333) {
         prenormal.xyz *= 1.0 / prenormal.y;
         prenormal.xz *= WATER_NORMAL_WAVE_SCALE * WATER_WAVE_SIZE;
      }

   #endif

   float depth  = texture2D(depthtex0, uv).x;
   vec3 normal  = eye2view(prenormal);
   vec3 viewPos = screen2view(uv, depth);

   // water carries no roughness, so the whole position chain behind the jitter
   // is skipped for it; the normal still has to be normalised either way
   if (roughness > 0.0) {
      vec3 feetPos = view2feet(viewPos);
      vec3 worldPos = feet2world(feetPos);
      float pixelDistance = min(1.0, length(feetPos)/16.0);
      float stepSize = stepify(mix(1.0/512.0, 1.0/64.0, pixelDistance), 1.0/512.0);

      normal += roughness * hash3(stepify(worldPos, stepSize));
   }

   normal = normalize(normal);

   // per surface: the blocks bake BLOCK_REFLECTION_STRENGTH into their reflectivity,
   // the water is scaled here
   float reflectionStrength = reflectivity;

   if (reflectivity > WATER_REFLECTIVITY - 0.01) {
      reflectionStrength *= WATER_REFLECTION_SCALE*WATER_REFLECTION_STRENGTH;
   }

   // the trace runs under water too, only weaker: from below the ray spends its
   // whole length inside the water volume, so the hit it finds is another part of
   // the same murk rather than a clean surface, and at full strength that reads as
   // a mirror pasted over the scene
   if (isEyeInWater > 0) {
      reflectionStrength *= UNDERWATER_REFLECTION_MULT;
   }

   if (reflectionStrength > MIN_REFLECTIVITY) {
      vec4 reflectionColor = getReflectionColor(depth, normal, viewPos);

      return mix(color, reflectionColor.rgb,
                 min(reflectionColor.a * reflectionStrength, 1.0));
   }

   return color;
}

#endif
