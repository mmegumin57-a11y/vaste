shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, unshaded;
#include "res://shaders/world.gdshaderinc"
// Tache d'huile : film noir et lisse qui renvoie le ciel, les nuages et le soleil ; bord net et bombé, irisé là où le film est mince.
varying flat vec4 cu; varying vec3 wp; varying vec3 wn; varying vec3 tx; varying vec3 tz;
void vertex() { cu = INSTANCE_CUSTOM; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; tx = normalize(MODEL_MATRIX[0].xyz); wn = normalize(MODEL_MATRIX[1].xyz); tz = normalize(MODEL_MATRIX[2].xyz); float k = (wtime - cu.x) / cu.y; vec4 v = VIEW_MATRIX * vec4(wp, 1.0); v.xyz *= 0.9972; VERTEX = v.xyz; POSITION = PROJECTION_MATRIX * v; if (k < 0.0 || k >= 1.0 || cu.x <= 0.0) POSITION = vec4(0.0, 0.0, -9.0, 1.0); }
void fragment() {
	float k = (wtime - cu.x) / cu.y; vec2 q = UV * 2.0 - 1.0; float r = length(q), n = texture(w_noise, q * 0.16 + cu.z).r * 0.65 + texture(w_noise, q * 0.55 + cu.z * 1.7).g * 0.35;
	float b = r * 1.34 + (n - 0.5) * 0.95, ep = 1.0 - smoothstep(0.55, 0.84, b); // ep : épaisseur, 0 au bord, 1 au milieu
	float a = smoothstep(0.86, 0.81, b) * smoothstep(1.0, 0.94, r) * (1.0 - smoothstep(0.75, 1.0, k)) * smoothstep(120.0, 70.0, length(wp - cam_pos));
	vec2 g = vec2(texture(w_noise, wp.xz * 0.21).r, texture(w_noise, wp.zx * 0.23 + 0.4).g) - 0.5; float bord = ep * (1.0 - ep) * 4.0;
	vec3 N = normalize(wn + (tx * q.x + tz * q.y) / max(r, 0.05) * bord * 0.22 + vec3(g.x, 0.0, g.y) * 0.05), d = normalize(cam_pos - wp), R = reflect(-d, N); R.y = max(R.y, 0.03);
	float F = 0.045 + 0.955 * pow(1.0 - clamp(dot(d, N), 0.0, 1.0), 5.0), cl = smoothstep(0.42, 0.75, cloud_cov(wp.xz + R.xz / max(R.y, 0.10) * 1900.0 - cloud.xy));
	vec3 ciel = sky_amb * mix(1.5, 0.8, pow(R.y, 0.45)); ciel = mix(ciel, vec3(dot(sky_amb, vec3(0.333))) * 0.9 + sun_col * 0.16, cl * 0.75); // horizon clair, nuages
	ciel = mix(ciel, vec3(dot(ciel, vec3(0.30, 0.50, 0.20))), 0.55);
	float so = max(dot(R, sun_dir), 0.0); vec3 sp = sun_col * (pow(so, 900.0) * 26.0 + pow(so, 60.0) * 0.55) * cloud_shadow(wp) * smoothstep(-0.02, 0.06, sun_dir.y);
	vec3 ir = 0.5 + 0.5 * cos(vec3(0.0, 2.1, 4.2) + ep * 9.0 + n * 7.0); float ef = mix(0.30, 0.05, smoothstep(0.0, 0.55, ep));
	vec3 c = vec3(0.0045, 0.0038, 0.0030) * (sky_amb + sun_col * 0.3) + (ciel * mix(vec3(1.0), ir * 1.4, ef) + sp) * F * 0.62 + lamp_light(wp, 1.0) * 0.05;
	ALBEDO = cecr(c); ALPHA = calp(a * mix(0.72, 0.965, ep));
}
