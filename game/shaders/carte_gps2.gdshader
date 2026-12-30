shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/world.gdshaderinc"
#include "res://shaders/carte.gdshaderinc"
// Itinéraire violet, avec des flèches qui avancent. UV.y = distance jusqu'à l'arrivée. Rubans : CUSTOM0 = travers, UV.x = demi-largeur en mètres. Jamais plus fins que « mini » points à l'écran.
uniform float mini = 1.0; uniform float bord = 0.0; uniform float opa = 1.0; uniform float pas = 60.0; uniform float temps = 0.0;
varying float s; varying float t; varying float dm;
void vertex() {
	vec4 c = PROJECTION_MATRIX * VIEW_MATRIX * vec4(VERTEX, 1.0); float w = max(c.w, 1.0), ppm = abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y * 0.5 / w; float f = clamp(recul / w, 0.35, 1.5);
	float l = max(UV.x, mini * f / ppm); t = sign(UV2.x); dm = l; s = UV.y; VERTEX += CUSTOM0.xyz * l;
}
void fragment() {
	float a = abs(t), w = fwidth(t); vec3 co = mix(vec3(0.69, 0.294, 1.0), vec3(0.173, 0.027, 0.322), smoothstep(0.70 - w, 0.70 + w, a));
	float u = (s + a * dm * 0.62) / pas + temps, d = abs(fract(u) - 0.5) * pas / dm, wu = fwidth(u) * pas / dm; co = mix(co, vec3(1.0), smoothstep(0.20 + wu, 0.20 - wu, d) * smoothstep(0.50 + w, 0.50 - w, a) * step(wu, 1.2));
	ALBEDO = sor(loin(co, -VERTEX.z * 0.6)); ALPHA = opa;
}
