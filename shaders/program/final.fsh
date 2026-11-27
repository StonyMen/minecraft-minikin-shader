#include "/shader.h"

#include "/common/math.glsl"
#include "/common/transformations.glsl"
#include "/common/ssr.glsl"

varying vec2 texUV;

void main() {
   vec4 color = texture2D(colortex0, texUV);

   gl_FragData[0] = vec4(applyReflections(color.rgb, texUV), color.a);
}
