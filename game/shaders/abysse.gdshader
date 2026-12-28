shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, world_vertex_coords;
#include "res://shaders/world.gdshaderinc"
// Eau trouble de la mer profonde, dessinée après le voile d'eau. genre 0 : neige marine autour de la caméra, 1 : panaches (INSTANCE_CUSTOM = phase, durée, taille, hauteur), 2 : rideaux des chutes (UV en mètres)
uniform int genre = 0;
uniform float clarte = 0.0125;
uniform float vitesse = 1.0;
varying vec4 co; varying vec2 k2; varying vec3 wp;
vec3 jour_a(float y) { float s = sun_col.g * max(sun_dir.y, 0.0) * 0.26 + sky_amb.g * 0.7 + 0.02 * night; return vec3(exp(y * 0.055), exp(y * 0.0125), exp(y * 0.0078)) * s; }
void vertex() {
	vec3 cam = INV_VIEW_MATRIX[3].xyz, rx = INV_VIEW_MATRIX[0].xyz, ry = INV_VIEW_MATRIX[1].xyz; vec4 c = INSTANCE_CUSTOM; wp = VERTEX; co = genre == 2 ? COLOR : vec4(1.0); k2 = vec2(0.0);
	if (genre == 0) {
		vec3 L = vec3(34.0, 22.0, 34.0), o = c.xyz * L + vec3(sin(wtime * 0.17 + c.w * 40.0) * 0.7, -wtime * (0.10 + 0.22 * c.w), cos(wtime * 0.13 + c.w * 60.0) * 0.7), q = cam + (fract((o - cam) / L) - 0.5) * L; float d = distance(q, cam), s = mix(0.008, 0.034, c.w * c.w * c.w) * (1.0 + d * 0.03);
		wp = q; co = vec4(jour_a(q.y) * vec3(0.55, 0.62, 0.60) + vec3(0.006, 0.011, 0.012), smoothstep(1.6, 4.5, d) * smoothstep(17.0, 9.0, d) * smoothstep(-0.3, -2.0, q.y) * 0.55); VERTEX = q + (rx * VERTEX.x + ry * VERTEX.y - (rx * MODEL_MATRIX[3].x + ry * MODEL_MATRIX[3].y)) * s;
	} else if (genre == 1) {
		vec3 o = MODEL_MATRIX[3].xyz, l = VERTEX - o; float k = fract(wtime / c.y + c.x), a = c.x * 91.0, h = c.w * (c.w > 0.0 ? pow(k, 0.75) : k); vec3 q = o + vec3(sin(a + k * 3.0) * k * c.z * 0.9 + k * k * abs(c.w) * 0.16, h, cos(a * 1.7 + k * 2.4) * k * c.z * 0.9); float s = c.z * (0.30 + 1.35 * k), an = a + k * (fract(a) - 0.5) * 3.0; vec2 r = vec2(l.x * cos(an) - l.y * sin(an), l.x * sin(an) + l.y * cos(an));
		k2 = vec2(k, fract(a * 0.37)); co = vec4(COLOR.rgb * (jour_a(q.y) + vec3(0.012, 0.020, 0.023)) + (c.w > 0.0 ? vec3(1.0, 0.30, 0.06) * exp(-k * 24.0) * 0.16 : vec3(0.0)), COLOR.a * smoothstep(0.0, 0.10, k) * pow(1.0 - k, 1.2)); VERTEX = q + (rx * r.x + ry * r.y) * s; wp = VERTEX;
	}
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0; float a = 1.0; vec3 c = co.rgb; float d = distance(wp, INV_VIEW_MATRIX[3].xyz);
	if (genre == 0) a = smoothstep(1.0, 0.25, dot(q, q));
	else if (genre == 1) { float n = texture(w_noise, UV * 0.55 + k2 * vec2(0.4, 7.0) + k2.y).r * 0.65 + texture(w_noise, UV * 1.3 - k2 * vec2(0.6, 3.0)).g * 0.35; a = smoothstep(1.0, 0.1, length(q) + (n - 0.5) * 1.5); c *= 0.65 + 0.8 * n; }
	else if (genre == 3) { // saumure : eau lourde et laiteuse qui ondule au fond de la mer
		vec2 p = wp.xz; float n = texture(w_noise, p / 37.0 + vec2(0.0021, 0.0013) * wtime).r * 0.6 + texture(w_noise, p.yx / 13.0 - vec2(0.0043, 0.0031) * wtime).g * 0.4, r = length(q), l = 1.0 - clamp(abs(n - 0.5) * 14.0, 0.0, 1.0); a = smoothstep(1.0, 0.90, r) * (0.80 + 0.2 * n); c = mix(vec3(0.010, 0.060, 0.066), vec3(0.075, 0.190, 0.185), smoothstep(0.10, 0.90, n)) * 0.75 + vec3(0.10, 0.30, 0.28) * l * l * 0.10 + vec3(0.10, 0.26, 0.24) * smoothstep(0.80, 0.97, r) * 0.6; }
	else { // courants de sable et d'eau dense : filets qui descendent, déchirés vers le bas
		float v = UV.y + 95.0 * textureLod(w_noise, vec2(UV.x / 83.0, 0.31), 0.0).r + 26.0 * textureLod(w_noise, vec2(UV.x / 19.0, 0.77), 0.0).g, v0 = UV.y, t = wtime * vitesse; float n1 = texture(w_noise, vec2(UV.x / 21.0, v / 150.0 - t * 0.050)).r, n2 = texture(w_noise, vec2(UV.x / 7.0 + 0.3, v / 74.0 - t * 0.093)).g, n3 = texture(w_noise, vec2(UV.x / 2.3 + 0.7, v / 31.0 - t * 0.21)).r; float n = n1 * 0.45 + n2 * 0.35 + n3 * 0.20;
		a = smoothstep(0.36 + 0.10 * smoothstep(20.0, 230.0, v0), 0.70, n) * smoothstep(-10.0, -2.0, v0) * smoothstep(252.0, 195.0, v0) * co.a * 0.80; c = mix(vec3(0.46, 0.50, 0.44), vec3(0.92, 0.94, 0.86), smoothstep(0.42, 0.68, n2 * 0.5 + n3 * 0.5)) * (jour_a(wp.y) * 1.5 + vec3(0.024, 0.040, 0.040) * (0.15 + 1.15 * n * n) * smoothstep(-20.0, -120.0, wp.y) + vec3(0.05, 0.19, 0.17) * pow(max(n3 * n2 * 3.4 - 0.70, 0.0), 2.0)); } // le plancton s’allume dans le courant
	a *= exp(-d * clarte * (genre == 2 ? 0.34 : 0.85)) * smoothstep(0.2, genre == 0 ? 0.6 : 5.0, d); ALBEDO = cecr(c); ALPHA = clamp(a, 0.0, 1.0);
#ifndef HQ
	ALPHA = calp(clamp(a, 0.001, 1.0));
#endif
}
