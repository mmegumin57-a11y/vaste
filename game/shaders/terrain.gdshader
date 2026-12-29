shader_type spatial;
render_mode cull_back, world_vertex_coords;
#include "res://shaders/world.gdshaderinc"
#define MONT_CSH
#include "res://shaders/monts.gdshaderinc"
#include "res://shaders/reflet.gdshaderinc"
uniform float grid = 32.0;
uniform float lodk = 3.0;
uniform sampler2DArray g_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray g_nrm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D splat0 : filter_linear_mipmap, repeat_disable;
uniform sampler2D splat1 : filter_linear_mipmap, repeat_disable;
uniform sampler2D macro : filter_linear_mipmap, repeat_disable;
uniform vec4 chute = vec4(0.0, -9999.0, 0.0, 1.0); // pied de la grande cascade et portée des embruns : roche mouillée et moussue
uniform vec4 holes[4]; // les bouches de tunnel les plus proches : centre xz, axe xz (vers l'intérieur)
uniform vec4 hole_y[4]; // altitude de la chaussée à l'entrée, pente, demi-largeur, courbure
uniform vec2 hole_l[4]; // hauteur et longueur du percement
varying float ao_l; // ombre douce, pour light()
#define AOL ao_l
varying vec3 wp;
varying float csh;
varying vec4 rsol; varying vec4 rroc; // couleurs de la région
const float TILE[16] = { 2.4, 2.4, 2.4, 2.4, 2.6, 3.2, 3.6, 1.9, 2.2, 7.0, 7.0, 7.0, 6.0, 1.6, 2.0, 2.4 };

void vertex() {
	float s = MODEL_MATRIX[0].x, q = s / grid; vec2 o = MODEL_MATRIX[3].xz, g = floor((VERTEX.xz - o) / q + 0.5), p = o + g * q;
	float d = distance(cam_pos, vec3(p.x, wh(p), p.y)), r = s * lodk, k = clamp((d - r * 0.66) / (r * 0.27), 0.0, 1.0);
	p -= fract(g * 0.5) * 2.0 * q * k; float h = wh(p);
#ifndef HQ
	{ float e = q * (1.0 + k), w = smoothstep(3.9, 8.0, e); if (w > 0.0 && h < 140.0) { /* falaise dans la mer vue de loin : moyenne des alentours, sinon la grille dessine des marches d'escalier au ras de l'eau */ vec2 u = vec2(e * 0.5, 0.0); float a = wh(p + u.xy), b = wh(p - u.xy), c = wh(p + u.yx), f = wh(p - u.yx), lo = min(min(a, b), min(c, f)), hi = max(max(a, b), max(c, f)); h = mix(h, (h * 2.0 + a + b + c + f) / 6.0, w * smoothstep(0.0, -5.0, min(lo, h)) * smoothstep(3.0, 12.0, max(hi, h))); } }
#endif
	float jupe = 0.0; if (VERTEX.y > 0.5) { vec2 u = vec2(q, 0.0); float a = wh(p + u.xy), b = wh(p - u.xy), c = wh(p + u.yx), f = wh(p - u.yx); jupe = (1.0 + 0.7 * (max(max(a, b), max(c, f)) - min(min(a, b), min(c, f)))) * smoothstep(50.0, 90.0, d); } // bord de tuile : descend sous la surface, pour qu'on ne voie jamais à travers la roche
	wp = vec3(p.x, h, p.y); VERTEX = vec3(p.x, h - jupe, p.y); NORMAL = vec3(0.0, 1.0, 0.0); rsol = reg_sol(p); rroc = reg_roc(p);
#ifndef HQ
	csh = cloud_shadow(wp) * OMBRE_MONT(wp);
#endif
}
#ifdef HQ
const float PAS = 0.9; const float PIED = 22.0; // PIED : distance où l'on prend la roche de la paroi pour son pied
const float SEUIL = 0.04; // poids sous lequel une couche de sol est ignorée
#else
const float PAS = 1.8; const float PIED = 40.0;
const float SEUIL = 0.10;
#endif

