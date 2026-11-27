#version 330 compatibility

#define THE_END

// the end casts real shadows now: iris aims this pass at the flash (see
// endFlashShadows in shaders.properties), so it uses the overworld's caster
// instead of the empty one the nether gets
#include "/program/shadow.vsh"
