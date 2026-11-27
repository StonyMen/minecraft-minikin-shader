#include "/shader.h"

// the shared gbuffer stage: terrain, entities, block entities and the hand all
// run this. everything that has to be recomputed per fragment is left to
// lit.fsh; the vertex stage only carries what is constant or cheap

attribute vec4 mc_Entity;

#ifdef IRIS_FEATURE_BLOCK_EMISSION_ATTRIBUTE
   attribute vec4 at_midBlock;
#endif

// 0-1, how much this surface is a light source itself: 1 for lava, fire and
// torches, or whatever light level iris reports for modded blocks
flat varying float lightSourceLevel;
varying float fogMix;
varying float sunHeight;
varying vec2 lightUV;
varying vec2 texUV;
// player feet, world oriented: y is height, and its length is the distance
// the fog and the shadow fade both measure
varying vec3 feetPos;
varying vec3 gradientFogColor;

// the terrain vertex colour carries per-vertex ambient occlusion in its alpha,
// which varies across a face, so it cannot be flat. every other gbuffer has one
// colour per draw and interpolating it would only cost precision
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

   #include "/common/blockReflectivity.glsl"
#endif

#ifdef GLOWING_ORES
   flat varying float isOre;
#endif

#include "/common/math.glsl"
#include "/common/transformations.glsl"
#include "/common/getFogMix.glsl"
#include "/common/getFogColor.glsl"
#include "/common/getViewPosition.glsl"

#ifdef HAS_SHADOWS
   varying vec3 lightColor;
   varying float diffuse;

   #include "/common/getDiffuse.glsl"
   #include "/common/getLightColor.glsl"
#endif

void main() {
   gl_Position = ftransform();

   sunHeight = view2feet(sunPosition).y;
   color     = gl_Color;
   texUV     = (gl_TextureMatrix[0] * gl_MultiTexCoord0).st;
   lightUV   = (gl_TextureMatrix[1] * gl_MultiTexCoord1).st;
   // the attribute already carries the block id from block.properties and the
   // light level from entity.properties, so one flat float separates "emits
   // light" from everything else. at_midBlock.w is iris' emission attribute and
   // is newer than the id list, hence the max()
   lightSourceLevel = float(mc_Entity.x == BLOCK_LAVA || mc_Entity.x == BLOCK_FIRE
                         || mc_Entity.x == BLOCK_SOUL_FIRE || mc_Entity.x == BLOCK_TORCH
                         || mc_Entity.x == BLOCK_SOUL_TORCH || mc_Entity.x == BLOCK_REDSTONE_TORCH
                         || mc_Entity.x == BLOCK_CAMPFIRE || mc_Entity.x == BLOCK_SOUL_CAMPFIRE
                         || mc_Entity.x == BLOCK_COPPER_TORCH);

   #ifdef IRIS_FEATURE_BLOCK_EMISSION_ATTRIBUTE
      lightSourceLevel = max(lightSourceLevel, at_midBlock.w < 16.0 ? at_midBlock.w / 15.0 : 0.0);
   #endif

   #ifdef THE_END
      // the End's pale violet fill light, plus a small tilt so differently
      // facing blocks are not perfectly flat
      endTint = END_AMBIENT_TINT + END_AMBIENT_TILT*(gl_NormalMatrix * gl_Normal).xyz;
   #endif

   #if BLOCK_REFLECTIONS > 0
      normal = encodeNormal(gl_Normal);

      // block.<20000 + n> is table entry n. anything without an entry has an id
      // below the base and clamps to index 0, which is the "no reflection"
      // default, so the lookup never needs its own bounds check here
      int reflectivityIndex = int(clamp(mc_Entity.x - REFLECTIVITY_INDEX_BASE,
                                        0.0, float(REFLECTIVITY_COUNT - 1)));

      blockReflectivity = BLOCK_REFLECTIVITY[reflectivityIndex];
   #endif

   // vanilla shades lava by its own falloff; this only pulls the near-black
   // parts of the texture up towards the lava colour so it does not read as
   // burnt rock against a bright background
   if (mc_Entity.x == BLOCK_LAVA) {
      color.rgb = mix(vec3(0.8, 0.5, 0.3), vec3(1.0), rescale(color.rgb, vec3(0.54), vec3(0.9)));
   }

   #ifdef GLOWING_ORES
      isOre = float(mc_Entity.x == BLOCK_GLOWING);
   #endif

   // crops and plants are drawn as crossed quads with a side-facing normal, so
   // the sun would light them from the side instead of from above
   bool isThin = mc_Entity.x == BLOCK_THIN_CROP || mc_Entity.x == BLOCK_THIN;

   #ifdef HAS_SHADOWS
      // vanilla's per-face shading, applied before the lightmap: east/west 0.6,
      // north/south 0.8, up 1.0 and down 0.5. only done where a shadow pass can
      // justify the faceting; flat everywhere else. the step() below is the
      // floor of that clamp, so a light source stays at full brightness
      // whichever way it faces
      vec3 lightNormal = gl_NormalMatrix * gl_Normal;

      lightNormal = isThin ? vec3(0.0, 1.0, 0.0) : view2eye(lightNormal);

      color.rgb *= clamp(lightNormal.x * lightNormal.x * 0.6
                       + lightNormal.y * lightNormal.y * 0.25 * (3.0 + lightNormal.y)
                       + lightNormal.z * lightNormal.z * 0.8,
                       step(EMISSIVE_LIGHT_THRESHOLD, lightSourceLevel), 1.0);
   #endif

   feetPos = view2feet(getViewPosition());
   fogMix = getFogMix(feetPos);
   // a light source stays legible through fog, so its own fog is pulled back
   fogMix = mix(fogMix, fogMix*fogMix, lightSourceLevel);
   gradientFogColor = getFogColor(fogMix, feetPos);

   #ifdef HAS_SHADOWS
      #ifdef END_FLASH_SHADOWS
         // there is no sun or moon here, so the flash is the only directional
         // light. its intensity is the engine's, already faded in and out across
         // the tick, and the direction is the same one iris rotated the shadow
         // pass to, so the two cannot drift apart
         float facing = clamp(2.5*dot(normalize(gl_NormalMatrix * gl_Normal),
                                      normalize(shadowLightPosition)),
                              -0.3333, 1.0);

         diffuse = (isThin ? DIFFUSE_THIN : facing)
                 * (1.0 - fogMix)
                 * endFlashIntensity;

         lightColor = END_FLASH_LIGHT_COLOR;
      #else
         // sun or moon: two colours and one 0-1 amount, both computed here
         // because they are constant across the face
         float skyLight = clamp(lightUV.t, 0.0, 1.0);

         diffuse = getDiffuse(sunHeight, skyLight, isThin, fogMix);
         lightColor = getLightColor(sunHeight, skyLight);
      #endif
   #endif
}