void tex2(int id, vec2 uv, vec2 dx, vec2 dy, out vec4 a, out vec4 n) {
#ifdef HQ
	float k = textureLod(w_noise, uv * 0.043, 0.0).r * 11.0, f = fract(k), i = floor(k); vec2 o1 = sin(vec2(3.0, 7.0) * i), o2 = sin(vec2(3.0, 7.0) * (i + 1.0));
	vec4 a1 = clin4(textureGrad(g_alb, vec3(uv + o1, float(id)), dx, dy)), a2 = clin4(textureGrad(g_alb, vec3(uv + o2, float(id)), dx, dy)); float t = smoothstep(0.3, 0.7, f + (a2.a - a1.a) * 0.5);
	a = mix(a1, a2, t); n = mix(textureGrad(g_nrm, vec3(uv + o1, float(id)), dx, dy), textureGrad(g_nrm, vec3(uv + o2, float(id)), dx, dy), t);
#else
	a = clin4(textureGrad(g_alb, vec3(uv, float(id)), dx, dy)); n = textureGrad(g_nrm, vec3(uv, float(id)), dx, dy);
#endif
}
void lay(int id, vec2 p, vec2 dx, vec2 dy, float far, out vec4 a, out vec4 n) {
	float t = TILE[id];
	if (far <= 0.99) tex2(id, p / t, dx / t, dy / t, a, n); // « <= » : à 0.99 pile, a et n restaient sans valeur et le pixel devenait un éclair blanc
	if (far > 0.01) { float q = t * 6.3; vec2 m = p.yx / q; vec4 a2 = clin4(textureGrad(g_alb, vec3(m, float(id)), dx.yx / q, dy.yx / q)), n2 = textureGrad(g_nrm, vec3(m, float(id)), dx.yx / q, dy.yx / q); if (far > 0.99) { a = a2; n = n2; } else { a = mix(a, a2, far); n = mix(n, n2, far); } }
}
void blend(inout vec4 A, inout vec4 N, inout float W, vec4 a, vec4 n, float w) { float t = w / max(W + w, 0.0001), x = t + (a.a - A.a) * 2.6 * t * (1.0 - t), b = W <= 0.0 ? 1.0 : smoothstep(0.2, 0.8, x); A = mix(A, a, b); N = mix(N, n, b); W += w; }

void rock(int id, vec3 q, vec3 N, float T, vec3 bw, vec3 dxw, vec3 dyw, out vec4 a, out vec3 nw, out vec2 ra) {
	a = vec4(0.0); vec4 m = vec4(0.0); vec3 nn = vec3(0.0); vec4 c, k;
	if (bw.x > 0.05) { vec2 u = vec2(q.z, -q.y) / T; c = clin4(textureGrad(g_alb, vec3(u, float(id)), vec2(dxw.z, -dxw.y) / T, vec2(dyw.z, -dyw.y) / T)); k = textureGrad(g_nrm, vec3(u, float(id)), vec2(dxw.z, -dxw.y) / T, vec2(dyw.z, -dyw.y) / T); a += c * bw.x; m += k * bw.x; vec2 t = k.xy * 2.0 - 1.0; nn += vec3(0.0, t.y, t.x) * bw.x; }
	if (bw.z > 0.05) { vec2 u = vec2(q.x, -q.y) / T; c = clin4(textureGrad(g_alb, vec3(u, float(id)), vec2(dxw.x, -dxw.y) / T, vec2(dyw.x, -dyw.y) / T)); k = textureGrad(g_nrm, vec3(u, float(id)), vec2(dxw.x, -dxw.y) / T, vec2(dyw.x, -dyw.y) / T); a += c * bw.z; m += k * bw.z; vec2 t = k.xy * 2.0 - 1.0; nn += vec3(t.x, t.y, 0.0) * bw.z; }
	if (bw.y > 0.05) { vec2 u = q.xz / T; c = clin4(textureGrad(g_alb, vec3(u, float(id)), dxw.xz / T, dyw.xz / T)); k = textureGrad(g_nrm, vec3(u, float(id)), dxw.xz / T, dyw.xz / T); a += c * bw.y; m += k * bw.y; vec2 t = k.xy * 2.0 - 1.0; nn += vec3(t.x, 0.0, -t.y) * bw.y; }
	float s = 1.0 / max(bw.x * step(0.05, bw.x) + bw.y * step(0.05, bw.y) + bw.z * step(0.05, bw.z), 0.001); a *= s; ra = m.zw * s; nw = nn * s;
}

