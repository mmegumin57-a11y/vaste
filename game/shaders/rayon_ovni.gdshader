shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Rayon de la soucoupe : cône de lumière, anneaux qui montent, bords doux, plus fort la nuit.
#include "res://shaders/world.gdshaderinc"
uniform float force = 0.0;
uniform float haut = 6.0;
varying float y_;
void vertex() { y_ = 0.5 - VERTEX.y; } // 0 en haut, 1 au sol
void fragment() {
	float nv = abs(dot(NORMAL, VIEW)), bord = smoothstep(0.0, 0.55, nv), m = y_ * haut, an = pow(0.5 + 0.5 * sin(m * 2.4 + wtime * 7.0), 6.0), f = 0.10 + 0.16 * an + 0.05 * sin(m * 11.0 + wtime * 13.0);
	float e = bord * f * mix(1.6, 0.55, y_) * smoothstep(1.0, 0.86, y_) * force * mix(0.70, 0.17, dusk()); ALBEDO = cecr(vec3(0.42, 0.86, 1.0) * e * (CURRENT_RENDERER == RENDERER_COMPATIBILITY ? 1.0 : 1.7));
}
