// the nether never samples the shadow map, but iris only hides vanilla's round
// entity shadow while the dimension has a shadow renderer, and that renderer
// needs a shadow program to exist. every vertex is pushed outside the clip
// volume, so the pass rasterises nothing

void main() {
   gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
}
