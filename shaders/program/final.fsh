#include "/shader.h"

// the last pass before the screen. reflections are resolved here and not in the
// gbuffer because the trace samples colortex0, the finished frame, and a gbuffer
// program cannot read the buffer it is drawing into

#ifdef REFLECTIONS_ON
   #include "/common/math.glsl"
   #include "/common/transformations.glsl"
   #include "/common/ssr.glsl"
#else
   // both reflection sliders are 0, so no surface can reflect: the frame only
   // has to be copied through, and the trace and its two samplers are dropped
   uniform sampler2D colortex0;
#endif

varying vec2 texUV;

void main() {
   vec4 color = texture2D(colortex0, texUV);

   #ifdef REFLECTIONS_ON
      gl_FragData[0] = vec4(applyReflections(color.rgb, texUV), color.a);
   #else
      gl_FragData[0] = color;
   #endif
}
