#ifndef COMMON_GET_TORCH_COLOR_GLSL
#define COMMON_GET_TORCH_COLOR_GLSL

#include "/shader.h"
#include "/common/math.glsl"

vec3 getTorchColor(float torchLight, vec3 ambient, vec3 feetPos) {
   // clamp: Tweakeroo gamma can push screenBrightness > 1, which would overdrive the mixes below
   float brightness = clamp(screenBrightness, 0.0, 1.0);

   float strength = rescale(torchLight, TORCH_UV_SCALE.x, TORCH_UV_SCALE.y);

   #if HAND_DYNAMIC_LIGHTING >= 0

      strength = max(strength, rescale(float(heldBlockLightValue) - SQRT_2 * length(feetPos), 0.0, 15.0));

   #endif

   strength = mix(strength*strength, smoothe(strength), brightness);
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
