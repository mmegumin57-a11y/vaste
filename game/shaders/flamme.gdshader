shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Jet des réacteurs du sac à dos : cœur blanc bleuté, anneaux de choc, bord orangé qui s'efface.
#include "res://shaders/world.gdshaderinc"
uniform float force = 1.0;
varying float y_; varying float nv_;
void vertex() { y_ = 0.5 - VERTEX.y; float s = sin(y_ * 26.0 - wtime * 60.0) * 0.06 * y_; VERTEX.xz *= 1.0 + s + 0.35 * sin(y_ * 3.14159) * min(force, 1.0); }
void fragment() {
	float nv = abs(dot(NORMAL, VIEW)), co = pow(nv, 1.6), fin = pow(1.0 - y_, 1.5), an = 0.62 + 0.38 * sin(y_ * 38.0) * (1.0 - y_);
	vec3 c = mix(vec3(1.0, 0.36, 0.10), vec3(0.45, 0.62, 1.0), co) * co * 1.4 + vec3(1.0, 0.95, 0.9) * pow(nv, 5.0) * an * (1.0 - y_) * 2.4;
	vec3 e = c * fin * force * mix(1.5, 1.0, night); ALBEDO = cecr(CURRENT_RENDERER == RENDERER_COMPATIBILITY ? e * 0.7 : e * 1.6);
}
