#define GBUFFERS_SKYBASIC

#include "/shader.h"

varying float fogMix;
varying vec4 color;

#include "/common/math.glsl"
#include "/common/transformations.glsl"

void main() {
   vec4 tint = color;

   vec2 uv = gl_FragCoord.xy / vec2(viewWidth, viewHeight);
   vec3 screenPos = normalize(screen2view(uv, 1.0));
   float upDot = dot(screenPos, gbufferModelView[1].xyz);

   tint.rgb = mix(tint.rgb, fogColor, max(fogMix, fogify(max(upDot, 0.0), 0.05)));

   gl_FragData[0] = tint;
}
