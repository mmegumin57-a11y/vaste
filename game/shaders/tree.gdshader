shader_type spatial;
render_mode cull_disabled, diffuse_burley, world_vertex_coords;
#include "res://shaders/world.gdshaderinc"
#define MONT_CSH
#include "res://shaders/monts.gdshaderinc"
#ifdef HQ
const float OMB_A = 58.0; // au-delà, l'ombre d'un arbre vient de sa version plate
#else
const float OMB_A = 32.0;
#endif
// Arbres : écorce (uv.y > 50) et feuillage dans la même surface, fondu de niveau de détail par arbre.
uniform sampler2D leaf_a : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D leaf_n : filter_linear_mipmap, repeat_disable;
uniform sampler2DArray bark_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray bark_n : filter_linear_mipmap, repeat_enable;
uniform vec4 lod = vec4(-10.0, -5.0, 80.0, 92.0); // apparition a→b, disparition c→d
uniform float bark_id = 0.0;
uniform vec3 tint_a = vec3(1.0);
uniform vec3 tint_b = vec3(1.0);
uniform float snowy = 0.0;
uniform float sway = 1.0; uniform float frem = 1.0; // balancement du tronc, frémissement des feuilles : propres à chaque espèce (VENT dans veg.gd)
uniform float bake = 0.0;
varying float ao_l; // ombre douce, pour light()
#define AOL ao_l
varying float fade;
varying vec3 tint;
varying float csh;
varying float snw;
uniform float caduc = 0.0; // perd ses feuilles : roux en automne, clairsemé en hiver
varying vec2 sz;
uniform float cerisier = 0.0; // érables du Val des Pétales : des cerisiers en fleurs
varying vec2 rose;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; float d = distance(cam_pos, o); bool sh = PROJECTION_MATRIX[3][3] > 0.5; { float fi = sh ? 0.0 : 1.0 - clamp((d - lod.x) / (lod.y - lod.x), 0.0, 1.0), fo = clamp((d - (sh ? OMB_A : lod.z)) / (sh ? 8.0 : lod.w - lod.z), 0.0, 1.0); fade = bake > 0.0 ? 0.0 : fi > fo ? -fi : fo; }
#ifndef HQ
	fade = fade > 0.5 ? 1.0 : fade < -0.5 ? -1.0 : 0.0; // téléphone : passage net, sans pointillés
#endif
	if (abs(fade) >= 0.999) VERTEX = vec3(0.0, -9000.0, 0.0);
	else {
		vec2 w = wind.xy * wind.z; float ph = dot(o.xz, vec2(0.071, 0.053)), gust = 0.45 + 1.1 * textureLod(w_noise, o.xz / 310.0 - wind.xy * wtime * 0.018, 0.0).r; float bend = COLOR.b * sway * gust; float s = sin(wtime * 1.25 + ph) * 0.35 + 0.65;
		VERTEX.xz += w * bend * s * 0.55;
#ifndef OMBRE
		float fl = COLOR.g * frem * gust * wind.z * smoothstep(140.0, 40.0, d); VERTEX += (vec3(sin(wtime * 5.1 + COLOR.a * 17.0 + VERTEX.x * 1.3), sin(wtime * 6.3 + COLOR.a * 29.0 + VERTEX.z * 1.7) * 0.7, cos(wtime * 4.7 + COLOR.a * 23.0 + VERTEX.y)) * 0.065) * fl;
#endif
	}
#ifndef OMBRE
	float r = fract(sin(dot(floor(o.xz), vec2(12.9898, 78.233))) * 43758.5453); tint = mix(tint_a, tint_b, r) * (0.86 + 0.28 * fract(r * 57.0)) * mix(vec3(1.0), reg_sol(o.xz).rgb, 0.7); csh = cloud_shadow(o) * OMBRE_MONT(o); snw = snowy * smoothstep(250.0, 390.0, o.y); rose = vec2(cerisier > 0.5 ? val_rose(o.xz) : 0.0, r); sz = vec2(0.0); if (saison.x + saison.y + saison.z > 0.01) { vec3 sa = sais(o.xz); sz = vec2(max(sa.y, sa.x * 0.6), sa.x) * caduc; snw = max(snw, sa.x * 0.85); rose.x = max(rose.x, caduc * sa.z * step(0.74, r) * 0.92); } if (bake > 0.0) { tint = vec3(1.0); snw = 0.0; sz = vec2(0.0); rose.x = 0.0; }
