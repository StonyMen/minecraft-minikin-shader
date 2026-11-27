#include "/shader.h"

// the last pass before the screen. reflections are resolved here and not in the
// gbuffer because the trace samples colortex0, the finished frame, and a gbuffer
// program cannot read the buffer it is drawing into

#include "/common/math.glsl"
#include "/common/transformations.glsl"
#include "/common/ssr.glsl"

varying vec2 texUV;

void main() {
   vec4 color = texture2D(colortex0, texUV);

   gl_FragData[0] = vec4(applyReflections(color.rgb, texUV), color.a);
}
