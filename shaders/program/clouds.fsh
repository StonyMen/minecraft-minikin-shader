#define GBUFFERS_CLOUDS

#include "/shader.h"

varying float fogMix;
varying float cloudTopness;
varying vec2 texUV;
varying vec3 viewDir;
varying vec4 color;

#include "/common/math.glsl"
#include "/common/transformations.glsl"

// one texel is one cloud block, so an empty alpha next to this one means we are
// on the edge of a block
float cloudEdge(vec2 uv) {
   float around = texture2D(gtexture, uv + vec2(CLOUD_TEXEL, 0.0)).a
                + texture2D(gtexture, uv - vec2(CLOUD_TEXEL, 0.0)).a
                + texture2D(gtexture, uv + vec2(0.0, CLOUD_TEXEL)).a
                + texture2D(gtexture, uv - vec2(0.0, CLOUD_TEXEL)).a;

   return clamp(4.0 - around, 0.0, 1.0);
}

void main() {
   // with the option off the pass still runs, so it has to drop its fragments
   // here instead; nothing is drawn and the clear colour shows through
   #ifndef ENABLE_CLOUDS
      discard;
   #endif

   vec4 albedo = texture2D(gtexture, texUV);

   // threshold kept low on purpose: mipmaps blur the alpha at distance and a
   // higher cut would punch holes in far clouds
   if (albedo.a < 0.1) {
      discard;
   }

   vec3 dir     = normalize(viewDir);
   vec3 sunDir  = normalize(sunPosition);
   vec3 moonDir = normalize(moonPosition);

   // the moon takes over once the sun is down, exactly like the vanilla light
   float lightDot = max(dot(dir, sunDir), dot(dir, moonDir));

   // vanilla gives the cloud a colour but never says which light is doing the
   // lighting, so the light colour is rebuilt here: the sun is warm, the moon cold
   float sunHeight = (mat3(gbufferModelViewInverse) * sunDir).y;

   // 1 while the sun is up, 0 once it is gone and only the moon is left
   float daylight = smoothstep(-0.08, 0.02, sunHeight);

   // warm yellow overhead, orange only near the horizon; the range is short on
   // purpose, spreading the warmth over the whole day turns daylight red
   float warmth = (1.0 - rescale(sunHeight, 0.0, CLOUD_WARMTH_HEIGHT)) * daylight;

   vec3 sunColor = mix(CLOUD_DAY_COLOR, CLOUD_SUNSET_COLOR, warmth * CLOUD_WARMTH_GAIN);

   vec3 lightColor = mix(CLOUD_MOON_COLOR, sunColor, daylight);

   // rain puts a lid on the sky, so the cloud stops reacting to the light
   float clearSky = 1.0 - rainStrength;

   // the underside catches less light than the top, it looks away from the sky
   float exposure = clamp(lightDot, 0.0, 1.0) * mix(0.6, 1.0, cloudTopness) * clearSky;

   // vanilla colour is the baseline, the light is only added on top of it
   vec3 cloudColor = albedo.rgb * color.rgb
                   * (1.0 + CLOUD_LIGHT_GAIN * exposure * lightColor);

   // forward scattering: the rim of a block is where the most light gets through
   float glow = pow(clamp(lightDot, 0.0, 1.0), CLOUD_RIM_SHARPNESS);

   // a runtime test, not #if: CLOUD_SILVER_LINING is a float, and the glsl
   // preprocessor only takes integer constant expressions. the compiler folds
   // the comparison, so at 0 the four taps below are gone anyway
   if (CLOUD_SILVER_LINING > 0.0) {
      float edge = cloudEdge(texUV);

      cloudColor += lightColor * glow * (0.3 + 0.7 * edge) * CLOUD_SILVER_LINING * clearSky;
   }

   cloudColor *= 1.0 - rainStrength * CLOUD_WEATHER_DARKNESS;

   // no tonemapper behind this pass: rolling the peak back to 1.0 keeps the hue
   // where it would otherwise clip to white
   float peak = max(cloudColor.r, max(cloudColor.g, cloudColor.b));
   cloudColor /= max(peak, 1.0);

   // the alpha has to fade too, or a far cloud turns into a grey slab of fog
   // colour
   cloudColor = mix(cloudColor, fogColor, fogMix);

   /* DRAWBUFFERS:06 */
   gl_FragData[0] = vec4(cloudColor, albedo.a * color.a * (1.0 - fogMix));
   gl_FragData[1] = vec4(vec3(0.0), 1.0);
}
