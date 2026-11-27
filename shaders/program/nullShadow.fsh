// unreachable - the vertex shader clips every vertex. the output is still
// declared so the program keeps the same shape as program/shadow.fsh

void main() {
   gl_FragData[0] = vec4(0.0);
}
