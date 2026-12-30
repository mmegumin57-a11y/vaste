shader_type spatial;
render_mode cull_disabled, diffuse_burley, world_vertex_coords;
#include "res://shaders/world.gdshaderinc"
// L'Arbre-Soleil : écorce triplanaire dorée, feuillage translucide, lueur nocturne.
uniform sampler2D leaf_a : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2DArray bark_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray bark_n : filter_linear_mipmap, repeat_enable;
varying float ao_l; // ombre douce, pour light()
#define AOL ao_l
varying float csh; varying vec3 wp; varying float br;
void vertex() {
	wp = VERTEX; csh = cloud_shadow(wp); br = COLOR.g;
#ifdef ROSE
	float h = clamp((wp.y - 60.0) / 55.0, 0.0, 0.45), am = 0.10;
#else
	float h = clamp((wp.y - 760.0) / 600.0, 0.0, 1.0), am = 0.55;
#endif
	float g = textureLod(w_noise, wp.xz / 420.0 - wind.xy * wtime * 0.010, 0.0).r; VERTEX.xz += wind.xy * wind.z * h * h * (1.2 + 3.0 * g) * (0.7 + 0.3 * sin(wtime * 0.6 + wp.x * 0.02));
	if (UV.y < 50.0) VERTEX += vec3(sin(wtime * 1.1 + br * 40.0), sin(wtime * 1.4 + br * 70.0) * 0.6, cos(wtime * 0.9 + br * 55.0)) * am * wind.z;
}
void fragment() {
	vec3 al; float ro, tr = 0.0, ao = COLOR.r, up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y; vec3 n = NORMAL; float gl = max(smoothstep(0.0, 0.40, night), 0.55 * smoothstep(0.34, 0.04, sun_dir.y)), day = smoothstep(-0.05, 0.25, sun_dir.y) * (1.0 - night); vec3 em = vec3(0.0);
	if (UV.y > 50.0) {
		float sev = 1.0; vec2 uv = UV - vec2(0.0, 100.0);
#ifdef ROSE
		uv *= 0.32;
#endif
		vec2 us = vec2(UV.x * 0.55 + 0.13, UV.y * 0.045); vec3 wn = abs((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
#ifndef ROSE
		if (wp.y < 497.0) { vec2 c = wp.xz - vec2(760.0, -2080.0); float r = length(c), t = atan(c.y, c.x) * r; uv = vec2((wn.y > 0.62 ? t : wp.y) / 5.2, r / 7.5); us = vec2(uv.x * 0.35, uv.y * 0.16) + 0.21; sev = 0.10; } // racines vues de près, dans la crypte : écorce à taille réelle, dans le sens de la racine
#endif
		vec3 u = vec3(uv, 0.0); vec4 b = clin4(texture(bark_a, u)) * 0.62 + clin4(texture(bark_a, vec3(u.xy * 3.7, 0.0))) * 0.42, k = texture(bark_n, u), k2 = texture(bark_n, vec3(u.xy * 3.7, 0.0)); al = b.rgb * vec3(2.25, 1.66, 0.92); ro = 0.82; ao = k.a * mix(0.55, 1.0, smoothstep(480.0, 520.0, wp.y));
#ifdef ROSE
		al = b.rgb * vec3(0.80, 0.66, 0.62); ao = k.a * mix(0.6, 1.0, smoothstep(33.0, 40.0, wp.y)); sev = 0.0; // écorce sombre de cerisier
#endif
		 vec3 t = normalize(cross(vec3(0.0, 1.0, 0.0), n) + 0.0001), bi = cross(n, t); if (!FRONT_FACING) n = -n; n = normalize(n + (t * (k.r * 2.0 - 1.0) + bi * (k.g * 2.0 - 1.0)) * 1.2 + (t * (k2.r * 2.0 - 1.0) + bi * (k2.g * 2.0 - 1.0)) * 0.5);
		float seve = 1.0 - smoothstep(0.0, 0.055, abs(texture(w_noise, us).r - 0.5)); em = vec3(1.0, 0.56, 0.14) * seve * sev * (0.5 + 0.5 * sin(wp.y * 0.045 - wtime * 0.8)) * (0.24 + 1.4 * gl) * smoothstep(1150.0, 560.0, wp.y);
	} else {
		vec4 a = clin4(texture(leaf_a, UV)); float mip = NIVMIP(leaf_a, UV), fa = abs(dot(normalize(cross(dFdx(VERTEX), dFdy(VERTEX))), VIEW)); ALPHA = a.a * (1.0 + mip * 0.10) * smoothstep(0.06, 0.40, fa); ALPHA_SCISSOR_THRESHOLD = leaf_cut(FRAGCOORD.xy, mip); al = a.rgb * mix(vec3(1.0, 0.93, 0.80), vec3(1.0, 1.02, 1.0), br); ro = 0.6; tr = 0.85; al *= mix(vec3(1.0, 0.76, 0.42), vec3(1.05, 1.0, 0.90), ao); em = al * vec3(1.0, 0.76, 0.34) * (0.55 * day + 2.10 * gl) * (0.35 + 0.65 * ao);
#ifdef ROSE
		al = fleurs(a.rgb * 0.62, br) * mix(0.62, 1.06, ao); em = al * vec3(1.0, 0.62, 0.66) * (0.10 * day + 0.30 * gl) * (0.4 + 0.6 * ao);
#endif
	}
	ALBEDO = cecr(al * mix(0.55, 1.0, ao)); EMISSION = cecr(em + al * lamp_light(wp, 0.7)); NORMAL = n; ROUGHNESS = ro; SPECULAR = 0.12; AO = ao; ao_l = AO; AO_LIGHT_AFFECT = 0.5; BACKLIGHT = vec3(0.0, tr, csh);
}
void light() {
	float nl = dot(NORMAL, LIGHT), at = ATTENUATION, tr = BACKLIGHT.g; float w = clamp(nl * 0.62 + 0.38, 0.0, 1.0); float dif = tr > 0.01 ? w * w * 1.15 : max(nl, 0.0); float bk = tr * pow(clamp(dot(-LIGHT, VIEW) * 0.5 + 0.5, 0.0, 1.0), 3.0) * clamp(0.7 - nl * 0.6, 0.0, 1.0); vec3 e = LIGHT_COLOR / PI * at * (LIGHT_IS_DIRECTIONAL ? BACKLIGHT.b : 1.0);
	
#ifdef ROSE
	vec3 di = e * dif + e * bk * vec3(1.35, 0.95, 1.0);
#else
	vec3 di = e * dif + e * bk * vec3(1.9, 1.25, 0.36) * 1.5;
#endif
	 vec3 h = normalize(LIGHT + VIEW); vec3 sp = e * max(nl, 0.0) * pow(max(dot(NORMAL, h), 0.0), 18.0) * 0.08; ECLAIRE(di, sp)
}
