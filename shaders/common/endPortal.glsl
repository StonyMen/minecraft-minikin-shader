#ifndef COMMON_END_PORTAL_GLSL
#define COMMON_END_PORTAL_GLSL

#include "/shader.h"

// Iris draws the end portal and gateway as entitySolid(end_portal.png) with a
// 0.2 wide uv window and a flat 0.075/0.15/0.2 vertex colour. that colour is the
// only thing that separates them from a dark block in the gbuffer.
const vec3 PORTAL_TINT_DIRECTION = vec3(0.2873, 0.5746, 0.7661);

#define PORTAL_TINT_MIN 0.001
#define PORTAL_TINT_MAX 0.3
#define PORTAL_TINT_TOLERANCE 0.9995
#define PORTAL_LAYER_COUNT 15
#define PORTAL_TEXELS_PER_BLOCK 0.08333333

// vanilla's per layer palette, straight from rendertype_end_portal. PORTAL_BASE
// stands in for its first sampler (end_sky x COLORS[0]), which this program
// cannot bind: it is the average of that product
const vec3 PORTAL_BASE = vec3(0.010, 0.034, 0.068);

const vec3 PORTAL_LAYER_COLORS[16] = vec3[16](
   vec3(0.022087, 0.098399, 0.110818), vec3(0.011892, 0.095924, 0.089485),
   vec3(0.027636, 0.101689, 0.100326), vec3(0.046564, 0.109883, 0.114838),
   vec3(0.064901, 0.117696, 0.097189), vec3(0.063761, 0.086895, 0.123646),
   vec3(0.084817, 0.111994, 0.166380), vec3(0.097489, 0.154120, 0.091064),
   vec3(0.106152, 0.131144, 0.195191), vec3(0.097721, 0.110188, 0.187229),
   vec3(0.133516, 0.138278, 0.148582), vec3(0.070006, 0.243332, 0.235792),
   vec3(0.196766, 0.142899, 0.214696), vec3(0.047281, 0.315338, 0.321970),
   vec3(0.204675, 0.390010, 0.302066), vec3(0.080955, 0.314821, 0.661491)
);

// both portal blocks share one flat vertex colour, so the colour itself is the
// test. the length guard rejects black and anything bright enough to be a
// normal block
bool isPortalTint(vec3 tint) {
   float len = length(tint);

   return len > PORTAL_TINT_MIN && len < PORTAL_TINT_MAX
       && dot(tint / len, PORTAL_TINT_DIRECTION) > PORTAL_TINT_TOLERANCE;
}

// rebuilds the vanilla portal pattern from a base coordinate: the world position
// projected onto the face plane when END_PORTAL is on, the screen position
// otherwise (vanilla's own projection)
vec3 getPortalColor(vec2 base) {
   vec3 portal = PORTAL_BASE;

   for (int i = 0; i < PORTAL_LAYER_COUNT; i++) {
      float layer = float(i + 1);
      float angle = radians((layer*layer*4321.0 + layer*9.0) * 2.0);
      float zoom = 4.5 - layer/4.0;
      float drift = (2.0 + layer/1.5) * frameTimeCounter * 0.00125;

      // vanilla feeds the layer matrix a row vector, so rotate and scale come
      // first and the offset lands on top in unrotated texture space. that is
      // what makes every layer drift in its own direction - keep the addition
      // outside the rotation
      vec2 pos = mat2(cos(angle), sin(angle), -sin(angle), cos(angle)) * base * zoom
               + vec2(8.5/layer, 0.5*drift) + 0.25;

      portal += texture2D(gtexture, fract(pos)).rgb * PORTAL_LAYER_COLORS[i];
   }

   return portal;
}

#endif