#endif
}
#ifdef OMBRE
void fragment() { // passe d'ombre : la découpe seule
#ifdef HQ
	if (abs(fade) > 0.001) { float q = ign(FRAGCOORD.xy); if (fade > 0.0 ? q < fade : 1.0 - q < -fade) discard; }
#endif
	if (UV.y < 50.0 && texture(leaf_a, UV).a < 0.42) discard;
}
#else
void fragment() {
	if (bake <= 0.0 && PROJECTION_MATRIX[3][3] < 0.5) { float pc = smoothstep(1.2, 4.2, -VERTEX.z); if (pc < 0.999 && ign(FRAGCOORD.xy + jit + 7.3) >= pc) discard; } // feuillage collé à la caméra : s’efface
#ifdef HQ
	if (abs(fade) > 0.001) { float q = ign(FRAGCOORD.xy + jit); if (fade > 0.0 ? q < fade : 1.0 - q < -fade) discard; }
#endif
	vec3 al; float ro, tr = 0.0, ao = COLOR.r; vec3 n = NORMAL; float up = (INV_VIEW_MATRIX * vec4(n, 0.0)).y;
	if (UV.y > 250.0) { float c = cos(UV.x / 1.91 * 12.0) * 0.5 + 0.5; al = mix(vec3(0.050, 0.075, 0.032), vec3(0.150, 0.180, 0.095), c) * (0.8 + 0.4 * texture(w_noise, UV * vec2(0.4, 0.9)).r); al += vec3(0.30, 0.27, 0.18) * smoothstep(0.90, 0.98, c) * step(0.72, fract(UV.y * 9.0)); ro = 0.8; ao = mix(0.5, 1.0, c); if (!FRONT_FACING) n = -n; }
	else if (UV.y > 50.0) {
		vec3 u = vec3(UV - vec2(0.0, 100.0), bark_id); vec4 b = clin4(texture(bark_a, u)), k = texture(bark_n, u); al = mix(b.rgb, vec3(0.105, 0.085, 0.066), bark_id == 2.0 ? 0.0 : 0.42); ro = k.b; ao *= k.a;
		vec3 t = normalize(cross(vec3(0.0, 1.0, 0.0), n) + 0.0001), bi = cross(n, t); if (!FRONT_FACING) n = -n; n = normalize(n + (t * (k.r * 2.0 - 1.0) + bi * (k.g * 2.0 - 1.0)) * 0.8); al = mix(al, vec3(0.75, 0.80, 0.87), snw * smoothstep(0.35, 0.75, up));
	} else {
		vec4 a = clin4(texture(leaf_a, UV)); float mip = NIVMIP(leaf_a, UV); float fa = abs(dot(normalize(cross(dFdx(VERTEX), dFdy(VERTEX))), VIEW)); float op = a.a * (1.0 + mip * 0.10) * (bake > 0.0 ? 1.0 : smoothstep(0.05, 0.34, fa));
#ifdef HQ
		ALPHA = op; ALPHA_SCISSOR_THRESHOLD = leaf_cut(FRAGCOORD.xy, mip);
#else
		if (op < 0.40) discard; // téléphone : tri avant tout le reste du calcul
#endif
		vec4 k = texture(leaf_n, UV);
		if (COLOR.a < sz.y * 0.74) discard; al = a.rgb * tint * (0.88 + 0.24 * COLOR.a); if (sz.x > 0.01) al = mix(al, roux(a.rgb, fract(rose.y + COLOR.a * 0.22)) * mix(vec3(1.0), vec3(0.42, 0.50, 0.90), sz.y), max(sz.x, sz.y)); if (rose.x > 0.0) al = mix(al, fleurs(a.rgb, rose.y), rose.x); ro = 0.62; tr = k.b * 0.9; ao *= mix(0.62, 1.0, k.a); if (!FRONT_FACING && dot(n, VIEW) < 0.0) n = n; vec3 dn = vec3(k.rg * 2.0 - 1.0, 0.0); n = normalize(n + dn * 0.55); if (snw > 0.0) { float upn = (INV_VIEW_MATRIX * vec4(n, 0.0)).y; al = mix(al, vec3(0.74, 0.79, 0.87), snw * smoothstep(0.62, 0.95, upn * 0.55 + k.a * 0.42 + (texture(w_noise, UV * 9.0).a - 0.5) * 0.35) * 0.85); }
	}
	ALBEDO = cecr(al * mix(0.72, 1.0, ao) * mix(1.0, 0.72, wet)); EMISSION = cecr(al * lamp_light((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, 0.7) * (0.16 + 0.44 * ao * ao)); NORMAL = n; ROUGHNESS = mix(ro, 0.35, wet * 0.6); SPECULAR = UV.y > 50.0 ? 0.2 : 0.10; AO = ao; ao_l = AO; AO_LIGHT_AFFECT = 0.55; BACKLIGHT = vec3(rose.x, tr, csh); // r : fleurs, la lumière qui les traverse est rosée
	if (bake > 0.0) { ALBEDO = cecr(vec3(0.0)); EMISSION = cecr(bake > 1.5 ? (mat3(INV_VIEW_MATRIX) * n) * 0.5 + 0.5 : al * mix(0.60, 1.0, ao)); }
}
#include "res://shaders/foliage_light.gdshaderinc"
#endif
