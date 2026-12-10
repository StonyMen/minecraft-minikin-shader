#ifndef SHADER_H
#define SHADER_H

// target versions: minecraft 1.20.1 and later, on iris. a newer block name is
// written bare, because iris skips a name it cannot resolve and keeps the rest of
// the row. a newer iris uniform, attribute or directive is not, so those keep an
// MC_VERSION test

// =============================================================================
// 1. player options
//
// Iris builds the settings menu from these declarations and persists the values
// by option name, so renaming one silently resets that setting for every
// player. add a new option instead of renaming an old one.
//
// a define is only treated as an option when it carries a //[value list].
// =============================================================================

// the sun and the moon get one slider each. which one applies is decided by
// sunHeight dropping below the horizon, the same test getLightColor uses to
// pick its colour, so strength and colour can never disagree
#define SUN_LIGHT_BRIGHTNESS 0.8 //[0.0 0.05 0.1 0.15 0.2 0.25 0.3 0.35 0.4 0.45 0.5 0.55 0.6 0.65 0.7 0.75 0.8 0.85 0.9 0.95 1.0 1.05 1.1 1.15 1.2 1.25 1.3 1.35 1.4 1.45 1.5 1.55 1.6 1.65 1.7 1.75 1.8 1.85 1.9 1.95 2.0]
#define MOON_LIGHT_BRIGHTNESS 0.8 //[0.0 0.05 0.1 0.15 0.2 0.25 0.3 0.35 0.4 0.45 0.5 0.55 0.6 0.65 0.7 0.75 0.8 0.85 0.9 0.95 1.0 1.05 1.1 1.15 1.2 1.25 1.3 1.35 1.4 1.45 1.5 1.55 1.6 1.65 1.7 1.75 1.8 1.85 1.9 1.95 2.0]

// the end has no sun, so its only directional light is the flash. this scales
// that one contribution and nothing else: at 0 the flash still brightens the
// dimension through the lightmap, it just stops adding light and shadow of its
// own. the overworld and the nether never read it
#define END_FLASH_LIGHT_STRENGTH 0.2 //[0.0 0.05 0.1 0.15 0.2 0.25 0.3 0.35 0.4 0.45 0.5 0.55 0.6 0.65 0.7 0.75 0.8 0.85 0.9 0.95 1.0 1.05 1.1 1.15 1.2 1.25 1.3 1.35 1.4 1.45 1.5 1.55 1.6 1.65 1.7 1.75 1.8 1.85 1.9 1.95 2.0]

#define ENABLE_FOG
#define OVERWORLD_FOG_MAX_SLIDER 5 //[0 1 2 3 4 5 6 7 8 9 10]
#define OVERWORLD_FOG_MIN_SLIDER 2 //[0 1 2 3 4 5 6 7 8 9 10]
#define WEATHER_OPACITY 0.5 //[0.0 0.05 0.1 0.15 0.2 0.25 0.3 0.35 0.4 0.45 0.5 0.55 0.6 0.65 0.7 0.75 0.8 0.85 0.9 0.95 1.0]

// reflections share one 0-10 scale on every surface: 10 is a full mirror, 5 is
// a half-strength mix, 0 turns both the value and the trace off. the two knobs
// differ only in where they are applied - blocks bake theirs in lit.fsh through
// BLOCK_REFLECTION_SCALE below, the water is scaled in common/ssr.glsl - so the
// same number has to produce the same strength on both
#define BLOCK_REFLECTION_STRENGTH 5  //[0 1 2 3 4 5 6 7 8 9 10]
#define WATER_REFLECTION_STRENGTH 5  //[0 1 2 3 4 5 6 7 8 9 10]
// under water the trace runs the same way, but everything it returns is scaled
// by this. a full strength reflection down there reads as a mirror laid over the
// scene, because the ray re-enters the water volume instead of a clean surface
// in the air. 0 kills the underwater reflection entirely, 1 makes it match the
// surface seen from above
#define UNDERWATER_REFLECTION_MULT 0.2 //[0.0 0.05 0.1 0.15 0.2 0.25 0.3 0.35 0.4 0.45 0.5 0.55 0.6 0.65 0.7 0.75 0.8 0.85 0.9 0.95 1.0]
#define SSR_MAX_STEPS 10     //[1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 20 24 32 64 96 128 256 512]
#define SSR_STEP_SIZE 1.5    //[0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0]
#define SSR_BINARY_STEPS 4   //[1 2 3 4 5 6 7 8 9 10]

// both strengths at 0 means no surface can produce a reflection, so final.fsh
// skips the trace and the two buffers it reads. the gbuffer still writes
// colortex6/7: a DRAWBUFFERS comment is read before the preprocessor runs, so
// an option cannot switch it off
#if BLOCK_REFLECTION_STRENGTH > 0 || WATER_REFLECTION_STRENGTH > 0
   #define REFLECTIONS_ON
