shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/world.gdshaderinc"
// Lumières du ciel (spectacles.gd). genre 1 : arc-en-ciel, 2 : étoile filante, 3 : lanterne volante, 4 : gerbe de lave.
uniform int genre = 1; uniform float k = 0.0;
varying vec4 vc;
void vertex() {
	vc = vec4(1.0); POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)); // écrit dans un seul cas, POSITION serait vide dans les autres
	if (genre == 3) { vc = INSTANCE_CUSTOM; }
	else if (genre == 4) {
		vec4 q = INSTANCE_CUSTOM; float P = 5.5, t = fract(wtime / P + q.w) * P; vec3 v = vec3((q.x - 0.5) * 26.0, 34.0 + 26.0 * q.y, (q.z - 0.5) * 26.0); vec3 p = v * t - vec3(0.0, 4.9 * t * t, 0.0); vec3 w = (MODEL_MATRIX * vec4(p, 1.0)).xyz; vec3 av = v - vec3(0.0, 9.8 * t, 0.0);
		vec4 vp = VIEW_MATRIX * vec4(w, 1.0); vec2 dir = (VIEW_MATRIX * vec4(av, 0.0)).xy; dir = length(dir) > 0.1 ? normalize(dir) : vec2(0.0, 1.0); vec2 u = UV * 2.0 - 1.0; float s = (0.45 + 0.8 * q.y) * (1.0 + distance(w, cam_pos) * 0.0011); vp.xy += (dir * u.y * 2.6 + vec2(-dir.y, dir.x) * u.x) * s; POSITION = PROJECTION_MATRIX * vp; vc = vec4(mix(vec3(1.0, 0.62, 0.20), vec3(1.0, 0.16, 0.02), smoothstep(0.5, 4.5, t)), smoothstep(5.5, 3.6, t));
	}
}
void fragment() {
	vec3 c = vec3(0.0); float a = 1.0; vec2 u = UV;
	if (genre == 1) {
		float x = u.y; vec3 s = clamp(vec3(1.5 - abs(x - 0.86) * 5.5, 1.35 - abs(x - 0.55) * 5.0, 1.45 - abs(x - 0.24) * 5.0), 0.0, 1.0); c = s * s * smoothstep(0.0, 0.14, x) * smoothstep(1.0, 0.86, x) * 0.75;
	} else if (genre == 2) { float y = abs(u.y * 2.0 - 1.0); c = vec3(0.85, 0.93, 1.0) * pow(u.x, 3.0) * exp(-y * y * 9.0 / (0.15 + u.x)) * 22.0; }
	else if (genre == 3) { float h = clamp(u.y, 0.0, 1.0); c = mix(vec3(1.0, 0.30, 0.07), vec3(1.0, 0.66, 0.26), smoothstep(0.25, 1.0, h)) * mix(0.9, 3.6, h) * (0.86 + 0.14 * sin(wtime * (5.0 + vc.w * 4.0) + vc.w * 60.0)) * vc.x; }
	else { float r = dot(u * 2.0 - 1.0, u * 2.0 - 1.0); c = vc.rgb * 7.0; a = vc.a * max(exp(-r * 3.2) - 0.04, 0.0); }
	ALBEDO = cecr(c * k); ALPHA = a;
}
