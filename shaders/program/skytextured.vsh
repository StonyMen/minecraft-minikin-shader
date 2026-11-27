#define GBUFFERS_SKYTEXTURED

#include "/shader.h"

varying vec2 texUV;
varying float fogMix;
varying vec4 color;

#ifdef THE_END
   varying vec3 starPos;
#endif

#include "/common/math.glsl"
#include "/common/transformations.glsl"
#include "/common/getViewPosition.glsl"
#include "/common/getFogMix.glsl"

void main() {
   gl_Position = ftransform();

   color = gl_Color;
   texUV = (gl_TextureMatrix[0] * gl_MultiTexCoord0).st;

   vec3 feetPos = view2feet(getViewPosition());

   // the sky pass keeps the camera's rotation, so this is the direction the
   // vertex sits in at its fixed radius - which is what the fog needs
   fogMix = getFogMix(feetPos);

   #ifdef THE_END
      // the star field is sampled on a sphere below the real sky dome, so the
      // sample position is pushed down by END_STARS_FLOOR
      starPos = feetPos;
      starPos.y += END_STARS_FLOOR;
   #endif
}
