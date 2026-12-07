#ifndef COMMON_IDS_GLSL
#define COMMON_IDS_GLSL

// numeric ids written by block.properties and entity.properties. both files are
// plain text and cannot include this one, so the values are mirrored here and
// tools/check.py verifies that the two sides agree in both directions.

// block.properties: block.<id>
#define BLOCK_WATER 10001.0
#define BLOCK_GLOWING 10002.0
// the one block that both glows and reflects: one id can only mean one thing, so
// this behaviour id stands for "glowing, with the reflectivity below"
#define BLOCK_AMETHYST 10003.0
#define BLOCK_THIN 10004.0
#define BLOCK_LAVA 10005.0
#define BLOCK_FIRE 10006.0
#define BLOCK_TORCH 10007.0
#define BLOCK_CAMPFIRE 10008.0

// entity.properties: entity.<id>
#define ENTITY_LIGHTNING 11000.0

// common/blockReflectivity.glsl: block.<20000 + index>
#define REFLECTIVITY_INDEX_BASE 20000.0
#define REFLECTIVITY_COUNT 13

#endif
