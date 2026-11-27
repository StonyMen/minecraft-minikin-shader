// The nether and the end never sample the shadow map (ENABLE_SHADOWS is only
// defined for the overworld), but Iris only hides vanilla's round entity shadow
// while the dimension has a shadow renderer. That renderer needs a shadow
// program to exist, so this pass exists purely to satisfy it.
//
// Every vertex is pushed outside the clip volume, so the pass rasterises
// nothing and costs a single draw call per caster batch.

void main() {
   gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
}
