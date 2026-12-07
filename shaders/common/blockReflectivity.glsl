#ifndef COMMON_BLOCK_REFLECTIVITY_GLSL
#define COMMON_BLOCK_REFLECTIVITY_GLSL

#include "/common/ids.glsl"

// index n belongs to block.<20000+n> in block.properties
// x = strength, y = min luma, z = roughness (all 0-1):
//   x scales the reflection, y is the texture luma below which the block stops
//   reflecting at all, z jitters the normal so the result is not a mirror
// the table must hold exactly REFLECTIVITY_COUNT entries; tools/check.py fails
// if the two sides disagree
const vec3 BLOCK_REFLECTIVITY[REFLECTIVITY_COUNT] = vec3[REFLECTIVITY_COUNT](
   vec3(0.0),              // default, no row
   vec3(0.70, 0.08, 0.06), // iron
   vec3(0.70, 0.10, 0.05), // copper, unoxidised
   vec3(0.62, 0.12, 0.07), // copper, exposed
   vec3(0.54, 0.14, 0.10), // copper, weathered
   vec3(0.46, 0.16, 0.13), // copper, oxidised
   vec3(0.80, 0.05, 0.04), // gold
   vec3(0.55, 0.04, 0.06), // netherite
   vec3(0.55, 0.10, 0.12), // rock
   vec3(0.55, 0.10, 0.06), // resin
   vec3(0.10, 0.00, 0.05), // quartz
   vec3(0.30, 0.05, 0.03), // gems
   vec3(0.18, 0.30, 0.02), // glass
   vec3(0.70, 0.45, 0.06), // ice
   vec3(0.35, 0.20, 0.02)  // slime and honey
);

// amethyst is the one surface that has to glow and reflect at the same time, and
// an id can only be one of the two, so it reaches this stage through its own
// behaviour id instead of a table row. the numbers mean the same as in the table:
// the crystal faces are cut flat, so the highlight stays sharp, and the gate sits
// low enough that the dark facet edges still reflect
const vec3 AMETHYST_REFLECTIVITY = vec3(0.60, 0.10, 0.05);

#endif
