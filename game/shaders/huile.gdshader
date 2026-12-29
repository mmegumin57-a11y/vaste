shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, unshaded;
#include "res://shaders/world.gdshaderinc"
// Tache d'huile : bord irrégulier, noire, brillante sous le ciel, à peine irisée vue de biais.
varying flat vec4 cu; varying vec3 wp; varying vec3 wn;
void vertex() { cu = INSTANCE_CUSTOM; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(MODEL_MATRIX[1].xyz); float k = (wtime - cu.x) / cu.y; vec4 v = VIEW_MATRIX * vec4(wp, 1.0); v.xyz *= 0.9972; VERTEX = v.xyz; POSITION = PROJECTION_MATRIX * v; if (k < 0.0 || k >= 1.0 || cu.x <= 0.0) POSITION = vec4(0.0, 0.0, -9.0, 1.0); }
void fragment() {
	float k = (wtime - cu.x) / cu.y; vec2 q = UV * 2.0 - 1.0; float r = length(q), n = texture(w_noise, q * 0.16 + cu.z).r * 0.65 + texture(w_noise, q * 0.55 + cu.z * 1.7).g * 0.35;
	float b = r * 1.20 + (n - 0.5) * 0.95, a = smoothstep(0.86, 0.70, b) * smoothstep(1.0, 0.92, r) * (1.0 - smoothstep(0.75, 1.0, k)) * smoothstep(120.0, 70.0, length(wp - cam_pos));
	vec3 d = normalize(cam_pos - wp); float f = pow(1.0 - clamp(dot(d, wn), 0.0, 1.0), 4.0); vec3 ir = 0.5 + 0.5 * cos(vec3(0.0, 2.1, 4.2) + n * 16.0 + f * 7.0);
	vec3 c = vec3(0.006, 0.0055, 0.005) * (sky_amb + sun_col * 0.3) + vec3(dot(sky_amb, vec3(0.3, 0.55, 0.15))) * (0.012 + 0.32 * f) * mix(vec3(1.0), ir, 0.18);
	ALBEDO = cecr(c); ALPHA = calp(a * mix(0.55, 0.93, smoothstep(0.86, 0.5, b)));
}
