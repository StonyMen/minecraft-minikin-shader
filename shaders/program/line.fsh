// the block outline and the debug lines (hitboxes, chunk borders): unlit, the
// colour arrives from the vertex
varying vec4 color;

void main() {
   gl_FragData[0] = color;
}
