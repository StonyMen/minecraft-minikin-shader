#ifndef COMMON_SHADOW_DISTORTION_GLSL
#define COMMON_SHADOW_DISTORTION_GLSL

// keeps the shadow map's texel density even in screen space, so a low
// resolution map loses detail uniformly instead of only at the edges
vec3 getShadowDistortion(vec3 shadowClipPos) {
   shadowClipPos.xy /= 0.8*abs(shadowClipPos.xy) + 0.2;

   return shadowClipPos;
}

#endif
