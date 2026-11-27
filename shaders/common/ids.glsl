#ifndef COMMON_IDS_GLSL
#define COMMON_IDS_GLSL

// numeric ids written by block.properties and entity.properties. both files are
// plain text and cannot include this one, so the values are mirrored here and
// tools/check.py verifies that the two sides agree in both directions.

// block.properties: block.<id>
#define BLOCK_WATER 10008.0
#define BLOCK_GLOWING 10014.0
#define BLOCK_THIN_CROP 10031.0
#define BLOCK_THIN 10059.0
#define BLOCK_LAVA 10068.0
#define BLOCK_FIRE 10072.0
#define BLOCK_SOUL_FIRE 10076.0
#define BLOCK_TORCH 10496.0
#define BLOCK_SOUL_TORCH 10528.0
#define BLOCK_REDSTONE_TORCH 10604.0
#define BLOCK_CAMPFIRE 10652.0
#define BLOCK_SOUL_CAMPFIRE 10656.0
#define BLOCK_COPPER_TORCH 10984.0

// entity.properties: entity.<id>
#define ENTITY_LIGHTNING 11000.0

// common/blockReflectivity.glsl: block.<20000 + index>
#define REFLECTIVITY_INDEX_BASE 20000.0
#define REFLECTIVITY_COUNT 18

#endif
