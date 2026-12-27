shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://shaders/couleur.gdshaderinc"
// Invocation : colonne de lumière (0), comète (1), onde au sol (2).
uniform int genre = 0; uniform vec3 teinte : source_color = vec3(1.0, 0.8, 0.3); uniform float force = 1.0; uniform float t = 0.0;
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float br(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	float a = 0.0;
	if (genre == 0) { float cam_ = smoothstep(1.5, 5.0, -VERTEX.z); float nv = abs(dot(NORMAL, VIEW)); a = cam_ * pow(nv, 1.6) * pow(UV.y, 1.5) * (0.45 + 0.75 * br(vec2(abs(UV.x - 0.5) * 34.0, UV.y * 2.5 + t * 1.6)) * br(vec2(abs(fract(UV.x + 0.25) - 0.5) * 80.0, UV.y * 1.2 + t * 2.6))); }
	else if (genre == 1) { vec2 p = vec2((UV.x - 0.5) * 2.0, UV.y); float l = 1.0 - p.y; a = exp(-p.x * p.x * (18.0 + 200.0 * l)) * pow(p.y, 3.2) * 1.6 + exp(-dot(vec2(p.x, (p.y - 0.94) * 9.0), vec2(p.x, (p.y - 0.94) * 9.0)) * 34.0) * 5.0; a *= smoothstep(1.0, 0.97, p.y); }
	else { float r = length(UV - 0.5) * 2.0; a = smoothstep(0.16, 0.0, abs(r - t)) * (1.0 - t) * 2.2 + 0.5 * (1.0 - t) * smoothstep(t, 0.0, r); a *= smoothstep(1.0, 0.92, r); }
	ALBEDO = cecr(cadd(mix(clin(teinte), vec3(1.0), clamp(a * 0.35, 0.0, 0.7)) * a * force * 3.0, 0.05));
}