void fragment() {
	vec2 p = wp.xz; float dist = length(wp - cam_pos);
#ifdef HQ
	if (wp.y < refl_y - 0.25 && (CAMERA_VISIBLE_LAYERS & (1u << 19u)) != 0u) discard;
#endif
#ifdef HQ
#define NB_TROUS 4
#elif defined(TROUS)
#define NB_TROUS 2
#endif
#ifdef NB_TROUS
	for (int i = 0; i < NB_TROUS; i++) { vec2 e = p - holes[i].xy, ax2 = holes[i].zw; float al2 = dot(e, ax2); if (al2 > -2.5 && al2 < hole_l[i].y && abs(dot(e, vec2(-ax2.y, ax2.x)) - hole_y[i].w * al2 * al2) < hole_y[i].z) { float yc = hole_y[i].x + hole_y[i].y * al2; if (wp.y > yc - 0.25 && wp.y < yc + hole_l[i].x) discard; } }
#endif
	vec2 uv = w_uv(p, 3072.0); vec2 nt = texture(w_normal, w_uv(p, 6144.0)).rg * 2.0 - 1.0; vec3 N = vec3(nt.x, sqrt(max(0.004, 1.0 - dot(nt, nt))), nt.y);
	vec4 ax = texture(w_soil, uv), rd = texture(w_road, uv), s0 = texture(splat0, uv), s1 = texture(splat1, uv); vec3 mc = texture(macro, uv).rgb;
	if (rsol.a > 0.02) { float du = dune(rsol.a, vec3(texture(w_noise, p / 170.0 + 0.4).g, texture(w_noise, p / 57.0).r, texture(w_noise, p / 14.0).g)) * s0.r; s0.r -= du; s0.a += du; } // côte : l'herbe laisse voir le sable
	vec2 nz = texture(w_noise, p / 41.0).rg - 0.5; float n3 = texture(w_noise, p / 9.0).g - 0.5, n4 = texture(w_noise, p / 270.0).r - 0.5; { /* deux bruits tournés, à grande période : le petit bruit se répétait tous les 9 m, droit comme un carrelage */ float bo = ((texture(w_noise, vec2(dot(p, vec2(0.83, 0.56)), dot(p, vec2(-0.56, 0.83))) / 67.0).r - 0.5) * 1.9 + (texture(w_noise, vec2(dot(p, vec2(0.34, 0.94)), dot(p, vec2(-0.94, 0.34))) / 151.0).g - 0.5) * 1.3 + n4 * 0.5) * 3.4; vec3 hr = s0.rgb; vec2 sa = vec2(s0.a, s1.r); hr += bo * hr * (1.0 - hr); sa -= bo * sa * (1.0 - sa); s0 = vec4(clamp(hr, 0.0, 1.0), clamp(sa.x, 0.0, 1.0)); s1.r = clamp(sa.y, 0.0, 1.0); } /* limite herbe-sable en taches irrégulières : sinon la texture dessine un quadrillage */ vec3 dxw = dFdx(wp), dyw = dFdy(wp); vec2 dx = dxw.xz, dy = dyw.xz;
	vec3 gn = normalize(cross(dyw, dxw)); float slg = 1.0 - abs(gn.y); if (dist < 130.0 && max(slg, 1.0 - N.y) > 0.05) { const float e = PAS; vec3 g2 = normalize(vec3(wh(p - vec2(e, 0.0)) - wh(p + vec2(e, 0.0)), 2.0 * e, wh(p - vec2(0.0, e)) - wh(p + vec2(0.0, e)))); N = normalize(mix(N, g2, 0.85 * smoothstep(0.03, 0.16, abs(N.y - g2.y)) * smoothstep(130.0, 85.0, dist))); } // pied des parois : pente prise au plus près, sans suivre le bord des triangles
	float raide = 0.0; if (wp.y < 40.0 && wp.y > -40.0) { // falaise tombant dans la mer : la roche de la paroi descend jusque dans l'eau, sans liseré de sable ni dents claires
		vec2 nl = textureLod(w_normal, w_uv(p, 6144.0), 4.0).rg * 2.0 - 1.0; float ll = dot(nl, nl); raide = max(smoothstep(0.30, 0.44, slg), smoothstep(0.03, 0.08, 1.0 - sqrt(max(0.0, 1.0 - ll)))) * smoothstep(40.0, 26.0, wp.y) * smoothstep(-40.0, -20.0, wp.y) * smoothstep(2.0, 6.0, rd.r * 24.0 - 8.0);
		if (raide > 0.01) { vec2 h = p - nl / max(sqrt(ll), 0.05) * PIED, uh = w_uv(h, 3072.0), nh = textureLod(w_normal, w_uv(h, 6144.0), 1.0).rg * 2.0 - 1.0; s0 = mix(s0, textureLod(splat0, uh, PIED > 30.0 ? 3.0 : 2.0), raide); s1 = mix(s1, textureLod(splat1, uh, PIED > 30.0 ? 3.0 : 2.0), raide); /* moyenne de quelques mètres, sans atteindre la plage : une seule roche pour la paroi */ N = normalize(mix(N, vec3(nh.x, sqrt(max(0.004, 1.0 - dot(nh, nh))), nh.y), raide * 0.9));
#ifndef HQ
			N = normalize(mix(N, gn.y < 0.0 ? -gn : gn, raide * smoothstep(0.12, 0.35, slg))); // téléphone : triangles larges, éclairés selon leur vraie pente
#endif
		} }
	float bo = rd.r * 24.0 - 8.0, pied = 0.0; if (bo < 9.0 && dist < 320.0) { vec2 nl = textureLod(w_normal, w_uv(p, 6144.0), 2.0).rg * 2.0 - 1.0; nl = textureLod(w_normal, w_uv(p - nl / max(length(nl), 0.05) * 4.5, 6144.0), 1.0).rg * 2.0 - 1.0; pied = smoothstep(0.16, 0.25, 1.0 - sqrt(max(0.0, 1.0 - dot(nl, nl)))) * smoothstep(0.4, 1.3, bo + n3 * 0.8) * smoothstep(9.0, 5.0, bo); N = normalize(mix(N, vec3(nl.x, sqrt(max(0.004, 1.0 - dot(nl, nl))), nl.y), pied * 0.8)); } // pied d'une paroi au bord d'une route : la roche s'arrête le long de la route, sans dents de scie
	float glace = smoothstep(0.58, 0.88, min(s1.g, s1.b)); s1.b *= 1.0 - glace; s1.g = mix(s1.g, 1.0, glace); // neige et cendre au même endroit : c'est le glacier (assembler.py)
	float sand = s1.r + s0.a, snow = s1.g, sl = 1.0 - N.y + (nz.x * 0.5 + n3 * 0.35) * 0.14 + (0.5 - ax.g) * 0.10, th = mix(0.29, 0.20, clamp(sand, 0.0, 1.0)); th = mix(th, 0.33, snow); th = mix(th, 0.24, s1.a);
	float rk = max(max(smoothstep(th - 0.035, th + 0.06, sl), raide), pied), far = smoothstep(18.0, 85.0, dist) * 0.55 + smoothstep(120.0, 420.0, dist) * 0.45;
#ifndef HQ
	far = smoothstep(20.0, 38.0, dist); // téléphone : une seule échelle de texture à la fois, sauf dans une bande étroite
#endif
	vec4 A = vec4(0.0), M = vec4(0.5, 0.5, 0.9, 1.0), a, n; float W = 0.0; vec3 nw = vec3(0.0);
	if (rk < 0.995) {
		float gm = smoothstep(0.42, 0.62, mc.g + nz.x * 0.5), cen = smoothstep(0.12, 0.45, textureLod(splat1, uv, 4.0).a + nz.x * 0.12); /* cen : terres de cendre alentour, les bords de route et les pistes y sont noirs aussi */
#define CENDRE(c) c = mix(c, vec3(dot(c, vec3(0.333))) * vec3(0.46, 0.42, 0.41), cen * 0.92)
		if (s0.r > SEUIL) { if (gm < 0.98) { lay(0, p, dx, dy, far, a, n); blend(A, M, W, a, n, s0.r * (1.0 - gm)); } if (gm > 0.02) { lay(1, p, dx, dy, far, a, n); blend(A, M, W, a, n, s0.r * gm); } }
		if (s0.g > SEUIL) { lay(2, p, dx, dy, far, a, n); a.rgb = mix(a.rgb, a.rgb * vec3(0.72, 0.86, 0.62), smoothstep(0.35, 0.65, mc.b + n3 * 0.4)); blend(A, M, W, a, n, s0.g); }
		if (s0.b > SEUIL) { lay(3, p, dx, dy, far, a, n); blend(A, M, W, a, n, s0.b); }
		if (s0.a > SEUIL) { lay(4, p, dx, dy, far, a, n); a.rgb *= vec3(0.80, 0.76, 0.70); CENDRE(a.rgb); blend(A, M, W, a, n, s0.a); }
		if (s1.r > SEUIL) { lay(5, p, dx, dy, far, a, n); blend(A, M, W, a, n, s1.r); }
		if (s1.g > SEUIL) { lay(6, p, dx, dy, far, a, n); { float du = texture(w_noise, vec2(dot(p, vec2(0.83, 0.55)) / 11.0, dot(p, vec2(-0.55, 0.83)) / 46.0)).r, d2 = texture(w_noise, vec2(dot(p, vec2(0.83, 0.55)) / 2.6, dot(p, vec2(-0.55, 0.83)) / 13.0)).g; a.rgb *= mix(vec3(0.66, 0.74, 0.86), vec3(0.88, 0.89, 0.90), smoothstep(0.30, 0.68, du * 0.7 + d2 * 0.3)); n.xy += vec2(0.83, -0.55) * ((du - 0.5) * 0.50 + (d2 - 0.5) * 0.35 * smoothstep(120.0, 20.0, dist)); } blend(A, M, W, a, n, s1.g); }
		if (s1.b > SEUIL) { lay(7, p, dx, dy, far, a, n); CENDRE(a.rgb); blend(A, M, W, a, n, s1.b); }
		if (s1.a > SEUIL) { lay(8, p, dx, dy, far, a, n); blend(A, M, W, a, n, s1.a); }
		float sd = rd.r * 24.0 - 8.0, rm = 1.0 - smoothstep(-0.9, 0.5, sd + nz.y * 1.2);
		if (rm > 0.01) { int rid = rd.g > 0.5 ? 7 : 13; lay(rid, p, dx, dy, far, a, n); if (rid == 7) a.rgb *= vec3(0.86, 0.78, 0.68); { float pres = rid == 7 ? 1.0 : 1.0 - smoothstep(160.0, 420.0, dist); /* au loin, le relief simplifié peut couvrir la chaussée : il garde alors la couleur du bitume */ vec4 bi = textureLod(w_bio, (p + W_HALF) / 12288.0, 0.0); a.rgb = mix(a.rgb, vec3(0.70, 0.75, 0.83) * (0.80 + 0.35 * a.a), smoothstep(0.15, 0.55, bi.r + nz.x * 0.25) * 0.93 * pres); a.rgb = mix(a.rgb, vec3(0.52, 0.375, 0.23) * (0.75 + 0.45 * a.a), smoothstep(0.2, 0.7, bi.g) * 0.7 * pres); if (rid == 7) { CENDRE(a.rgb); a.rgb = mix(a.rgb, a.rgb * vec3(0.60, 0.56, 0.50), smoothstep(0.15, 0.65, s0.g + nz.x * 0.3) * 0.75); /* piste : cendre au volcan, terre sombre sous les arbres */ float or = texture(w_noise, vec2(rd.r * 9.0, 0.37) + p / 47.0).g; a.rgb *= 0.84 + 0.32 * or; } } blend(A, M, W, a, n, rm * 6.0); }
		nw = vec3(M.x * 2.0 - 1.0, 0.0, 1.0 - M.y * 2.0);
	}
	{ float hb = s0.r + s0.g + s0.b; A.rgb *= mix(vec3(1.0), rsol.rgb, hb); }
	float ro = M.z, ao = M.w, grain = A.a;
	if (rk > 0.005) {
		vec3 bw = pow(abs(mix(N, gn.y < 0.0 ? -gn : gn, raide * 0.85)), vec3(5.0)); /* pied de falaise : projection selon la vraie pente, sinon la roche s'étire */ bw /= bw.x + bw.y + bw.z;
#ifndef HQ
		bw = max(bw - 0.17, vec3(0.0)); bw /= bw.x + bw.y + bw.z; // téléphone : souvent un seul plan de projection
#endif
		int id = 9; vec3 bb = clamp(vec3(s1.a, s1.r, s0.a + s0.b * 0.9), 0.0, 1.0); bb = clamp(bb + (nz.x * 0.6 + n3 * 0.35) * 4.0 * bb * (1.0 - bb), 0.0, 1.0); /* limite irrégulière entre deux roches, jamais une coupe droite */ float b1 = bb.x, b2 = bb.y, b3 = bb.z; if (b2 > 0.4) id = 10; else if (b1 > 0.4) id = 9; else if (b3 > 0.45) id = 11;
		float T = TILE[id]; vec4 ra = vec4(0.5); vec3 rn = vec3(0.0); vec2 rr = vec2(0.9, 1.0);
#ifdef HQ
		float pres = smoothstep(380.0, 240.0, dist);
#else
		float pres = smoothstep(95.0, 65.0, dist);
#endif
		if (pres > 0.0) rock(id, wp, N, T, bw, dxw, dyw, ra, rn, rr);
		vec4 rb; vec3 rn2; vec2 rr2; float T2 = T * 5.7; vec3 wq = wp + 3.1 + (texture(w_noise, (p + wp.y * vec2(0.61, 0.79)) / 730.0).rgb - 0.5) * 74.0; /* carreaux déformés : le motif ne s'aligne plus sur une haute paroi */ rock(id, wq, N, T2, bw, dxw, dyw, rb, rn2, rr2); float fr = smoothstep(30.0, 260.0, dist);
#ifdef HQ
		{ float me2 = smoothstep(200.0, 420.0, dist); if (me2 > 0.0) { vec4 rc; vec3 rn4; vec2 rr4; rock(id, wq.zyx * vec3(1.0, 1.0, -1.0) + 57.0, N.zyx, T2 * 2.7, bw.zyx, dxw.zyx, dyw.zyx, rc, rn4, rr4); float mk = me2 * smoothstep(0.38, 0.62, texture(w_noise, (p + wp.y * vec2(0.83, -0.57)) / 390.0).g); rb = mix(rb, rc, mk); rn2 = mix(rn2, rn4.zyx, mk); rr2 = mix(rr2, rr4, mk); } } // très loin : une seconde échelle, par grandes taches
#endif
		{
#ifdef HQ
			float pr = smoothstep(46.0, 9.0, dist) * rk; if (pr > 0.01) { vec4 rd3; vec3 rn3; vec2 rr3; rock(id, wp * vec3(1.0, 1.0, 1.0) + 11.3, N, T * 0.173, bw, dxw, dyw, rd3, rn3, rr3); ra.rgb *= mix(1.0, clamp(0.38 + 1.25 * rd3.a, 0.45, 1.55), pr * 0.62); rn += rn3 * 0.62 * pr; rr.x += (0.5 - rd3.a) * 0.10 * pr; rr.y *= mix(1.0, 0.55 + 0.45 * rr3.y, pr); } // de près : grain fin de la roche
#endif
		}
		ra.rgb = mix(ra.rgb * mix(vec3(1.0), rb.rgb / max(dot(rb.rgb, vec3(0.333)), 0.02) * (0.55 + rb.a), 0.55), rb.rgb, fr * 0.8); rn = rn * (1.0 - fr * 0.6) + rn2 * 0.9; rr = mix(rr, rr2, fr * 0.7);
		ra.rgb = mix(rb.rgb, ra.rgb, pres); ra.a = mix(rb.a, ra.a, pres); rr = mix(rr2, rr, pres); // au loin : grande échelle seule
		float band = texture(w_noise, id == 10 ? vec2(wp.y / 74.0 + n4 * 0.12, 0.31 + p.x * 0.00004) : vec2(p.x * 0.8 + p.y * 0.6, wp.y * 1.7) / 210.0).r; if (id == 9) { float vk = smoothstep(0.12, 0.72, s1.a + nz.x * 0.3); ra.rgb = mix(ra.rgb, mix(ra.rgb, vec3(dot(ra.rgb, vec3(0.333))), 0.5) * vec3(0.40, 0.355, 0.345), vk); rr.x *= 1.0 - 0.18 * vk; } ra.rgb *= id == 10 ? mix(vec3(0.74, 0.66, 0.60), vec3(1.16, 1.10, 1.04), smoothstep(0.3, 0.7, band)) : vec3((0.84 + 0.36 * mc.g) * (0.80 + 0.40 * smoothstep(0.28, 0.72, band))); /* grandes taches : la texture ne se répète plus sur une haute paroi */
		if (snow > 0.05) { float led = smoothstep(0.42, 0.72, N.y + rn.y * 0.42 + (ra.a - 0.5) * 0.3 + nz.x * 0.2) * snow * smoothstep(0.62, 0.45, sl); ra.rgb = mix(ra.rgb, vec3(0.78, 0.82, 0.88), led); rr.x = mix(rr.x, 0.75, led); }
		else { float led = smoothstep(0.55, 0.8, N.y + rn.y * 0.35 + (0.5 - ra.a) * 0.3) * (s0.r + s0.b + s0.g) * 0.75 * (1.0 - 0.85 * pied); ra.rgb = mix(ra.rgb, vec3(0.085, 0.10, 0.035), led); }
		ra.rgb *= rroc.rgb; { float mo = max(rroc.a, 1.0 - smoothstep(chute.w * 0.4, chute.w * 1.25, length((wp - chute.xyz) * vec3(1.0, 0.36, 1.0)))) * (1.0 - snow) * smoothstep(0.30, 0.62, N.y * 0.55 + rn.y * 0.25 + (0.5 - ra.a) * 0.5 + nz.y * 0.5 + 0.16); ra.rgb = mix(ra.rgb, vec3(0.070, 0.098, 0.030) * (0.7 + 0.7 * ra.a), mo * 0.75); }
		float t = clamp(rk + (ra.a - grain) * 1.6 * rk * (1.0 - rk), 0.0, 1.0); t = rk > 0.995 ? 1.0 : smoothstep(0.15, 0.85, t); A.rgb = mix(A.rgb, ra.rgb, t); nw = mix(nw, rn * 1.25, t); ro = mix(ro, rr.x, t); ao = mix(ao, rr.y, t); grain = mix(grain, ra.a, t);
	}
	vec3 al = A.rgb * (0.78 + 0.30 * mc.r + 0.16 * n4) * mix(vec3(1.0), vec3(1.05, 1.0, 0.92), mc.g - 0.5);
	if (wp.y < -1.5) al = mix(al, vec3(0.46, 0.40, 0.29) * (0.72 + 0.45 * grain), smoothstep(-2.0, -8.0, wp.y + nz.x * 4.0) * smoothstep(-75.0, -45.0, wp.y) * (1.0 - 0.7 * rk) * (1.0 - raide)); // fond marin : même sable partout, sinon la limite de deux régions dessine un escalier dans l'eau
	al *= mix(1.0, 0.80 + 0.32 * ax.r, smoothstep(40.0, 400.0, dist));
	if (saison.x + saison.y + saison.z > 0.01) { // saisons : herbe jaunie, vert vif, ou neige qui tient par plaques puis partout
		vec3 sa = sais(p); float hb = clamp(s0.r + s0.g + s0.b, 0.0, 1.0) * (1.0 - rk); al *= mix(vec3(1.0), vec3(1.34, 0.98, 0.62), sa.y * hb * (0.55 + 0.45 * smoothstep(0.4, 0.6, nz.x + 0.5))); al *= mix(vec3(1.0), vec3(0.92, 1.12, 0.80), sa.z * hb);
		if (sa.x > 0.01) { float q = smoothstep(0.50, 0.80, N.y + (nz.x + n3 * 0.6) * 0.30 + (grain - 0.5) * 0.25) * smoothstep(1.02, 0.72, 1.0 - sa.x + (0.5 - ax.g) * 0.3 - nz.x * 0.5) * smoothstep(1.2, 3.0, wp.y + n3); al = mix(al, vec3(0.74, 0.79, 0.86) * (0.88 + 0.16 * grain), q * 0.94); ro = mix(ro, 0.75, q); nw *= 1.0 - 0.55 * q; snow = max(snow, q); }
	}
	if (glace > 0.02) { // glacier : neige sur le dessus, glace bleue striée dans les séracs et les crevasses
		float pe = smoothstep(0.10, 0.42, 1.0 - N.y + nz.x * 0.16 + n3 * 0.06), li = texture(w_noise, vec2((p.x * 0.6 + p.y) / 90.0, wp.y / 7.0)).r, l2 = texture(w_noise, vec2((p.x - p.y) / 6.0, wp.y / 34.0)).g;
		vec3 ic = mix(vec3(0.10, 0.30, 0.44), vec3(0.44, 0.68, 0.80), clamp(li * 0.75 + l2 * 0.5 - 0.1, 0.0, 1.0)); al = mix(al, mix(vec3(0.74, 0.80, 0.87) * (0.86 + 0.18 * grain), ic, pe), glace * 0.94); ro = mix(ro, mix(0.7, 0.24, pe), glace);
	}
	float sea = wp.y, damp = max(1.0 - smoothstep(0.15, 1.3, sea + nz.x * 1.2), smoothstep(6.0, -2.0, rd.b * 40.0 - 8.0) * 0.75), w = max(damp, wet * (0.55 + 0.45 * ax.g) * (1.0 - snow)); w = max(w, 0.95 * (1.0 - smoothstep(chute.w * 0.25, chute.w, length((wp - chute.xyz) * vec3(1.0, 0.42, 1.0)) + n3 * 34.0)));
	float pud = wet * smoothstep(0.62, 0.8, wet * 0.5 + ax.g * 0.45 + nz.x * 0.6 + (0.5 - grain) * 0.35) * smoothstep(0.03, 0.005, 1.0 - N.y) * (1.0 - snow); al *= mix(1.0, 0.56, w); ro = mix(ro, 0.42, w * 0.8); ro = mix(ro, 0.05, pud); nw *= 1.0 - pud * 0.95;
	float ns = mix(1.0, 0.45, smoothstep(60.0, 900.0, dist)); vec3 wn = normalize(N + nw * ns * 0.9);
	{ float vr = val_rose(wp.xz); if (vr > 0.0) { float pe = smoothstep(0.40, 0.66, texture(w_noise, wp.xz / 46.0).r) * smoothstep(0.55, 0.85, wn.y) * smoothstep(26.2, 27.0, wp.y), gr = smoothstep(0.50, 0.62, texture(w_noise, wp.xz / 1.9).r); al = mix(al, vec3(0.80, 0.50, 0.57), vr * pe * (0.12 + 0.55 * gr)); } } // pétales tombés
	{ vec2 sq = (wp.xz - vec2(4760.0, 210.0)) / vec2(470.0, 930.0); float sr = dot(sq, sq); if (sr < 1.6) { // Grand Salar : croûte de sel blanche en polygones, pellicule d'eau par endroits
		float n1s = texture(w_noise, wp.xz / 310.0).r, se = smoothstep(1.12, 0.86, sqrt(sr) + (n1s - 0.5) * 0.42 + (texture(w_noise, wp.xz / 23.0).g - 0.5) * 0.10) * smoothstep(0.965, 0.992, N.y) * smoothstep(3.0, 6.0, wp.y) * smoothstep(17.0, 12.5, wp.y) * (1.0 - smoothstep(0.35, 0.7, s1.g));
		if (se > 0.01) { vec2 q = wp.xz / 7.5 + (texture(w_noise, wp.xz / 37.0).rg - 0.5) * 1.1, iq = floor(q), fq = q - iq; float d1 = 9.0, d2 = 9.0; for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) { vec2 g = vec2(float(i), float(j)), o = fract(sin(vec2(dot(iq + g, vec2(127.1, 311.7)), dot(iq + g, vec2(269.5, 183.3)))) * 43758.5453) * 0.8 + 0.1 + g - fq; float d = dot(o, o); if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) d2 = d; }
			float px = length(fwidth(wp.xz)) / 7.5, bo = (1.0 - smoothstep(0.02 + px, 0.10 + px * 1.6, sqrt(d2) - sqrt(d1))) * clamp(0.22 / max(px, 0.001), 0.0, 1.0), gr = texture(w_noise, wp.xz / 1.7).r, film = smoothstep(0.60, 0.70, texture(w_noise, wp.xz / 520.0 + 0.31).g + (n1s - 0.5) * 0.10) * se;
			vec3 sl_ = mix(vec3(0.70, 0.675, 0.63), vec3(0.80, 0.79, 0.765), gr) * mix(0.95, 1.05, bo); sl_ = mix(sl_, vec3(0.74, 0.66, 0.60), smoothstep(0.52, 0.72, texture(w_noise, wp.xz / 88.0).b) * 0.35); al = mix(al, sl_ * mix(1.0, 0.62, film), se); ro = mix(ro, mix(0.72, 0.05, film), se); wn = normalize(mix(wn, N, se * (0.75 + 0.25 * film))); pud = max(pud * (1.0 - se), film); } } }
	al *= sous_lum(wp, wn.y); ALBEDO = cecr(al); NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz); ROUGHNESS = clamp(ro + 0.04, 0.04, 1.0); float sp_t = 0.32; vec3 rf_t = vec3(0.0);
