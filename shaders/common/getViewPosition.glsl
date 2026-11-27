#ifndef COMMON_GET_VIEW_POSITION_GLSL
#define COMMON_GET_VIEW_POSITION_GLSL

// the vertex position in view space, with the chunk offset already applied by
// the model-view matrix
vec3 getViewPosition() {
   return (gl_ModelViewMatrix * gl_Vertex).xyz;
}

#endif
