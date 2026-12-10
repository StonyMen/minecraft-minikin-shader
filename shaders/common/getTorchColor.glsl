#ifndef COMMON_GET_TORCH_COLOR_GLSL
#define COMMON_GET_TORCH_COLOR_GLSL

#include "/shader.h"
#include "/common/math.glsl"

// the warm light a block light adds on top of the ambient, as a colour. the
// result is added, not mixed, so a dark surface keeps its own shade
vec3 getTorchColor(float torchLight, vec3 ambient, vec3 feetPos) {
   // clamp: tweakeroo's gamma override can push screenBrightness past 1, which
   // would overdrive the two mixes below
   float brightness = clamp(screenBrightness, 0.0, 1.0);

   float strength = rescale(torchLight, TORCH_UV_RANGE.x, TORCH_UV_RANGE.y);

   #if HAND_LIGHT_MODE >= 0

      // the held light has to look like a placed light of the same level, so it
      // uses vanilla's falloff constant rather than a radius in blocks
      strength = max(strength, rescale(float(heldBlockLightValue) - SQRT_2 * length(feetPos), 0.0, 15.0));

   #endif

   // no block light and no held light: the whole falloff chain below would
   // only be multiplied by zero
   if (strength <= 0.0) {
      return vec3(0.0);
   }

   // the falloff curve follows the brightness setting and the light at the eye:
   // a dark cave gets a hard edge so the torch stays a torch, a lit surface gets
   // a smooth ramp so it does not band
   strength = mix(strength*strength, smoothCurve(strength), brightness);
   strength = mix(strength*strength, strength, max(1.0 - brightness, eyeBrightnessSmooth.y/240.0));

   // torch falloff: outer ring, middle ring (linear mix by strength) and a warm
   // core that only shows up close, faded in by slopeTo1
   return max(0.0, 1.0 - luma(ambient)) * strength * mix(
      mix(TORCH_OUTER_COLOR, TORCH_MID_COLOR, strength),
      TORCH_CORE_COLOR,
      slopeTo1(strength, TORCH_CORE_SHARPNESS)
   );
}

#endif