#endif

#define SHADOW_PIXEL_BANDS 16     //[0 4 8 16 32 64 128 256 512 1024 2048]

// translucent casters (glass, water, ice): 0 = none, 1 = grey shadow,
// 2 = the block's own colour. 1 and 2 cost two extra shadow map lookups
#define TRANSLUCENT_SHADOW_MODE 1 //[0 1 2]

// engine parameters: read by Iris, not by the shaders themselves
const int   shadowMapResolution = 1024;  //[256 512 1024 2048 3072 4096]
const float shadowDistance      = 128.0; //[8.0 16.0 32.0 64.0 96.0 128.0 192.0 256.0 384.0 512.0 1024.0]
// fixed at the Iris default: no allowed-value list, so it stays out of the menu
const float shadowIntervalSize  = 2.0;
const float shadowDistanceRenderMul = 1.0;
const float entityShadowDistanceMul = 0.25; //[0.125 0.2 0.25 0.333 0.5 0.75 1.0]
const float sunPathRotation = -30.0; //[-90.0 -85.0 -80.0 -75.0 -70.0 -65.0 -60.0 -55.0 -50.0 -45.0 -40.0 -35.0 -30.0 -25.0 -20.0 -15.0 -10.0 -5.0 0.0 5.0 10.0 15.0 20.0 25.0 30.0 35.0 40.0 45.0 50.0 55.0 60.0 65.0 70.0 75.0 80.0 85.0 90.0]

// the cloud geometry is vanilla, these options only shade it
#define CLOUD_LIGHT_GAIN 0.5        //[0.0 0.05 0.1 0.15 0.2 0.25 0.3 0.35 0.4 0.45 0.5 0.55 0.6 0.65 0.7 0.75 0.8 0.85 0.9 0.95 1.0 1.05 1.1 1.15 1.2 1.25 1.3 1.35 1.4 1.45 1.5 1.55 1.6 1.65 1.7 1.75 1.8 1.85 1.9 1.95 2.0]
#define CLOUD_SILVER_LINING 0.5     //[0.0 0.05 0.1 0.15 0.2 0.25 0.3 0.35 0.4 0.45 0.5 0.55 0.6 0.65 0.7 0.75 0.8 0.85 0.9 0.95 1.0]
#define CLOUD_WEATHER_DARKNESS 0.15 //[0.0 0.05 0.1 0.15 0.2 0.25 0.3 0.35 0.4 0.45 0.5 0.55 0.6 0.65 0.7 0.75 0.8 0.85 0.9 0.95 1.0]

#define WATER_WAVE_SPEED 2         //[0 1 2 3 4 5 6 7 8 9 10]
#define WATER_BRIGHTNESS 0.5       //[0.0 0.05 0.1 0.15 0.2 0.25 0.3 0.35 0.4 0.45 0.5 0.55 0.6 0.65 0.7 0.75 0.8 0.85 0.9 0.95 1.0]
#define WATER_SATURATION 0.8       //[0.0 0.05 0.1 0.15 0.2 0.25 0.3 0.35 0.4 0.45 0.5 0.55 0.6 0.65 0.7 0.75 0.8 0.85 0.9 0.95 1.0]
#define WATER_MAX_OPACITY 0.8      //[0.0 0.05 0.1 0.15 0.2 0.25 0.3 0.35 0.4 0.45 0.5 0.55 0.6 0.65 0.7 0.75 0.8 0.85 0.9 0.95 1.0]
#define WATER_MIN_GLINT 8          //[-1 0 1 2 3 4 5 6 7 8 9 10]
#define WATER_GLINT_CUTOFF 0.6     //[0.0 0.05 0.1 0.15 0.2 0.25 0.3 0.35 0.4 0.45 0.5 0.55 0.6 0.65 0.7 0.75 0.8 0.85 0.9 0.95 1.0]
#define WATER_GLINT_BRIGHTNESS 0.8 //[0.0 0.05 0.1 0.15 0.2 0.25 0.3 0.35 0.4 0.45 0.5 0.55 0.6 0.65 0.7 0.75 0.8 0.85 0.9 0.95 1.0 1.05 1.1 1.15 1.2 1.25 1.3 1.35 1.4 1.45 1.5 1.55 1.6 1.65 1.7 1.75 1.8 1.85 1.9 1.95 2.0]

