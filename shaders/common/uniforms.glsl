#ifndef COMMON_UNIFORMS_GLSL
#define COMMON_UNIFORMS_GLSL

// every built-in this pack reads, declared once. keep this the only place that
// declares a uniform: duplicate declarations spread over includes work until
// someone reorders an include, then fail with an error that points at the
// wrong file.

// transforms
uniform mat4 gbufferModelView;
uniform mat4 gbufferModelViewInverse;
uniform mat4 gbufferProjection;
uniform mat4 gbufferProjectionInverse;
uniform mat4 shadowModelView;
uniform mat4 shadowProjection;

// camera, sky and light
uniform vec3 cameraPosition;
uniform vec3 sunPosition;
uniform vec3 moonPosition;
uniform vec3 shadowLightPosition;
uniform vec3 fogColor;
uniform vec3 skyColor;

// distances, time and weather
uniform float near;
uniform float far;
uniform float fogStart;
uniform float fogEnd;
uniform float frameTimeCounter;
uniform float rainStrength;
uniform float screenBrightness;
// 0-1 strength of the end flash vanilla added in 1.21.9, interpolated by iris
// across the tick. zero in every other dimension
uniform float endFlashIntensity;
uniform float viewWidth;
uniform float viewHeight;
uniform int   worldTime;
uniform int   isEyeInWater;

// entity data
uniform int   entityId;
uniform vec4  entityColor;
uniform ivec2 eyeBrightnessSmooth;

// held light: a constant when HAND_DYNAMIC_LIGHTING forces it on
#if HAND_DYNAMIC_LIGHTING == 1
   const int heldBlockLightValue = 14;
#else
   uniform int heldBlockLightValue;
#endif

// samplers that every stage can safely see. the render targets and the shadow
// layers are declared next to the code that reads them, so a gbuffer program
// never holds a live sampler for the buffer it is drawing into
uniform sampler2D gtexture;
uniform sampler2D lightmap;

#endif
