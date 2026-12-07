#ifndef COMMON_BLOCK_REFLECTIVITY_GLSL
#define COMMON_BLOCK_REFLECTIVITY_GLSL

#include "/common/ids.glsl"

// index n belongs to block.<20000+n> in block.properties
// x = strength, y = min luma, z = roughness (all 0-1):
//   x scales the reflection, y is the texture luma below which the block stops
//   reflecting at all, z jitters the normal so the result is not a mirror
// the gate is not tuned per material. a texture only has two kinds of dark area:
// the seams of a solid surface, which the strength already keeps faint, and the
// wide mid-dark frames, cracks and stains of a bright or translucent surface,
// which have to be skipped wholesale. hence two gates, 0.10 and 0.60, not one
// per row. the table must hold exactly REFLECTIVITY_COUNT entries;
// tools/check.py fails if the two sides disagree
const vec3 BLOCK_REFLECTIVITY[REFLECTIVITY_COUNT] = vec3[REFLECTIVITY_COUNT](
   vec3(0.0),              // default, no row
   vec3(0.70, 0.10, 0.05), // iron
   vec3(0.70, 0.10, 0.05), // copper, unoxidised
   vec3(0.50, 0.10, 0.08), // copper, exposed
   vec3(0.30, 0.10, 0.11), // copper, weathered
   vec3(0.10, 0.10, 0.14), // copper, oxidised
   vec3(0.70, 0.10, 0.05), // gold
   vec3(0.50, 0.10, 0.08), // netherite
   vec3(0.10, 0.10, 0.14), // rock
   vec3(0.50, 0.60, 0.08), // quartz
   vec3(0.50, 0.10, 0.08), // gems
   vec3(0.20, 0.60, 0.02), // glass
   vec3(0.50, 0.60, 0.05), // ice
   vec3(0.50, 0.60, 0.05)  // slime and honey
);

// amethyst is the one surface that has to glow and reflect at the same time, and
// an id can only be one of the two, so it reaches this stage through its own
// behaviour id instead of a table row. the numbers mean the same as in the table:
// the crystal faces are cut flat, so the highlight stays sharp, and the gate sits
// low enough that the dark facet edges still reflect
const vec3 AMETHYST_REFLECTIVITY = vec3(0.60, 0.10, 0.05);

#endif
