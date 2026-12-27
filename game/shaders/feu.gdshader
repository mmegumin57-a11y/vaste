shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/world.gdshaderinc"
// Feu d'artifice : chaque étincelle calcule sa position. INSTANCE_CUSTOM : direction (0 à 1), graine.
uniform float age = 99.0; // secondes depuis le tir : montée de 1,6 s puis éclatement
uniform vec3 col = vec3(1.0, 0.6, 0.2); uniform vec3 col2 = vec3(1.0); uniform float genre = 0.0; uniform float haut = 170.0; uniform float force = 26.0;
varying vec4 c;
#ifdef HQ
const float ECLAT = 5.0, GROS = 1.0;
#else
const float ECLAT = 0.85, GROS = 2.2; // pas de lueur sur téléphone : étincelles plus grosses, sans saturer en blanc
#endif
void vertex() {
	vec4 q = INSTANCE_CUSTOM; vec3 d = q.xyz * 2.0 - 1.0; float t = age - 1.6, sz; vec3 p;
	if (t < 0.0) { float u = clamp(age / 1.6, 0.0, 1.0) - q.w * 0.09; p = vec3(0.0, haut * (1.0 - pow(1.0 - max(u, 0.0), 2.0)), 0.0); sz = 0.7; c = vec4(1.0, 0.72, 0.38, u > 0.0 ? 0.9 * (1.0 - q.w) : 0.0); }
	else {
		d = normalize(d) * (genre > 1.5 ? 1.0 : genre > 0.5 ? mix(0.55, 1.0, step(0.5, q.w)) : 0.75 + 0.3 * q.w); if (genre > 1.5) d.y *= 0.25; float r = force * (1.0 - exp(-t * 1.7)) / 0.85; p = vec3(0.0, haut, 0.0) + d * r - vec3(0.0, 2.4 * t * t * (genre > 0.5 && genre < 1.5 ? 1.5 : 1.0), 0.0);
		float v = smoothstep(genre > 0.5 && genre < 1.5 ? 3.6 : 2.7, 0.5, t), sc = 0.55 + 0.45 * sin(wtime * (30.0 + 20.0 * q.w) + q.w * 90.0); sz = mix(1.5, 0.65, smoothstep(0.0, 1.8, t)); c = vec4(mix(col, col2, genre > 0.5 ? step(0.5, q.w) : smoothstep(0.4, 1.8, t)) * (1.0 + 3.0 * exp(-t * 6.0)), v * mix(1.0, sc, smoothstep(0.9, 1.8, t)));
	}
	vec3 w = (MODEL_MATRIX * vec4(p, 1.0)).xyz; sz *= GROS; sz *= 1.0 + distance(w, cam_pos) * 0.0016; vec2 e = (UV * 2.0 - 1.0) * sz; vec4 vp = VIEW_MATRIX * vec4(w, 1.0); vp.xy += e; POSITION = PROJECTION_MATRIX * vp; if (c.a < 0.004) POSITION = vec4(2.0, 2.0, 2.0, 1.0);
}
void fragment() { vec2 q = UV * 2.0 - 1.0; float r = dot(q, q); ALBEDO = cecr(c.rgb * ECLAT); ALPHA = c.a * (exp(-r * 5.0) - 0.0067) * step(r, 1.0); }
