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
      // the dome is the tiled galaxy texture and the star streaks are generated
      // on top of it, but they answer to different switches: the stars stay when
      // only the dome is hidden, so the two options never have to be dragged
      // together. only both at once leaves nothing to draw
      #if !defined ENABLE_SKY && !defined ENABLE_END_STARS
         discard;
      #endif

      // hiding the dome leaves black rather than a hole; alpha stays 1 so the
      // region is still opaque to whatever reads it later
      vec4 albedo = vec4(0.0, 0.0, 0.0, 1.0);

      #ifdef ENABLE_SKY
         // vanilla multiplies the whole sample by the vertex colour, not just
         // the alpha like the overworld sun and moon
         albedo = texture2D(gtexture, texUV) * color;

         // the fog mix is only needed where vanilla brightened the sky. 1.21.9 is
         // where the End sky was reworked; before that the vertex colour already
         // carries vanilla's darkening, so mixing in the near-black end fog on top
         // of it erases the sky. the inline glint test is the usual second signal
         // for a version scheme that no longer maps to 12109
         #if MC_VERSION >= 12109 || defined IRIS_INLINE_GLINT
            albedo.rgb = mix(albedo.rgb, albedo.rgb * fogColor, END_SKY_TINT);
         #endif
      #endif

      #ifdef ENABLE_END_STARS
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
         vec4 stars = exp(fract(invDist + slice + time) * -END_STARS_DECAY) / invDist;

         albedo += clamp(stars, vec4(0.0), vec4(1.0)) * END_STARS_OPACITY;
      #endif

      gl_FragData[0] = albedo;
   #else
      // with the option off the pass still runs, so it has to drop its
      // fragments here instead; nothing is drawn and the clear colour shows
      #ifndef ENABLE_SKY
         discard;
      #endif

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
