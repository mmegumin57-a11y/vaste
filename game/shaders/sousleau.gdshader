shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
#include "res://shaders/world.gdshaderinc"
// Eau vue de l'intérieur : la visibilité tombe avec la distance, la lumière avec la profondeur, et les vagues projettent des faisceaux.
uniform highp sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform float niveau = 0.0;
uniform float clarte = 0.034;
uniform float chute = 0.085; // perte de lumière par mètre de profondeur
uniform vec3 haut = vec3(0.016, 0.205, 0.300);
uniform vec3 bas = vec3(0.002, 0.040, 0.100);
void vertex() { POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0); }
#ifdef HQ
const int NB = 12;
#else
const int NB = 5;
#endif
void fragment() {
	float z = textureLod(depth_tex, SCREEN_UV, 0.0).r;
#ifdef HQ
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
#else
	vec4 v = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, z) * 2.0 - 1.0, 1.0);
#endif
	vec3 o = INV_VIEW_MATRIX[3].xyz, q = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).xyz, d = q - o; float tm = length(d); d /= max(tm, 0.001); if (!(tm < 600.0)) tm = 600.0;
	float pr = min(o.y - niveau, 0.0); if (d.y > 0.001) tm = min(tm, -pr / d.y);
	float T = exp(-tm * clarte), jour = sun_col.g * max(sun_dir.y, 0.0) * cloud_shadow(vec3(o.x, niveau, o.z)) * 0.34 + sky_amb.g * 0.95 + 0.010 * night;
	vec3 s = normalize(vec3(sun_dir.x * 0.75, sqrt(max(1.0 - 0.5625 * (1.0 - sun_dir.y * sun_dir.y), 0.1)), sun_dir.z * 0.75)); float mu = max(dot(d, s), 0.0), yv = pr + d.y * min(tm, 26.0) * 0.6, k = clamp(exp(yv * chute), 0.0, 1.0);
	vec3 c = mix(bas, haut, k) * (0.55 + 0.75 * k) * (0.80 + 0.55 * max(d.y, 0.0) + 1.3 * pow(mu, 7.0)) * jour * (0.055 + 0.945 * exp(min(pr + 60.0, 0.0) * 0.0165));
	float len = min(tm, 46.0), f = 0.0;
#ifdef HQ
	float j = fract(ign(FRAGCOORD.xy) + jit * 0.618), flou = 1.0;
#else
	float j = 0.5, flou = 2.8;
#endif
	 for (int i = 0; i < NB; i++) { float t = len * (float(i) + j) / float(NB); vec3 p = o + d * t; float h = niveau - p.y; vec2 u = (p.xz + s.xz / s.y * h) / 58.0; float n = textureLod(w_noise, u + vec2(0.0016, 0.0011) * wtime, flou).r * 0.6 + textureLod(w_noise, u.yx * 2.3 - vec2(0.0031, 0.0022) * wtime, flou).g * 0.4; f += smoothstep(0.535, 0.64, n) * exp(-t * clarte * 0.9 - max(h, 0.0) * 0.075); }
	f *= len / float(NB) * 0.052; vec3 L = c * (1.0 - T) + mix(haut, vec3(0.30, 0.62, 0.66), 0.55) * f * (0.50 + 2.6 * pow(mu, 5.0)) * jour * smoothstep(0.02, 0.3, sun_dir.y); L += lamp_light(o + d * min(tm, 12.0), 1.0) * 0.02;
#ifdef HQ
	ALBEDO = L; ALPHA = 1.0 - T;
#else
	float al = clamp(1.0 - T, 0.001, 1.0), a2 = calp(al); ALBEDO = cecr(L / max(al, 0.02) * pow(a2, 2.2)); ALPHA = a2;
#endif
}
