// rain and snow: texture and vertex colour only, nothing is lit
varying vec2 texUV;
varying vec4 color;

void main() {
   gl_Position = ftransform();

   color = gl_Color;
   texUV = (gl_TextureMatrix[0] * gl_MultiTexCoord0).st;
}
