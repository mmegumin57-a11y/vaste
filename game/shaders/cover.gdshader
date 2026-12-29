shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
#include "res://shaders/world.gdshaderinc"
#define MONT_CSH
#include "res://shaders/monts.gdshaderinc"
// Couvert végétal placé par le GPU : chaque instance lit la carte et décide de sa présence, sa taille et sa teinte.
uniform sampler2DArray g_alb : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D splat0 : filter_linear, repeat_disable;
uniform sampler2D splat1 : filter_linear, repeat_disable;
uniform sampler2D leaf_a : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D leaf_n : filter_linear_mipmap, repeat_disable;
#ifdef GENRE
const int kind = GENRE;
#else
uniform int kind = 0;
#endif
// 0 herbe, 1 fleurs, 2 buissons, 3 fougères, 4 bananiers, 5 broussaille, 6 cailloux, 7 oyats des dunes et roseaux du lac
uniform vec4 range = vec4(0.0, 0.0, 40.0, 52.0);
uniform vec2 size = vec2(0.8, 1.3);
uniform float ecart = 1.0;
uniform float dens = 1.0;
uniform float total = 1000.0; // nombre d'instances : l'ordre sert de tirage, les dernières ne sont dessinées que là où c'est dense
varying float ao_l; // ombre douce, pour light()
#define AOL ao_l
varying vec3 col0; varying vec3 col1; varying float csh; varying float fade; varying float occ; varying float ros;
vec2 h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yzx + 33.33); return fract((q.xx + q.yz) * q.zy); }
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz, l = VERTEX - o; vec2 r = h2(o.xz + float(kind) * 17.3), r2 = h2(o.zx * 1.7 + 9.1); vec2 p = o.xz + (r - 0.5) * ecart; vec2 uv = w_uv(p, 3072.0); vec4 s0 = textureLod(splat0, uv, 0.0), s1 = textureLod(splat1, uv, 0.0), so = textureLod(w_soil, uv, 0.0), rd = textureLod(w_road, uv, 0.0); float n1 = textureLod(w_noise, p / 57.0, 0.0).r, n2 = textureLod(w_noise, p / 170.0 + 0.4, 0.0).g, n3 = textureLod(w_noise, p / 14.0, 0.0).g;
	vec4 rg = reg_sol(p); float du = rg.a > 0.02 ? dune(rg.a, vec3(n2, n1, n3)) * s0.r : 0.0; s0.r -= du; s0.a += du;
	float m = 0.0, tall = 1.0; vec3 tn = w_nrm(p); float fl = smoothstep(0.62, 0.80, tn.y) * so.b, rk = smoothstep(0.72, 0.6, tn.y);
	if (kind == 0) { m = s0.r * 1.15 + s0.g * 0.85 + s0.b * 0.9 + s0.a * 0.05 + s1.g * 0.0 + s1.b * 0.12 + s1.r * 0.015; m = m * fl * smoothstep(0.18, 0.40, n3 + 0.16); m += du * 0.22 * fl; tall = mix(0.55, 1.35 + rg.a * 0.35, smoothstep(0.34, 0.66, n2)) * mix(1.0, 1.18, s0.g) * mix(1.0, 0.7, s1.g); }
	else if (kind == 1) { m = (s0.r * 1.0 + s0.g * 0.35) * fl * smoothstep(0.56, 0.70, n1) * smoothstep(0.42, 0.55, n2 + 0.08); }
	else if (kind == 2) { m = (s0.r * 0.34 + s0.g * 0.42 + s0.b * 0.55 + s0.a * 0.10 + s1.b * 0.05) * fl * smoothstep(0.46, 0.68, n1); }
	else if (kind == 3) { m = (s0.b * 1.0 + s0.g * 0.28) * fl * smoothstep(0.34, 0.55, n3); }
	else if (kind == 4) { m = s0.b * 0.8 * fl * smoothstep(0.44, 0.60, n1); }
	else if (kind == 5) { m = (s1.r * 0.42 + s1.a * 0.16 + s0.a * 0.14 + s1.b * 0.10) * fl * smoothstep(0.42, 0.66, n1); }
	else if (kind == 7) { float hy = wh(p); m = rg.a * (s0.r + s0.a) * smoothstep(0.66, 0.84, tn.y) * smoothstep(0.42, 0.66, n1) * 0.8 * smoothstep(1.2, 2.2, hy); if (rg.a < 0.05) { float ri = smoothstep(25.35, 25.75, hy) * smoothstep(27.1, 26.4, hy) * smoothstep(0.40, 0.52, n1); m = max(m, ri); tall = mix(1.0, 1.7, ri); l.xz *= mix(1.0, 0.62, ri); } }
	else { m = (s1.b * 0.9 + s1.r * 0.18 + s1.a * 0.7 + s0.a * 0.08 + s1.g * 0.05 + 0.03) * smoothstep(0.62, 0.76, tn.y) * smoothstep(0.35, 0.6, n3); }
	if (wh(p) < -0.4 && (kind != 6 || wh(p) < -60.0)) m = 0.0; // rien de terrestre au fond de la mer
	vec3 sa = sais(p); if (kind != 6) m *= 1.0 - sa.x * (kind == 0 ? 0.55 : kind == 1 ? 1.0 : 0.3); if (kind == 1) m *= 1.0 + 1.6 * sa.z - 0.7 * sa.y;
	r2.x = (float(INSTANCE_ID) + 0.5) / total; if (kind != 0 && kind != 6 && m < 0.05) m = 0.0; m *= dens * smoothstep(0.02, 0.05, rd.r - 0.33) * (kind == 7 && rg.a < 0.05 ? 1.0 : step(0.035, so.b)); float y = wh(p), d = distance(cam_pos, vec3(p.x, y, p.y)); fade = max(clamp((d - range.z) / (range.w - range.z), 0.0, 1.0), 1.0 - clamp((d - range.x) / max(range.y - range.x, 0.01), 0.0, 1.0)); if (range.y < 0.01) fade = clamp((d - range.z) / (range.w - range.z), 0.0, 1.0);
	m = min(m, 1.0) * (range.w > 60.0 ? 1.0 - 0.5 * smoothstep(0.52, 0.72, d / range.w) : 1.0); if (r2.x > m || fade >= 0.999) { VERTEX = vec3(0.0, -9000.0, 0.0); }
	else {
		float sc = mix(size.x, size.y, r2.y) * tall, a = r.x * 6.2832, c = cos(a), s = sin(a); float g = 1.0 - (kind == 0 ? fade * fade : fade); vec3 v = vec3(l.x * c - l.z * s, l.y, l.x * s + l.z * c) * sc; v.y *= g; if (kind == 6) v.xz *= g; vec3 nn = NORMAL; nn = vec3(nn.x * c - nn.z * s, nn.y, nn.x * s + nn.z * c);
		float ht = kind == 0 ? COLOR.r : clamp(l.y, 0.0, 1.2); vec2 w = wind.xy; float gu = textureLod(w_noise, p / 95.0 - w * wtime * 0.055, 0.0).r, g2 = textureLod(w_noise, p / 21.0 - w * wtime * 0.16, 0.0).g; float be = wind.z * (0.10 + 1.15 * smoothstep(0.35, 0.75, gu) + 0.45 * (g2 - 0.4)) * ht * ht * (kind == 6 ? 0.0 : kind == 0 ? 0.42 : 0.16); v.xz += (w * be + vec2(sin(wtime * 3.1 + r.x * 40.0), cos(wtime * 2.7 + r.y * 40.0)) * 0.03 * ht * wind.z) * sc; v.y -= be * be * 0.35 * sc;
		float sy = -(tn.x * v.x + tn.z * v.z) / max(tn.y, 0.3); VERTEX = vec3(p.x + v.x, y + v.y + sy - (kind == 6 ? 0.03 : 0.02), p.y + v.z);
		int id = s0.g > 0.4 ? 2 : s0.b > 0.4 ? 3 : 0; vec3 gc = clin4(textureLod(g_alb, vec3(p / 2.4, float(id)), 5.0)).rgb; vec3 gr = clin4(textureLod(g_alb, vec3(p / 2.4, s0.g > 0.4 ? 1.0 : float(id)), 6.0)).rgb;
		if (kind == 0) { vec3 ba = s0.g > 0.4 ? vec3(0.155, 0.115, 0.042) : gr; if (s0.a + s1.r > 0.5) ba = vec3(0.26, 0.22, 0.12); if (s1.b > 0.6) ba = vec3(0.10, 0.10, 0.045); ba *= 0.80 + 0.45 * n1; col0 = mix(gc, ba, 0.5) * 0.55; col1 = mix(ba * vec3(1.75, 1.72, 1.45), vec3(0.30, 0.27, 0.13), smoothstep(0.55, 0.9, r2.y * 0.6 + n1 * 0.5) * 0.55); nn = normalize(mix(nn, tn, 0.72)); col0 *= rg.rgb; col1 *= rg.rgb; }
		else { vec3 t = kind == 2 ? (s0.g > 0.4 ? mix(vec3(1.35, 0.92, 0.45), vec3(1.0, 1.0, 0.75), r.y) : mix(vec3(0.85, 0.95, 0.8), vec3(1.15, 1.08, 0.85), r.y)) : mix(vec3(0.86, 0.92, 0.84), vec3(1.14, 1.10, 0.96), r.y); t *= mix(vec3(1.0), rg.rgb, 0.8); if (kind == 7) t = mix(vec3(1.35, 1.20, 1.00), vec3(1.95, 1.66, 1.20), r.y) * (rg.a < 0.05 ? vec3(0.52, 0.66, 0.62) : vec3(1.0)); col0 = t; col1 = kind == 6 ? clin4(textureLod(g_alb, vec3(p, s1.r > 0.4 ? 10.0 : s1.a > 0.4 ? 12.0 : 9.0), 5.0)).rgb : t; }
		if (kind < 6 && kind != 1 && kind != 4) { vec3 au = vec3(1.42, 0.95, 0.52); col0 *= mix(vec3(1.0), au, sa.y * 0.8); col1 *= mix(vec3(1.0), au, sa.y * 0.8); col0 *= mix(vec3(1.0), vec3(0.92, 1.12, 0.80), sa.z); col1 = mix(col1, vec3(0.70, 0.75, 0.82), sa.x * 0.8); if (kind != 0) col0 = mix(col0, vec3(3.2, 3.2, 3.4), sa.x * 0.35); }
		NORMAL = nn; occ = so.r; csh = cloud_shadow(vec3(p.x, y, p.y)) * OMBRE_MONT(vec3(p.x, y, p.y)); ros = val_rose(p);
	}
}
void fragment() {
	vec3 n = NORMAL; float tr = 0.0, ao = 1.0; vec3 al;
	if (kind == 0) { float h = COLOR.r; al = mix(col0, col1, h) * (0.85 + 0.3 * COLOR.b); ao = mix(0.35, 1.0, smoothstep(0.0, 0.65, h)); tr = 0.75 * h; ROUGHNESS = 0.55; if (!FRONT_FACING) n = -n; n = normalize(mix(n, normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz), 0.35)); }
	else if (kind == 6) { al = col1 * (0.8 + 0.4 * COLOR.r); ao = COLOR.r; ROUGHNESS = 0.92; if (!FRONT_FACING) n = -n; }
