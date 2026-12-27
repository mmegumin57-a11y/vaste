shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/couleur.gdshaderinc"
// Balise de lieu : anneau au sol (0) ou faisceau vertical doux (1).
uniform int genre = 0; uniform vec3 teinte : source_color = vec3(1.0, 0.18, 0.12); uniform float force = 1.0;
global uniform float wtime; global uniform float night;
void fragment() {
	float a = 0.0; float d = -VERTEX.z;
	if (genre == 0) { vec2 p = (UV - 0.5) * 2.0; float r = length(p), an = atan(p.y, p.x) / 6.28318; float w = fwidth(r) + 0.004; a = smoothstep(0.055 + w, 0.030, abs(r - 0.90)) * (0.72 + 0.28 * step(0.5, fract(an * 24.0 + wtime * 0.25))); a += smoothstep(0.90, 0.35, r) * 0.0 + smoothstep(0.55, 0.90, r) * step(r, 0.90) * 0.26 + smoothstep(0.03, 0.0, abs(r - fract(wtime * 0.45) * 0.9)) * 0.35 * (1.0 - fract(wtime * 0.45)); }
	else { float x = abs(UV.x - 0.5) * 2.0; a = pow(1.0 - x, 2.2) * pow(UV.y, 1.7) * 0.34 * smoothstep(3.0, 11.0, d); }
	ALBEDO = cecr(cadd(clin(teinte) * a * force * mix(2.6, 1.2, night) * smoothstep(420.0, 300.0, d), mix(0.22, 0.012, night)));
}
