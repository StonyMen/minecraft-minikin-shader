#include "/shader.h"

// the plain path: texture, lightmap, vertex colour and nothing else. used by the
// armour glint quad and spider eyes, which need the vanilla result untouched -
// any shading added here would flicker as the geometry passes through it

varying vec2 lightUV;
varying vec2 texUV;
varying vec4 color;

void main() {
   gl_FragData[0] = texture2D(gtexture, texUV)
                  * texture2D(lightmap, lightUV)
                  * color;
}