#ifndef HERBE
	else { vec4 a = clin4(texture(leaf_a, UV)); float mip = NIVMIP(leaf_a, UV);
#ifdef HQ
		ALPHA = a.a * (1.0 + mip * 0.10); ALPHA_SCISSOR_THRESHOLD = leaf_cut(FRAGCOORD.xy, mip); if (fade > 0.001 && ign(FRAGCOORD.xy + jit) < fade) discard;
#else
		if (a.a * (1.0 + mip * 0.10) < 0.40 + 0.6 * fade) discard;
#endif
		vec4 k = texture(leaf_n, UV); al = a.rgb * col0; ao = COLOR.r * k.a; tr = k.b * 0.85; ROUGHNESS = 0.6; if ((kind == 1 || kind == 7) && !FRONT_FACING) n = -n; n = normalize(n + vec3(k.rg * 2.0 - 1.0, 0.0) * 0.5); }
#endif
	al *= mix(vec3(1.0), vec3(0.50, 0.62, 0.70), ros);
	ALBEDO = cecr(al * mix(1.0, 0.7, wet)); EMISSION = cecr(al * lamp_light((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, 1.0)); NORMAL = n; SPECULAR = 0.12; AO = ao * occ; ao_l = AO; AO_LIGHT_AFFECT = 0.4; BACKLIGHT = vec3(0.0, tr, csh);
}
#include "res://shaders/foliage_light.gdshaderinc"
