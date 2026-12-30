shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/world.gdshaderinc"
#include "res://shaders/carte.gdshaderinc"
// Immeubles de la carte. UV : mètres le long du mur et hauteur ; UV2 : hauteur totale, numéro au hasard.
uniform float haut = 0.34;
varying vec3 q; varying vec3 nn;
void vertex() { q = vec3(UV, UV2.x); nn = vec3(NORMAL.xz, UV2.y); VERTEX.y = min(VERTEX.y, 190.0) * haut; }
void fragment() {
	vec3 co; float z = -VERTEX.z;
	if (q.x < 0.0) { co = mix(mix(vec3(0.80, 0.77, 0.71), vec3(0.957, 0.925, 0.871), clamp(q.z / 110.0, 0.0, 1.0)), mix(vec3(0.227, 0.267, 0.408), vec3(0.408, 0.455, 0.620), clamp(q.z / 110.0, 0.0, 1.0)), nuit); }
	else {
		float l = 0.5 + 0.5 * dot(nn.xy, vec2(-0.8, -0.6)); co = mix(mix(vec3(0.44, 0.41, 0.37), vec3(0.745, 0.70, 0.64), l), mix(vec3(0.086, 0.11, 0.204), vec3(0.259, 0.29, 0.44), l), nuit); co *= mix(0.80, 1.0, clamp(q.y / 18.0, 0.0, 1.0));
		vec2 c = q.xy / vec2(5.2, 7.5), f = fract(c), w = fwidth(c); float g = smoothstep(0.75, 0.30, max(w.x, w.y)); float on = step(0.45, fract(sin(dot(floor(c) + nn.z * 91.0, vec2(12.9898, 78.233))) * 43758.5453)); float v = smoothstep(0.24, 0.30, f.x) * smoothstep(0.76, 0.70, f.x) * smoothstep(0.26, 0.32, f.y) * smoothstep(0.76, 0.70, f.y);
		co = mix(co, vec3(1.0, 0.80, 0.47), nuit * 0.95 * on * mix(0.17, v, g)); co *= 1.0 - (1.0 - nuit) * 0.16 * v * g;
	}
	ALBEDO = sor(loin(co, z));
}
