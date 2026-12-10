#ifndef COMMON_MATH_GLSL
#define COMMON_MATH_GLSL

// stateless helpers. nothing here reads a uniform, so any file may include it

// white noise from a 2d input: same cell, same value, no texture lookup. callers
// floor the position first so neighbouring fragments agree
float hash2(vec2 v) {
   return fract(sin(dot(v, vec2(18.9898, 28.633))) * 4378.5453);
}

// signed noise in -0.5..0.5 from a position, used to break up reflection
// directions on a rough surface so it does not mirror like glass
vec3 hash3(vec3 v) {
   v = fract(v * vec3(0.3183099, 0.3678794, 0.7071068)); // 1/pi, 1/e, 1/sqrt(2)
   v += dot(v, v.yzx + 19.19);

   return fract(vec3(v.x * v.y * 95.4307,
                     v.y * v.z * 97.5901,
                     v.z * v.x * 93.8365)) - 0.5;
}

// perceived brightness, 0-1
float luma(vec3 color) {
   return dot(vec3(0.299, 0.587, 0.114), color);
}

// linear map of x from a..b onto 0..1, clamped at both ends
float rescale(float x, float a, float b) {
   return clamp((x - a) / (b - a), 0.0, 1.0);
}

vec3 rescale(vec3 x, vec3 a, vec3 b) {
   return clamp((x - a) / (b - a), vec3(0.0), vec3(1.0));
}

float roundHalf(float x) {
   return floor(x + 0.5);
}

vec3 roundHalf(vec3 x) {
   return floor(x + 0.5);
}

float squaredLength(vec3 v) {
   return dot(v, v);
}

// snap to a grid so every fragment inside one cell gets the same result: this is
// what keeps the reflection noise and the shadow bands still while moving
float stepify(float x, float stepSize) {
   return roundHalf(x / stepSize) * stepSize;
}

vec3 stepify(vec3 x, float stepSize) {
   return roundHalf(x / stepSize) * stepSize;
}

// snap a position to `bands` cells per block. SHADOW_PIXEL_BANDS uses it to trade
// shadow resolution for a deliberate blocky look
vec3 bandify(vec3 value, float bands) {
   return (floor(value*bands + 0.01) + 0.5) / bands;
}

// 1 at x = 0, falling off with the square of the distance; w sets the falloff
// length. fades a gradient into the fog colour without a hard edge
float fogify(float x, float w) {
   return w / (x * x + w);
}

// smoothstep for an input already known to be in 0..1
float smoothCurve(float x) {
   return x*x*(3.0 - 2.0*x);
}

float pow3(float x) {
   return x*x*x;
}

// 0 below 1/m, rising to 1 at x = 1: a one-sided ramp that leaves small values
// alone instead of cutting them off
float slopeTo1(float x, float m) {
   return max(0.0, x*m - (m - 1.0));
}

#endif
