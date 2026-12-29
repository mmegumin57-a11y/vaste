shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, unshaded, skip_vertex_transform; // VERTEX est déjà en repère caméra : sans cela, la distance au sol est fausse
#include "res://shaders/world.gdshaderinc"
// Particules calculées par la carte graphique : naissance, vitesse et taille rangées dans la matrice de l'instance.
// type : 0 fumée, 1 poussière, 2 neige, 3 embrun, 4 écume à plat, 5 étincelle, 6 flamme, 7 confetti, 8 langue de feu
#ifdef HQ
uniform sampler2D prof : hint_depth_texture, filter_nearest, repeat_disable;
#endif
varying flat float y0; varying flat vec4 cu; varying flat vec4 ty; varying vec4 co; varying vec3 wp;
void vertex() {
	vec3 v = MODEL_MATRIX[0].xyz, s = MODEL_MATRIX[1].xyz, z = MODEL_MATRIX[2].xyz, o = MODEL_MATRIX[3].xyz; float age = wtime - INSTANCE_CUSTOM.x, k = age / INSTANCE_CUSTOM.y; ty = vec4(z.x, z.y, k, 0.0); cu = INSTANCE_CUSTOM; co = COLOR; int t = int(z.x + 0.5); vec2 q = UV * 2.0 - 1.0; y0 = o.y;
	if (k < 0.0 || k >= 1.0) { POSITION = vec4(0.0, 0.0, -9.0, 1.0); }
	else {
		float dr = z.z; vec3 p = o + v * (dr > 0.01 ? (1.0 - exp(-dr * age)) / dr : age) + vec3(0.0, s.z * age * ((t == 5 || t == 7) ? age * 0.5 : 1.0), 0.0); if (t < 4) p += vec3(wind.x, 0.0, wind.y) * wind.z * 0.9 * age * smoothstep(0.0, 0.6, k); float r = mix(s.x, s.y, t == 4 ? sqrt(k) : 1.0 - pow(1.0 - k, 2.2)); vec3 cx = INV_VIEW_MATRIX[0].xyz, cy = INV_VIEW_MATRIX[1].xyz;
		if (t == 4) { cx = vec3(1.0, 0.0, 0.0); cy = vec3(0.0, 0.0, 1.0); }
		if (t == 5) { vec3 d = v * exp(-dr * age) + vec3(0.0, s.z * age, 0.0); float l = length(d); vec3 dd = d / max(l, 0.01), c = normalize(p - cam_pos); vec3 n = normalize(cross(dd, c)); p += dd * q.y * min(0.02 + l * 0.014, 0.35) + n * q.x * s.x; }
		else if (t == 7) { float a = age * (4.0 + 6.0 * z.y) + z.y * 40.0; p += normalize(vec3(cos(a), 0.4 * sin(a * 1.3), sin(a))) * q.x * s.x + normalize(vec3(-sin(a) * 0.5, 1.0, cos(a * 0.7) * 0.5)) * q.y * s.x * 0.6; }
		else if (t == 8) { float w_ = 0.16 * sin(age * 11.0 + z.y * 40.0) * (0.5 - 0.5 * q.y); p += normalize(cross(vec3(0.0, 1.0, 0.0), normalize(cam_pos - p))) * (q.x * 0.95 + w_) * r - vec3(0.0, 1.0, 0.0) * q.y * r * 1.02; } // dressée, face à la caméra
		else { float a = z.y * TAU + (t == 4 ? 0.0 : (z.y - 0.5) * 1.6 * age); vec2 u = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * q; p += (cx * u.x + cy * u.y) * r; }
		wp = p; POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0); VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	}
}
void fragment() {
	int t = int(ty.x + 0.5); float k = ty.z; vec2 q = UV * 2.0 - 1.0; float r = length(q); vec3 L = sky_amb * 1.15 + sun_col * 0.30 * cloud_shadow(wp) * smoothstep(-0.05, 0.1, sun_dir.y) + lamp_light(wp, 1.0) * 0.6; vec3 c = co.rgb; float a;
	if (t < 4) {
		vec2 u = UV * 0.42 + vec2(ty.y * 7.3, ty.y * 3.1); float n = texture(w_noise, u + k * 0.05).r * 0.6 + texture(w_noise, u * 2.7 - k * 0.08).g * 0.4; a = smoothstep(1.0, 0.15, r + (n - 0.5) * (t == 3 ? 1.5 : 1.1) + k * 0.25) * smoothstep(1.0, 0.55, r); a *= t == 3 ? 0.75 : 1.0; // éteint avant le bord du carré, sinon on voit des triangles
		 a *= smoothstep(0.0, 0.05, k) * pow(1.0 - k, 1.3) * co.a;
		vec3 N = normalize(vec3(q.x + (n - 0.5), -q.y + (n - 0.5), 0.9)); vec3 ld = (VIEW_MATRIX * vec4(sun_dir, 0.0)).xyz; float w = clamp(dot(N, ld) * 0.55 + 0.5, 0.0, 1.0); c *= sky_amb * 1.05 + sun_col * 0.42 * w * cloud_shadow(wp) * smoothstep(-0.05, 0.1, sun_dir.y) + lamp_light(wp, 1.0) * 0.6;
	} else if (t == 4) { vec2 u = wp.xz * 0.23 + ty.y; float n = texture(w_noise, u).r * 0.55 + texture(w_noise, u * 3.1).g * 0.45; a = smoothstep(0.42 + k * 0.42, 0.75 + k * 0.30, n + 0.30 * (1.0 - r)) * smoothstep(1.0, 0.55, r) * (1.0 - k) * co.a; c *= L; }
	else if (t == 5) { a = smoothstep(1.0, 0.2, abs(q.x)) * smoothstep(1.0, 0.5, abs(q.y)) * (1.0 - k * k); c *= mix(9.0, 2.0, k); }
	else if (t == 6) { float n = texture(w_noise, UV * 0.5 + vec2(ty.y * 5.0, k * 0.4)).r; a = smoothstep(1.0, 0.1, r + n * 0.6) * smoothstep(1.0, 0.7, r) * (1.0 - k) * co.a; c = mix(c * 7.0, vec3(1.0, 0.25, 0.04) * 1.6, k); }
	else if (t == 8) { // pointe effilée, rongée par le haut
		float h = 0.5 - 0.5 * q.y, n = texture(w_noise, vec2(q.x * 0.22 + ty.y * 5.0, q.y * 0.17 + k * 0.55 + ty.y * 3.0)).r * 0.62 + texture(w_noise, vec2(q.x * 0.6 + ty.y, q.y * 0.45 + k * 1.3)).g * 0.38;
		float l = mix(0.92, 0.20, pow(h, 1.1)), e = abs(q.x + (n - 0.5) * 0.8 * h) / l + (n - 0.5) * 1.05 + k * 0.9 + h * 0.35, co_ = smoothstep(1.05, 0.25, e);
		a = co_ * smoothstep(1.0, 0.75, abs(q.y)) * smoothstep(0.0, 0.10, k) * (1.0 - k * k) * co.a; c = mix(vec3(0.85, 0.10, 0.012), vec3(1.0, 0.42, 0.07), smoothstep(0.25, 0.7, co_)); c = mix(c, vec3(1.0, 0.78, 0.36), smoothstep(0.75, 1.0, co_) * (1.0 - h) * (1.0 - k)) * mix(2.6, 1.1, k) * co.r; }
	else { a = 1.0 - smoothstep(0.85, 1.0, k); c *= L * (0.7 + 0.6 * float(FRONT_FACING)); }
	if (t == 2) a *= smoothstep(1.2, 6.5, -VERTEX.z); // la neige soulevée ne bouche pas la vue
#ifdef HQ
	if (t < 4 || t == 6 || t == 8) { float d = textureLod(prof, SCREEN_UV, 0.0).r; vec4 vp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0); a *= clamp((VERTEX.z - vp.z / vp.w) * 2.2, 0.0, 1.0); }
	if (t < 4) a *= smoothstep(0.4, 1.8, -VERTEX.z);
#else
	if (t < 4) a *= smoothstep(-0.22, 0.55, wp.y - y0) * smoothstep(0.4, 1.8, -VERTEX.z); // pas de profondeur lisible sur téléphone : fondu au ras du sol
#endif
	ALBEDO = cecr(c); ALPHA = calp(clamp(a, 0.0, 1.0));
}
