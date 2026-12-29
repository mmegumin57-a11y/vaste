shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, unshaded, skip_vertex_transform; // VERTEX est déjà en repère caméra : sans cela, la distance au sol est fausse
#include "res://shaders/world.gdshaderinc"
// Particules calculées par la carte graphique : naissance, vitesse et taille rangées dans la matrice de l'instance.
// type : 0 fumée, 1 poussière, 2 neige, 3 embrun, 4 écume à plat, 5 étincelle, 6 flamme, 7 confetti, 8 flamme dressée, 9 fumée éclairée par le feu
#ifdef HQ
uniform sampler2D prof : hint_depth_texture, filter_nearest, repeat_disable;
#endif
uniform sampler2D feuilles : source_color, filter_linear_mipmap, repeat_disable;
varying flat float y0; varying flat vec4 cu; varying flat vec4 ty; varying vec4 co; varying vec3 wp;
void vertex() {
	vec3 v = MODEL_MATRIX[0].xyz, s = MODEL_MATRIX[1].xyz, z = MODEL_MATRIX[2].xyz, o = MODEL_MATRIX[3].xyz; float age = wtime - INSTANCE_CUSTOM.x, k = age / INSTANCE_CUSTOM.y; ty = vec4(z.x, z.y, k, 0.0); cu = INSTANCE_CUSTOM; co = COLOR; int t = int(z.x + 0.5); if (t == 9) t = 0; vec2 q = UV * 2.0 - 1.0; y0 = o.y;
	if (k < 0.0 || k >= 1.0) { POSITION = vec4(0.0, 0.0, -9.0, 1.0); }
	else {
		float dr = z.z; vec3 p = o + v * (dr > 0.01 ? (1.0 - exp(-dr * age)) / dr : age) + vec3(0.0, s.z * age * ((t == 5 || t == 7) ? age * 0.5 : 1.0), 0.0); if (t < 4) p += vec3(wind.x, 0.0, wind.y) * wind.z * 0.9 * age * smoothstep(0.0, 0.6, k); float r = mix(s.x, s.y, t == 4 ? sqrt(k) : 1.0 - pow(1.0 - k, 2.2)); vec3 cx = INV_VIEW_MATRIX[0].xyz, cy = INV_VIEW_MATRIX[1].xyz;
		if (t == 4) { cx = vec3(1.0, 0.0, 0.0); cy = vec3(0.0, 0.0, 1.0); }
		if (t == 5) { vec3 d = v * exp(-dr * age) + vec3(0.0, s.z * age, 0.0); float l = length(d); vec3 dd = d / max(l, 0.01), c = normalize(p - cam_pos); vec3 n = normalize(cross(dd, c)); p += dd * q.y * min(0.02 + l * 0.014, 0.35) + n * q.x * s.x; }
		else if (t == 7) { float a = age * (4.0 + 6.0 * z.y) + z.y * 40.0; p += normalize(vec3(cos(a), 0.4 * sin(a * 1.3), sin(a))) * q.x * s.x + normalize(vec3(-sin(a) * 0.5, 1.0, cos(a * 0.7) * 0.5)) * q.y * s.x * 0.6; }
		else if (t == 8) { float w_ = 0.07 * sin(age * 5.0 + z.y * 40.0) * (0.5 - 0.5 * q.y); p += normalize(cross(vec3(0.0, 1.0, 0.0), normalize(cam_pos - p))) * (q.x * 0.62 + w_) * r - vec3(0.0, 1.0, 0.0) * q.y * r * 1.02; } // dressée, face à la caméra
		else { float a = z.y * TAU + (t == 4 ? 0.0 : (z.y - 0.5) * 1.6 * age); vec2 u = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * q; p += (cx * u.x + cy * u.y) * r; }
		wp = p; POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0); VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	}
}
void fragment() {
	int t = int(ty.x + 0.5); float lueur = 0.0; if (t == 9) { t = 0; lueur = 1.0; } float k = ty.z; vec2 q = UV * 2.0 - 1.0; float r = length(q); vec3 L = sky_amb * 1.15 + sun_col * 0.30 * cloud_shadow(wp) * smoothstep(-0.05, 0.1, sun_dir.y) + lamp_light(wp, 1.0) * 0.6; vec3 c = co.rgb; float a;
	if (t < 4) {
		vec2 u = UV * 0.42 + vec2(ty.y * 7.3, ty.y * 3.1); float n = texture(w_noise, u + k * 0.05).r * 0.6 + texture(w_noise, u * 2.7 - k * 0.08).g * 0.4; a = smoothstep(1.0, 0.15, r + (n - 0.5) * (t == 3 ? 1.5 : 1.1) + k * 0.25) * smoothstep(1.0, 0.55, r); a *= t == 3 ? 0.75 : 1.0; // éteint avant le bord du carré, sinon on voit des triangles
		 a *= smoothstep(0.0, 0.05, k) * pow(1.0 - k, 1.3) * co.a;
		vec3 N = normalize(vec3(q.x + (n - 0.5), -q.y + (n - 0.5), 0.9)); vec3 ld = (VIEW_MATRIX * vec4(sun_dir, 0.0)).xyz; float w = clamp(dot(N, ld) * 0.55 + 0.5, 0.0, 1.0); vec3 am = t == 0 ? mix(sky_amb, vec3(dot(sky_amb, vec3(0.30, 0.55, 0.15))), 0.85) : sky_amb; /* une fumée reste grise sous le ciel bleu */ c *= am * 1.05 + sun_col * 0.42 * w * cloud_shadow(wp) * smoothstep(-0.05, 0.1, sun_dir.y) + lamp_light(wp, 1.0) * 0.6;
		if (lueur > 0.5) c += vec3(1.0, 0.30, 0.055) * (0.02 + 0.30 * clamp(0.5 + q.y * 0.6 + (n - 0.5) * 1.6, 0.0, 1.0)) * pow(1.0 - k, 7.0) * smoothstep(1.0, 0.0, r * 0.7) * mix(0.45, 0.28, night);
	} else if (t == 4) { vec2 u = wp.xz * 0.23 + ty.y; float n = texture(w_noise, u).r * 0.55 + texture(w_noise, u * 3.1).g * 0.45; a = smoothstep(0.42 + k * 0.42, 0.75 + k * 0.30, n + 0.30 * (1.0 - r)) * smoothstep(1.0, 0.55, r) * (1.0 - k) * co.a; c *= L; }
	else if (t == 5) { a = smoothstep(1.0, 0.2, abs(q.x)) * smoothstep(1.0, 0.5, abs(q.y)) * (1.0 - k * k); c *= mix(9.0, 2.0, k); }
	else if (t == 6) { float n = texture(w_noise, UV * 0.5 + vec2(ty.y * 5.0, k * 0.4)).r; a = smoothstep(1.0, 0.1, r + n * 0.6) * smoothstep(1.0, 0.7, r) * (1.0 - k) * co.a; c = mix(c * 7.0, vec3(1.0, 0.25, 0.04) * 1.6, k); }
	else if (t == 8) { // vraies flammes filmées image par image (planche de 16 × 4), fondues d'une image à la suivante
		float f = fract(ty.y * 7.31 + k * cu.y * 0.55) * 64.0, f0 = floor(f); vec2 u = vec2(ty.y > 0.5 ? UV.x : 1.0 - UV.x, UV.y) * 0.98 + 0.01; vec4 g = vec4(mod(f0, 16.0), floor(f0 / 16.0), mod(f0 + 1.0, 16.0), floor(mod(f0 + 1.0, 64.0) / 16.0)); vec2 e = vec2(0.0625, 0.25);
		vec3 m = mix(clin(texture(feuilles, (u + g.xy) * e).rgb), clin(texture(feuilles, (u + g.zw) * e).rgb), f - f0); float h = max(m.r, 0.0001); a = smoothstep(0.02, 0.75, h) * smoothstep(0.0, 0.16, k) * smoothstep(1.0, 0.70, k) * smoothstep(0.0, 0.12, 1.0 - UV.y) * smoothstep(0.0, 0.10, UV.y) * smoothstep(1.0, 0.70, abs(q.x)) * co.a;
		c = m / h * mix(0.50, 1.9, smoothstep(0.05, 0.95, h)) * vec3(1.0, 0.76, 0.55) * co.r * mix(1.0, 0.36, night); }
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
