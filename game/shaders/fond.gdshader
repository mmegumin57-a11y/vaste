shader_type spatial;
render_mode cull_disabled, world_vertex_coords, diffuse_lambert;
#include "res://shaders/world.gdshaderinc"
// Vie fixée au fond de la mer, placée par le GPU : 0 herbier, 1 laminaires, 2 coraux, 3 coquillages et étoiles
uniform int kind = 0;
uniform vec4 range = vec4(0.0, 0.0, 30.0, 40.0);
uniform vec2 size = vec2(0.8, 1.3);
uniform float ecart = 1.0;
uniform float graine = 0.0;
uniform vec2 sites[3];
uniform int forme = 0; // corail : 0 branchu, 1 cerveau, 2 éventail, 3 tubes, 4 plateaux, 5 roche
uniform sampler2DArray g_alb : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2DArray g_nrm : filter_linear_mipmap, repeat_enable;
varying float ao_l; // ombre douce, pour light()
#define AOL ao_l
varying vec3 c0; varying vec3 c1; varying float ht; varying vec3 wp; varying float fade; varying vec3 lp; varying float al0;
vec2 h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yzx + 33.33); return fract((q.xx + q.yz) * q.zy); }
vec3 teinte(float k) { k *= 9.0; return k < 1.0 ? vec3(0.40, 0.105, 0.075) : k < 2.0 ? vec3(0.42, 0.21, 0.080) : k < 3.0 ? vec3(0.31, 0.105, 0.150) : k < 4.0 ? vec3(0.170, 0.115, 0.180) : k < 5.0 ? vec3(0.36, 0.27, 0.110) : k < 6.0 ? vec3(0.15, 0.20, 0.115) : k < 7.0 ? vec3(0.33, 0.235, 0.175) : k < 8.0 ? vec3(0.24, 0.155, 0.085) : vec3(0.45, 0.145, 0.120); }
float br(vec3 p, float e) { return textureLod(w_noise, p.xy * e, 0.0).r + textureLod(w_noise, p.yz * e + 0.37, 0.0).r + textureLod(w_noise, p.zx * e + 0.71, 0.0).r; }
float bn(vec3 p, float e) { vec3 q = p * e; return (texture(w_noise, q.xy).g + texture(w_noise, q.yz + 0.37).g + texture(w_noise, q.zx + 0.71).g) / 3.0; }
float polypes(vec3 p) { vec3 i = floor(p), f = fract(p) - 0.5; vec3 h = fract(sin(vec3(dot(i, vec3(127.1, 311.7, 74.7)), dot(i, vec3(269.5, 183.3, 246.1)), dot(i, vec3(113.5, 271.9, 124.6)))) * 43758.5); return smoothstep(0.42, 0.12, length(f - (h - 0.5) * 0.35)); }
vec3 bosse(vec3 N, vec3 P, float h) { vec3 sx = dFdx(P), sy = dFdy(P), r1 = cross(sy, N), r2 = cross(N, sx); float dt = dot(sx, r1); vec3 g = sign(dt) * (dFdx(h) * r1 + dFdy(h) * r2); return normalize(abs(dt) * N - g); }
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz, l = VERTEX - o; vec2 r = h2(o.xz + graine * 17.3), r2 = h2(o.zx * 1.7 + graine * 5.1 + 9.1), p = o.xz + (r - 0.5) * ecart; float y = wh(p), pf = -y, n1 = textureLod(w_noise, p / 210.0, 1.0).r, n2 = textureLod(w_noise, p / 64.0 + 0.3, 0.0).g; vec3 tn = w_nrm(p);
	float lieu = 0.0; for (int i = 0; i < 3; i++) lieu = max(lieu, exp(-dot(p - sites[i], p - sites[i]) / 5200.0)); float recif = clamp(smoothstep(0.49, 0.57, n1) + lieu, 0.0, 1.0) * smoothstep(0.36, 0.52, n2), m;
	if (kind == 0) m = (1.0 - recif * 0.8) * smoothstep(0.44, 0.55, n2 * 0.6 + n1 * 0.4 + 0.02) * smoothstep(1.2, 2.4, pf) * smoothstep(15.0, 10.0, pf);
	else if (kind == 1) m = smoothstep(0.55, 0.62, textureLod(w_noise, p / 120.0 + 0.7, 0.0).g) * smoothstep(5.0, 7.0, pf) * smoothstep(54.0, 46.0, pf) * (1.0 - lieu * 0.8);
	else if (kind == 2) m = recif * smoothstep(1.7, 3.0, pf) * (forme == 5 ? 1.0 : 0.92) + 0.03 * step(2.4, pf);
	else m = 0.55 * smoothstep(0.8, 1.6, pf);
	if (kind > 1) m *= smoothstep(125.0, 55.0, pf); // plus bas, plus assez de lumière pour les coraux
	float d = distance(cam_pos, vec3(p.x, y, p.y)); fade = clamp((d - range.z) / (range.w - range.z), 0.0, 1.0); wp = vec3(p.x, y, p.y);
	if (r2.x > m || fade >= 0.999 || pf < 0.7 || tn.y < 0.6) VERTEX = vec3(0.0, -9000.0, 0.0); else {
		lp = l; al0 = r.y; float a = r.x * 6.2832, c = cos(a), s = sin(a), sc = mix(size.x, size.y, r2.y * r2.y) * (1.0 - fade * fade); if (kind < 3) sc = min(sc, max(pf - 0.5, 0.2) / (kind == 1 ? 5.4 : 2.6)); vec3 v = vec3(l.x * c - l.z * s, l.y, l.x * s + l.z * c) * sc, nn = vec3(NORMAL.x * c - NORMAL.z * s, NORMAL.y, NORMAL.x * s + NORMAL.z * c); ht = kind == 1 ? clamp(l.y / 5.0, 0.0, 1.0) : kind == 0 ? COLOR.r : clamp(l.y / 2.0, 0.0, 1.0);
		if (kind < 2) { float ph = wtime * (kind == 1 ? 0.55 : 0.95) + dot(p, vec2(0.21, 0.17)); v.xz += (vec2(0.8, 0.55) * sin(ph - ht * 1.9) + vec2(-0.3, 0.5) * sin(ph * 0.63 + r.y * 6.0)) * ht * ht * (kind == 1 ? 1.35 : 0.24) * sc; nn = normalize(mix(nn, vec3(0.0, 1.0, 0.0), 0.6)); }
		VERTEX = vec3(p.x + v.x, y + v.y - (tn.x * v.x + tn.z * v.z) / max(tn.y, 0.4) - (kind == 2 ? (forme == 5 ? 0.45 : 0.10) * sc : 0.02), p.y + v.z); wp = VERTEX; NORMAL = nn; float g = fract(r2.y * 7.31 + graine * 0.37);
		if (kind == 0) { c0 = vec3(0.018, 0.045, 0.014); c1 = mix(vec3(0.13, 0.24, 0.05), vec3(0.20, 0.22, 0.07), g); } else if (kind == 1) { c0 = vec3(0.045, 0.040, 0.012); c1 = mix(vec3(0.24, 0.19, 0.045), vec3(0.16, 0.20, 0.05), g); } else if (kind == 2) { c1 = teinte(g); c0 = c1 * 0.38; } else { c0 = mix(vec3(0.55, 0.48, 0.38), teinte(g) * 1.4, step(0.45, r.y)); c1 = c0; }
	}
}
void fragment() {
	vec3 n = NORMAL, al = mix(c0, c1, ht); float ro = 0.75, ao = mix(0.45, 1.0, smoothstep(0.0, 0.5, ht)); if (!FRONT_FACING && forme != 5) n = -n;
	if (kind == 2) { // matières : chaque forme a son relief propre
		float pr = length(VERTEX), pres = smoothstep(16.0, 5.0, pr), g1 = bn(lp + al0 * 7.0, 0.34), g2 = bn(lp + al0 * 3.0, 1.9), h = 0.0; vec3 wn = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
		if (forme == 5) { vec3 b = pow(abs(wn), vec3(4.0)); b /= b.x + b.y + b.z; vec3 p = wp / 2.6; vec4 a = clin4(texture(g_alb, vec3(p.xz, 11.0))) * b.y + clin4(texture(g_alb, vec3(p.zy, 11.0))) * b.x + clin4(texture(g_alb, vec3(p.xy, 11.0))) * b.z, k = texture(g_nrm, vec3(p.xz, 11.0)) * b.y + texture(g_nrm, vec3(p.zy, 11.0)) * b.x + texture(g_nrm, vec3(p.xy, 11.0)) * b.z; float cr = smoothstep(0.46, 0.58, g1 + 0.25 * (g2 - 0.5)); al = a.rgb * vec3(0.86, 0.88, 0.74); al = mix(al, mix(c1 * 0.9, vec3(0.30, 0.10, 0.17), smoothstep(0.45, 0.6, g2)), cr * 0.85); al = mix(al, vec3(0.105, 0.135, 0.050), smoothstep(0.55, 0.42, g1) * smoothstep(0.2, 0.8, wn.y) * 0.8); h = (k.r + g2 * 0.6) * 0.035; ao = k.a * (0.55 + 0.45 * smoothstep(-0.6, 0.5, wn.y)); }
		else if (forme == 1) { float lab = abs(bn(lp * 1.0 + 0.11, 2.15) - bn(lp.zxy + 0.31, 2.45)), s = mix(0.8, smoothstep(0.0, 0.075, lab), smoothstep(13.0, 3.0, pr)); h = s * 0.014; al = mix(c1 * 0.66, c1 * 1.02, s) * (0.55 + 0.75 * g1) * (0.80 + 0.4 * g2); al = mix(al, al * vec3(0.75, 0.95, 0.70), smoothstep(0.5, 0.65, g2) * 0.6); ao = mix(0.65, 1.0, s) * mix(0.55, 1.0, smoothstep(0.0, 0.5, ht)); }
		else if (forme == 2) { float a = atan(lp.x, lp.y), q = length(lp.xy), w = 0.16 + 0.05 * g1, d1 = abs(fract(a * 3.1 + 0.55 * g1 + 0.10 * sin(q * 9.0)) - 0.5) * q / 3.1, d2 = abs(fract(a * 7.3 + 0.9 * g2 + 0.12 * sin(q * 14.0)) - 0.5) * q / 7.3, d3 = abs(fract(a * 17.0 + 1.1 * g2) - 0.5) * q / 17.0, tr = abs(fract(q * 13.0 + 2.4 * g2 + sin(a * 21.0) * 0.35) - 0.5) / 13.0, e = min(min(d1 - 0.018 * (1.35 - 0.6 * q), d2 - 0.011), min(d3 - 0.0065, tr - 0.0055)); float ep = 0.0035 * smoothstep(3.0, 14.0, pr) + (pr > 20.0 ? 0.004 : 0.0);
#ifndef HQ
			ep = 0.002 + 0.009 * smoothstep(2.0, 11.0, pr);
#endif
			if (e > ep || q > 1.42 + 0.16 * sin(a * 5.0 + al0 * 9.0) + 0.1 * g2) discard; h = -max(e + 0.01, 0.0); al = mix(c1 * 0.6, c1 * 1.2, smoothstep(0.1, 1.3, q)) * (0.7 + 0.6 * g2); }
		else if (forme == 3) { float a = atan(lp.z, lp.x), cot = 0.5 + 0.5 * sin(a * 34.0 + g1 * 9.0), po = polypes(lp * 17.0) * pres; h = cot * 0.010 + g2 * 0.02 - po * 0.012; al = c1 * mix(0.62, 1.15, cot * 0.4 + g2 * 0.7) * (1.0 - 0.55 * po) * mix(0.5, 1.0, ht); ao = 1.0 - 0.4 * po; if (!FRONT_FACING) al *= 0.30; }
		else if (forme == 4) { float ra = length(lp.xz), st = 0.5 + 0.5 * sin(atan(lp.z, lp.x) * 60.0 + g1 * 16.0), po = polypes(lp * vec3(20.0, 9.0, 20.0)) * pres, bord = smoothstep(0.72, 1.0, ra); h = po * 0.014 + st * 0.008 * (1.0 - bord) + g2 * 0.02; al = c1 * (0.60 + 0.45 * g2 + 0.30 * po + 0.12 * st); al = mix(al, mix(c1, vec3(0.62, 0.56, 0.46), 0.65), bord * 0.7); al *= mix(0.42, 1.0, smoothstep(-0.2, 0.3, wn.y)); }
		else { float po = polypes(lp * 15.0 / 0.9) * pres, bt = smoothstep(0.45, 0.95, ht + (g1 - 0.5) * 0.5); h = po * 0.016 + g2 * 0.03; al = mix(c0 * 1.5, c1, smoothstep(0.0, 0.5, ht)) * (0.65 + 0.7 * g2) * (1.0 + 0.35 * po); al = mix(al, vec3(0.58, 0.50, 0.42), bt * 0.45); }
		n = bosse(n, VERTEX, h * mix(1.0, 0.35, smoothstep(6.0, 26.0, pr))); ro = 0.82;
	} al *= sous_lum(wp, clamp((INV_VIEW_MATRIX * vec4(n, 0.0)).y * 0.7 + 0.3, 0.0, 1.0));
	if (fade > 0.001 && ign(FRAGCOORD.xy + jit) < fade) discard; ALBEDO = cecr(clamp(al, 0.0, 1.0)); EMISSION = cecr(al * lamp_light(wp, 0.7)); NORMAL = n; ROUGHNESS = ro; SPECULAR = 0.2; AO = ao; ao_l = AO; AO_LIGHT_AFFECT = 0.5; BACKLIGHT = kind < 2 ? al * 0.9 : forme == 5 ? vec3(0.0) : al * 0.10;
}
#include "res://shaders/lumiere.gdshaderinc"