// the row behind this is not only ores: emissive plants and the sculk sensor
// take the same warm fill light, and a block id can only carry one row
#define GLOWING_BLOCKS
#define ENTITY_SHADOW_MODE 1 //[-1 0 1]
// the sky (sun, moon, the flat backdrop), the cloud layer and the end's star
// field are three separate toggles: the clouds cost their own texture fetch
// loop, wanting the sky without clouds should not take the sun away with it,
// and the stars are a detail of the end's dome that has to survive the dome
// itself being hidden
#define ENABLE_SKY
#define ENABLE_CLOUDS
#define ENABLE_END_STARS
#define NETHER_COLOR_GRADING
#define END_PORTAL

// -1 = off, 0 = only while holding a light, 1 = always
#define HAND_LIGHT_MODE 0 //[-1 0 1]

#ifdef OVERWORLD
   #define ENABLE_SHADOWS
#endif

// the end has no sun, but it periodically fires a flash from a random direction.
// iris points shadowLightPosition at that direction and rotates the shadow pass
// to match, as soon as shaders.properties declares endFlashShadows. the flash is
// the only directional light there, so this stays on even when the overworld
// toggle is off: the two dimensions never share a frame
// the version test is part of the condition because the flash itself only
// arrived in 1.21.9, and iris_inline_glint is a second signal from the same
// release line, so a version scheme that no longer maps to 12109 still keeps
// the flash alive
#if defined THE_END && (MC_VERSION >= 12109 || defined IRIS_INLINE_GLINT)
   #define END_FLASH_SHADOWS
#endif

#if defined ENABLE_SHADOWS || defined END_FLASH_SHADOWS
   #define HAS_SHADOWS
#endif

// flat lighting is derived, never chosen: per-face shading only earns its keep
// once a shadow explains it. without a shadow pass the faceting reads as
// arbitrary bands, so a dimension with nothing to cast - the nether, or the
// overworld with shadows off - draws every face at one brightness. lit.vsh
// tests HAS_SHADOWS for this directly, there is no option left to disagree with

// =============================================================================
// 2. hidden tunables
//
// no value list on purpose: a define only becomes a menu option when it is
// followed by //[...], so nothing here reaches the menu and nothing is saved.
// to promote one, three steps and no code moves:
//   1. append a value list
//   2. add the name to a screen in shaders.properties
//   3. add it to sliders= if it should be a slider
//
// only scalars can become menu entries. colours and vectors can stay here, but
// promoting one means splitting it into components first.
// =============================================================================

// surface lighting
const vec3  MOON_LIGHT_COLOR        = vec3(0.1, 0.15, 0.3);
// shadow colour: g and b above 1, so anything lit only by the sky leans blue
const vec3  SHADOW_TINT             = vec3(1.0, 1.06666, 1.2);
// the fraction of the light a fully shadowed surface keeps, so a shadow never
// goes black
#define SHADOW_AMBIENT_FLOOR 0.75
// how much light passes through a translucent caster (glass, water, ice)
#define TRANSLUCENT_SHADOW_TRANSMIT 0.55
#define DIFFUSE_UNDERWATER 0.5
#define DIFFUSE_THIN 0.75
// at or above this lightSourceLevel the per-face shading is skipped and the
// surface draws at full brightness, so lava and torches do not go dark on their
// unlit sides
#define EMISSIVE_LIGHT_THRESHOLD 0.933

// torches
const vec3  TORCH_OUTER_COLOR = vec3(1.0, 0.55, 0.2);
const vec3  TORCH_MID_COLOR   = vec3(1.0, 0.8, 0.6);
const vec3  TORCH_CORE_COLOR  = vec3(1.0, 0.85, 0.7);
#define TORCH_CORE_SHARPNESS 8.0

// reflections
//
// the water starts from a reflectivity of 0.99, so its scale only has to bring
// one slider unit down to a tenth of that. a block starts from its own baked
// gain, which tops out near 0.15 for a typical reflective block, so its scale
// has to be several times larger for the same number to mean the same thing.
// change one of these and check the other: they are a pair, not two knobs
#define BLOCK_REFLECTION_SCALE 0.7

// water
// wave reach was a menu entry; it is fixed now, because the only value anyone
// kept was 1 and 0 would flatten the surface into a mirror
#define WATER_WAVE_SIZE 1
#define WATER_WAVE_REACH 20.0
#define WATER_WAVE_REACH_BIAS 0.4
#define WATER_STILL_GLINT_SCALE 0.1
#define WATER_NORMAL_WAVE_SCALE 0.01
#define WATER_REFLECTION_SCALE 0.1

