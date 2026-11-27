#define GBUFFERS_SKYTEXTURED

#include "/shader.h"

varying vec2 texUV;
varying float fogMix;
varying vec4 color;

#ifdef THE_END
   varying vec3 starPos;
#endif

void main() {
   #ifdef THE_END
      // the End's sky is a tiled texture with the star streaks generated on top
      // of it. vanilla multiplies the whole sample by the vertex colour, not
      // just the alpha like the overworld sun and moon
      vec4 albedo = texture2D(gtexture, texUV) * color;

      albedo.rgb = mix(albedo.rgb, albedo.rgb * fogColor, END_SKY_TINT);

      // the star field is a polar grid over the dome: slice picks the cell, so
      // every cell gets its own streak direction, and invDist is how far the
      // fragment sits from the cell centre
      float theta   = mod(atan(starPos.y, starPos.x), PI) - HALF_PI;
      float phi     = acos(starPos.z / length(starPos)) - HALF_PI;
      float slice   = ceil(atan(theta, phi) * END_STARS_AMOUNT);
      float offset  = cos(slice);
      float invDist = offset / (theta*theta + phi*phi);
      float time    = frameTimeCounter * END_STARS_SPEED;

      slice *= offset;

      // per-channel trail decay (R,G,B,A): a bigger k gives shorter, sharper
      // streaks. dividing by invDist keeps the centre of a cell brightest
      vec4 stars = exp(fract(invDist + slice + time) * -END_STAR_DECAY) / invDist;

      gl_FragData[0] = albedo + clamp(stars, vec4(0.0), vec4(1.0)) * END_STARS_OPACITY;
   #else
      vec4 albedo = texture2D(gtexture, texUV);

      // vanilla dims the sun and moon in rain through the alpha of the colour
      // modulator and never touches their rgb
      albedo.a *= color.a;

      // transparent texels must not write depth, or they would clip the stars
      // that are drawn right after them
      if (albedo.a == 0.0) {
         discard;
      }

      // sun and moon: the only sky draw that sits far enough out for a water or
      // blindness fog to swallow it, so fade them into the fog instead of letting
      // them punch through a sky that is already fogged
      gl_FragData[0] = vec4(mix(albedo.rgb, fogColor, fogMix), albedo.a * (1.0 - fogMix));
   #endif
}