#ifdef HQ
	if (miroir_on > 0.01 && pud > 0.05) rf_t = reflet(wp, wn, SCREEN_UV, 0.0, pud, pud, clamp(dot(NORMAL, VIEW), 0.0, 1.0), ign(FRAGCOORD.xy + jit), sp_t);
#endif
	SPECULAR = sp_t; AO = ao * mix(1.0, ax.r, 0.85); ao_l = AO; AO_LIGHT_AFFECT = 0.25; EMISSION = cecr(al * lamp_light(wp, wn.y) + rf_t);
#ifdef HQ
	csh = cloud_shadow(wp) * OMBRE_MONT(wp);
#endif
}

void light() {
	float nl = max(dot(NORMAL, LIGHT), 0.0), at = ATTENUATION * (LIGHT_IS_DIRECTIONAL ? csh : 1.0); vec3 e = nl * at * LIGHT_COLOR; vec3 di = e / PI;
	vec3 h = normalize(LIGHT + VIEW); float nh = max(dot(NORMAL, h), 0.0), r = ROUGHNESS * ROUGHNESS, r2 = r * r, d = nh * nh * (r2 - 1.0) + 1.0, lh = max(dot(LIGHT, h), 0.0); vec3 sp = e * (r2 / (PI * d * d)) * (0.03 + 0.97 * pow(1.0 - lh, 5.0)) * 0.25 / max(lh * lh * (r + 0.5), 0.1); ECLAIRE(di, sp)
}
