#define GBUFFERS_SKYBASIC

#include "/shader.h"

// the flat sky colour vanilla draws behind the world, plus the void. it has no
// geometry, so the horizontal haze has to be built from the view direction

varying float fogMix;
varying vec4 color;

#include "/common/math.glsl"
#include "/common/transformations.glsl"

void main() {
   // with the option off the pass still runs, so it has to drop its fragments
   // here instead; nothing is drawn and the clear colour shows through
   #ifndef ENABLE_SKY
      discard;
   #endif

   vec4 tint = color;

   vec2 uv = gl_FragCoord.xy / vec2(viewWidth, viewHeight);
   vec3 screenPos = normalize(screen2view(uv, 1.0));
   // 1 looking straight up, 0 at the horizon and below
   float upDot = dot(screenPos, gbufferModelView[1].xyz);

   // fogify turns "how far up" into "how much fog": full at the horizon where a
   // distance haze belongs, almost none at the zenith. it takes over from fogMix
   // rather than adding to it, because this quad is already at FAR_AWAY
   tint.rgb = mix(tint.rgb, fogColor, max(fogMix, fogify(max(upDot, 0.0), 0.05)));

   gl_FragData[0] = tint;
}
