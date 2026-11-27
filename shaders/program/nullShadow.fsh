// Nothing reaches this stage: the vertex shader clips every vertex. The output
// is still declared so the program has the same shape as program/shadow.fsh and
// writes to shadowcolor0 like any other shadow pass.

void main() {
   gl_FragData[0] = vec4(0.0);
}
