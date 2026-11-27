#define GBUFFERS_SKYBASIC

#include "/shader.h"

varying float fogMix;
varying vec4 color;

#include "/common/math.glsl"
#include "/common/getFogMix.glsl"

void main() {
   gl_Position = ftransform();

   // the sky plane sits at infinity as far as the fog is concerned
   fogMix = getFogMix(vec3(FAR_AWAY));
   color = gl_Color;
}
