// fullscreen quad; all of the work is in final.fsh
varying vec2 texUV;

void main() {
   gl_Position = ftransform();

   texUV = gl_MultiTexCoord0.st;
}
