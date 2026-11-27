#ifndef COMMON_TRANSFORMATIONS_GLSL
#define COMMON_TRANSFORMATIONS_GLSL

// the matrices and cameraPosition this file needs come from common/uniforms.glsl

vec3 nvec3(vec4 pos) {
   return pos.xyz / pos.w;
}

vec3 screen2ndc(vec3 screen) {
   return 2.0*screen - 1.0;
}

vec3 ndc2screen(vec3 ndc) {
   return 0.5*ndc + 0.5;
}

vec3 ndc2view(vec3 ndc) {
   return nvec3(gbufferProjectionInverse * vec4(ndc, 1.0));
}

vec3 clip2screen(vec4 clip) {
   return 0.5*nvec3(clip) + 0.5;
}

vec3 clip2ndc(vec4 clip) {
   return nvec3(clip);
}

vec4 view2clip(vec3 view) {
   return gbufferProjection * vec4(view, 1.0);
}

// eye and feet refer to player eye and player feet
vec3 view2eye(vec3 view) {
   return mat3(gbufferModelViewInverse) * view;
}

vec3 view2feet(vec3 view) {
   return (gbufferModelViewInverse * vec4(view, 1.0)).xyz;
}

vec3 eye2view(vec3 eye) {
   return mat3(gbufferModelView) * eye;
}

vec3 feet2view(vec3 feet) {
   return (gbufferModelView * vec4(feet, 1.0)).xyz;
}

vec3 feet2world(vec3 feet) {
   return feet + cameraPosition;
}

vec3 world2feet(vec3 world) {
   return world - cameraPosition;
}

// combined functions

vec3 screen2view(vec2 uv, float depth) {
   return ndc2view(screen2ndc(vec3(uv, depth)));
}

vec3 view2ndc(vec3 view) {
   return nvec3(view2clip(view));
}

vec3 view2screen(vec3 view) {
   return ndc2screen(view2ndc(view));
}

// normals travel through colortex6, which is a 0-1 buffer. packing and unpacking
// have their own names so nobody has to read "ndc2screen(normal)" and wonder
// which space the normal is in
vec3 encodeNormal(vec3 normal) {
   return 0.5*normal + 0.5;
}

vec3 decodeNormal(vec3 encoded) {
   return 2.0*encoded - 1.0;
}

#endif