// clouds
const vec3  CLOUD_DAY_COLOR    = vec3(1.0, 0.86, 0.74);
const vec3  CLOUD_SUNSET_COLOR = vec3(1.0, 0.55, 0.32);
const vec3  CLOUD_MOON_COLOR   = vec3(0.52, 0.70, 1.0);
#define CLOUD_WARMTH_GAIN 0.6
#define CLOUD_WARMTH_HEIGHT 0.22
#define CLOUD_RIM_SHARPNESS 8.0
// one cloud texel in uv: the cloud texture is 256 wide, so 1/256. cloudEdge in
// clouds.fsh steps one of these to look for a neighbour that is empty
#define CLOUD_TEXEL 0.00390625

// the end
const vec3  END_AMBIENT_TINT = vec3(0.83, 0.7, 1.0);
// trail decay per channel (r,g,b,a); a bigger value gives a shorter streak
const vec4  END_STARS_DECAY  = vec4(200.0, 500.0, 100.0, 100.0);
// the streaks used to be three sliders of their own. these are the values they
// settled on, and only ENABLE_END_STARS in the options above survived: amount
// packs more, thinner slices into the polar grid, speed scales how fast the
// pattern scrolls through those slices, and opacity is how much of a streak
// reaches the dome
#define END_STARS_SPEED 0.01
#define END_STARS_AMOUNT 128.0
#define END_STARS_OPACITY 0.2
#define END_AMBIENT_TILT 0.02
#define END_SKY_TINT 0.9

// the flash: near white with the same violet lean as the ambient tint. its
// strength is the END_FLASH_LIGHT_STRENGTH option above, not a constant here
const vec3  END_FLASH_LIGHT_COLOR = vec3(1.0, 0.92, 1.0);

// =============================================================================
// 3. structural constants
// =============================================================================

#define CLOUD_HEIGHT 192.0
#define CLOUD_THICKNESS 4.0
#define END_STARS_FLOOR 256.0

// below this a surface is not worth tracing; ssr.glsl also uses it to skip the
// reflection resolve entirely, so a block with no entry costs nothing
#define MIN_REFLECTIVITY 0.01
// water's own reflectivity. ssr.glsl compares against it to tell water from the
// other translucent surfaces, so it is an identity as much as a strength
#define WATER_REFLECTIVITY 0.99

// far enough out that anything using it is drawn last, no matter the render
// distance: the sky plane, and the fog length it is sampled with
#define FAR_AWAY 9999999999.0

#define HALF_PI 1.570796326
#define PI 3.141592653
#define SQRT_2 1.414213562
#define SUNSET 0.5325 // 12780
#define MIDNIGHT 0.75 // 18000
#define SUNRISE 0.9675 // 23220

// worldTime arrives in ticks and one day is 24000 of them
const float DAY_FRACTION_PER_TICK = 1.0/24000.0;

// the two fog sliders are independent, so the order has to be repaired rather
// than trusted: clamp() with a min above its max is undefined in glsl, and a
// player who drags the pair past each other would otherwise get garbage fog
const float OVERWORLD_FOG_SLIDER_A = 1.0 - 0.1*OVERWORLD_FOG_MAX_SLIDER;
const float OVERWORLD_FOG_SLIDER_B = 1.0 - 0.1*OVERWORLD_FOG_MIN_SLIDER;
const float OVERWORLD_FOG_MIN = min(OVERWORLD_FOG_SLIDER_A, OVERWORLD_FOG_SLIDER_B);
const float OVERWORLD_FOG_MAX = max(OVERWORLD_FOG_SLIDER_A, OVERWORLD_FOG_SLIDER_B);

// the lightmap is block light on x and sky light on y. AMBIENT_UV.x is the
// column getAmbientColor reads the sky-only ambient from; TORCH_UV_RANGE is the
// span of that x axis getTorchColor rescales the torch brightness against
const vec2 AMBIENT_UV = vec2(8.0/255.0, 247.0/255.0);
const vec2 TORCH_UV_RANGE = vec2(8.0/255.0, 231.0/255.0);

// squared, so the shadow distance test in getLightStrength needs no sqrt
const float SHADOW_MAX_DIST_SQUARED = shadowDistance * shadowDistance;
const float INV_SHADOW_MAX_DIST_SQUARED = 1.0/SHADOW_MAX_DIST_SQUARED;

// =============================================================================
// 4. option visibility stubs
//
// a boolean option is only listed when it is checked with #ifdef / #ifndef
// somewhere, so these stubs keep every toggle in the menu
// =============================================================================

#ifdef ENABLE_FOG
#endif
#ifdef ENABLE_SKY
#endif
#ifdef ENABLE_CLOUDS
#endif
#ifdef ENABLE_END_STARS
#endif
#ifdef ENTITY_SHADOW_MODE
#endif
#ifdef NETHER_COLOR_GRADING
#endif

// =============================================================================
// 5. shared declarations
// =============================================================================

#include "/common/ids.glsl"
#include "/common/uniforms.glsl"

#endif
