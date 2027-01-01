// Matières des personnages. CUSTOM2 : r occlusion, a matière. lp/ln : position et normale en pose de repos.
#include "res://shaders/world.gdshaderinc"
uniform vec3 teintes[16] : source_color; // tableau : jamais converti par le moteur, donc déjà linéaire sur les deux rendus (pas de clin)
uniform vec3 tete = vec3(0.0, 1.65, 0.0);
uniform float rat = 0.0;
uniform float cabine = 0.0; // lumière qui rebondit dans un habitacle fermé
uniform float ech = 1.0; // agrandissement de la tête
uniform float cuir_ = 0.0; // veste : 0 toile, 1 cuir
uniform float motif = 0.0; // 0 uni, 1 bandes, 2 empiècement, 3 camouflage
varying vec3 lp; varying vec3 ln; varying flat int mt; varying flat float graine; varying float ao_; varying flat vec3 cTop; varying flat vec3 cPant; varying flat vec3 cPeau; varying flat vec3 cHair;
float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float hv(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
vec3 tri(vec3 p, vec3 n, float s) { vec3 w = pow(abs(n), vec3(4.0)); w /= w.x + w.y + w.z; return texture(w_noise, p.zy * s).rgb * w.x + texture(w_noise, p.xz * s).rgb * w.y + texture(w_noise, p.xy * s).rgb * w.z; }
#ifdef HABITS
uniform vec3 robe_c[16] : source_color; uniform float robe_t[16]; uniform float motif_h = 0.0; uniform float motif_b = 0.0; uniform float coupe = 0.0; uniform float ourlet = 9.0; varying float zo_; // garde-robe : couleur et tissu des matières 16 à 31, motifs (garderobe.gd) ; zo_ : 1 sur les manches
bool bit(float m, float b) { return mod(floor(m / b + 0.001), 2.0) > 0.5; }
float bord(float d, float px) { return clamp(0.5 - d / max(px, 0.0004), 0.0, 1.0); } // d < 0 dedans
#endif
float trait(float d, float w) { return 1.0 - smoothstep(w * 0.5, w, abs(d)); }
void matiere(inout vec3 n, vec3 V, mat3 mv, out vec3 al, out float ro, out float sp, out float me, out float cc, out vec3 em) {
	float nv = clamp(dot(n, V), 0.0, 1.0), px = length(fwidth(lp)); vec3 t = tri(lp, ln, 1.7), t2 = tri(lp, ln, 9.0), t3 = tri(lp, ln, 31.0); al = vec3(0.5); ro = 0.8; sp = 0.4; me = 0.0; cc = 0.0; em = vec3(0.0); vec3 q = (lp - tete) / ech; float fin = 1.0 - smoothstep(0.0008, 0.004, px);
	vec3 bn = (t2 - 0.5); float bs = 0.0; if (mt == 1 || mt == 2 || mt == 10 || mt == 13) bn = (t3 - 0.5) * (rat > 0.5 ? 0.4 : 1.0);
	if (mt == 0) { al = cPeau; float rouge = exp(-dot((q - vec3(0.0, -0.018, -0.10)) / vec3(0.055, 0.022, 0.05), (q - vec3(0.0, -0.018, -0.10)) / vec3(0.055, 0.022, 0.05))); al *= 0.92 + 0.16 * t.r; al = mix(al, al * vec3(1.12, 0.80, 0.76), rouge * 0.6 + smoothstep(0.07, 0.08, abs(q.x)) * 0.3); ro = 0.50 + 0.1 * t2.g; sp = 0.42; bs = 0.10;
		if (rat < 0.5 && q.z < -0.05 && q.y > -0.115) { // visage peint : sourcils, yeux, lèvres
			vec2 b = vec2(abs(q.x), q.y); float s = trait(b.y - (0.0262 - pow(max(b.x - 0.030, 0.0) * 11.0, 2.0) * 0.040), 0.0062) * smoothstep(0.010, 0.017, b.x) * smoothstep(0.052, 0.044, b.x); al = mix(al, cHair * 0.8, s * (0.50 + 0.5 * t3.r));
			vec2 o = vec2(b.x - 0.031, b.y - 0.0042); float ha = 0.0056 * sqrt(max(1.0 - pow(o.x / 0.0152, 2.0), 0.0)), oe = smoothstep(ha + 0.0004, ha - 0.0004, abs(o.y - 0.0006)) * step(abs(o.x), 0.0152); al *= 1.0 - 0.45 * smoothstep(0.021, 0.010, length(o * vec2(0.80, 1.5))); vec3 ir = h1(graine * 5.3) > 0.7 ? vec3(0.09, 0.14, 0.18) : vec3(0.060, 0.030, 0.014); float r = length(o - vec2(-0.0006, 0.0008)); vec3 ey = mix(vec3(0.40, 0.375, 0.36), ir * (0.5 + t3.r), smoothstep(0.0062, 0.0056, r)); ey = mix(ey, vec3(0.003), smoothstep(0.0026, 0.0021, r)); ey *= 1.0 - 0.65 * smoothstep(0.0, 0.0050, o.y); al = mix(al, ey, oe); ro = mix(ro, 0.08, oe); sp = mix(sp, 0.65, oe); float cil = trait(o.y - 0.0006 - ha, 0.0019) * step(abs(o.x), 0.0162); al = mix(al, vec3(0.012, 0.009, 0.008), cil * 0.85); al = mix(al, al * 0.6, trait(o.y - 0.0006 - ha - 0.0042, 0.0016) * step(abs(o.x), 0.013) * 0.6); bs *= 1.0 - oe;
			float l = smoothstep(0.0215, 0.0165, b.x) * smoothstep(0.0100, 0.0072, abs(q.y + 0.0612)); al = mix(al, al * vec3(0.88, 0.60, 0.58), l * 0.75); ro = mix(ro, 0.38, l); al *= 1.0 - 0.60 * trait(q.y + 0.0607 + b.x * b.x * 3.0, 0.0018) * smoothstep(0.024, 0.018, b.x); al *= 1.0 - 0.55 * smoothstep(0.0036, 0.0016, length((vec2(b.x, q.y) - vec2(0.0065, -0.0365)) * vec2(1.0, 1.6))); if (graine > 0.55) al = mix(al, mix(al, cHair, 0.45), smoothstep(-0.034, -0.050, q.y - b.x * 0.35) * (0.45 + 0.55 * t3.b) * (1.0 - l)); } }
	else if (mt == 1) { al = cTop; ro = mix(0.90, 0.46, cuir_); sp = mix(0.25, 0.5, cuir_); bs = mix(0.30, 0.16, cuir_); float x = abs(lp.x);
		if (motif > 0.5 && motif < 1.5) al = mix(al, (teintes[10]), smoothstep(0.004, 0.0, abs(lp.y - tete.y + 0.36) - 0.028)); else if (motif > 1.5 && motif < 2.5) al = mix(al, (teintes[10]), step(tete.y - 0.33, lp.y)); else if (motif > 2.5) { float c = tri(lp, ln, 1.1).g; al = mix(al, (teintes[10]), smoothstep(0.50, 0.52, c)); al = mix(al, al * 0.35, smoothstep(0.58, 0.60, tri(lp + 3.0, ln, 1.3).r)); }
		if (rat < 0.5) { float mo = floor(graine * 5.0); if (mo == 1.0) al = mix(al, vec3(0.72), step(0.5, fract(lp.y * 22.0)) * 0.55); else if (mo == 2.0) al *= 0.72 + 0.5 * step(0.5, fract(lp.x * 14.0)) * step(0.5, fract(lp.y * 14.0)) + 0.18 * step(0.5, fract(lp.x * 14.0)); }
		float co = max(trait(x - 0.128, 0.0016), trait(lp.y - (tete.y - 0.345), 0.0016) * step(x, 0.16)) * fin * step(rat, 0.5); al *= 1.0 - 0.45 * co; al *= (0.86 + 0.26 * t.g) * (1.0 - 0.10 * fin * (0.5 + 0.5 * sin(lp.y * 2600.0) * sin((lp.x + lp.z) * 2600.0)) * (1.0 - cuir_)); al += pow(1.0 - nv, 4.0) * 0.10 * (cTop + 0.1) * (1.0 - cuir_); }
	else if (mt == 2) { al = cPant; ro = 0.92; sp = 0.22; bs = 0.35; float u = fract((lp.x + lp.z + lp.y * 1.6) * 520.0); al *= (0.84 + 0.30 * t.r) * mix(1.0, 0.82 + 0.34 * u, fin); al *= 1.0 + 0.30 * smoothstep(0.10, 0.0, abs(lp.y - 0.55)) * smoothstep(0.02, -0.06, lp.z) * t.g; float co = trait(ln.z, 0.045) * fin * step(0.03, abs(lp.x)); al *= 1.0 - 0.35 * co; al += pow(1.0 - nv, 4.0) * 0.07 * cPant; }
	else if (mt == 3) { al = (teintes[3]); if (rat < 0.5) al = mix(vec3(0.62), vec3(0.03), step(0.35, h1(graine * 9.7))) * (h1(graine * 3.1) > 0.8 ? vec3(0.9, 0.25, 0.2) : vec3(1.0)); al *= 0.9 + 0.2 * t.g; ro = 0.55; bs = 0.12; float la = trait(fract(lp.z * 62.0) - 0.5, 0.16) * smoothstep(0.018, 0.013, abs(abs(lp.x) - 0.108)) * step(-0.115, lp.z) * step(lp.z, -0.045) * step(0.045, lp.y) * fin * step(rat, 0.5); al = mix(al, vec3(0.75), la); if (rat > 0.5) { float ta = smoothstep(0.0015, -0.0015, 0.050 - lp.z + (lp.y - 0.05) * 0.30) * step(0.034, lp.y); al = mix(al, teintes[10] * 1.4, ta); float bo = lp.z + 0.080 + 0.30 * (lp.y - 0.03); al *= 1.0 - 0.45 * fin * max(trait(bo, 0.0014), trait(bo - 0.0045, 0.0010) * step(0.4, fract(lp.x * 260.0))); al *= 1.0 - 0.10 * fin * step(0.55, t3.r); } }
	else if (mt == 4) { al = rat > 0.5 ? vec3(0.47, 0.46, 0.43) : vec3(0.68, 0.67, 0.64); ro = 0.75; al *= 1.0 - 0.25 * step(0.5, fract(lp.z * 90.0)) * step(lp.y, 0.022) * fin; }
	else if (mt == 5) { al = cHair; float s = texture(w_noise, vec2(atan(q.x, -q.z) * 2.4, q.y * 0.7)).g, s2 = texture(w_noise, vec2(atan(q.x, -q.z) * 7.0, q.y * 1.1)).r; al *= 0.55 + 0.9 * s; ro = 0.42 + 0.2 * s2; sp = 0.45; n = normalize(n + (mv * vec3(s2 - 0.5, 0.0, s - 0.5)) * 0.55); }
	else if (mt == 6) { vec3 c = rat > 0.5 ? vec3(0.0455, 0.0165, -0.0760) : vec3(0.031, 0.005, -0.0735); vec3 e = vec3(abs(q.x), q.y, q.z) - c; vec3 dir = normalize(rat > 0.5 ? vec3(0.62, 0.10, -0.78) : vec3(0.03, -0.03, -1.0)); float r = length(normalize(e) - dir); if (rat > 0.5) { al = mix(vec3(0.004), (teintes[6]) * (0.4 + 0.8 * t2.r), smoothstep(0.50, 0.58, r) * smoothstep(1.02, 0.92, r)); al = mix(al, vec3(0.02, 0.012, 0.01), smoothstep(0.95, 1.05, r)); } else { vec3 ir = h1(graine * 5.3) > 0.7 ? vec3(0.10, 0.17, 0.22) : vec3(0.09, 0.045, 0.02); al = vec3(0.56, 0.54, 0.52); al = mix(ir * (0.6 + t2.r), al, smoothstep(0.42, 0.47, r)); al = mix(vec3(0.004), al, smoothstep(0.17, 0.20, r)); al *= 1.0 - 0.4 * smoothstep(0.004, 0.011, e.y); } ro = 0.05; sp = 0.6; cc = 1.0; }
	else if (mt == 7) { float d = clamp(ln.y * 0.5 + 0.5, 0.0, 1.0); al = mix((teintes[7]) * 1.55 + 0.03, (teintes[7]), smoothstep(0.18, 0.55, d + (t.r - 0.5) * 0.3)); al *= 0.55 + 0.8 * t2.r * t.g * 1.6; al = mix(al, (teintes[7]) * 1.9 + 0.06, smoothstep(0.030, 0.0, abs(q.z + 0.178) - 0.02) * smoothstep(-0.02, -0.05, q.y) * 0.30); ro = 0.85; sp = 0.25; bs = 0.5; al *= 1.0 - 0.6 * smoothstep(0.024, 0.016, length(vec3(abs(q.x), q.y, q.z) - vec3(0.0475, 0.0165, -0.0770))); }
	if (mt == 7 && lp.y < 1.30) { bs = 0.16; al = mix(al, teintes[7] * 1.15, 0.55); }
	if (mt == 8) { al = (teintes[8]); al *= 0.82 + 0.3 * t.r; ro = 0.58; sp = 0.4; bs = 0.12; if (lp.z > 0.05 && lp.y < tete.y - 0.2) { float a = (lp.z - lp.y * 0.75) * 420.0; al *= 1.0 - 0.22 * (0.5 + 0.5 * sin(a)) * fin; al *= mix(vec3(1.0), vec3(0.72, 0.62, 0.60), smoothstep(0.1, 0.9, lp.z)); } else if (length(q - vec3(0.0, -0.0245, -0.196)) < 0.018) { al *= vec3(0.75, 0.55, 0.55); ro = 0.28; bs = 0.25; } else if (rat > 0.5 && q.y > 0.03) { float de = smoothstep(-0.1, 0.4, ln.z), ce = length((vec2(abs(q.x), q.y) - vec2(0.083, 0.088)) / vec2(0.050, 0.058)); float ve = smoothstep(0.62, 0.74, tri(lp, ln, 3.2).g); al *= mix(1.0, 0.62, smoothstep(0.75, 0.1, ce) * (1.0 - de)); al = mix(al, al * vec3(0.90, 0.62, 0.62), ve * 0.55); al = mix(al, teintes[7] * 1.5 + 0.04, de * 0.62); em = vec3(0.0); } }
	else if (mt == 9) { al = vec3(0.70, 0.69, 0.66); me = 1.0; ro = 0.28; al *= 1.0 - 0.5 * step(0.5, fract(lp.y * 260.0)) * fin; }
	else if (mt == 10) { al = (teintes[10]); ro = 0.88; bs = 0.3; al *= 0.85 + 0.3 * t.g; { float an = lp.y < tete.y - 0.5 && abs(lp.x) > 0.17 ? atan(abs(lp.x) - 0.25, lp.z + 0.03) * 9.0 : atan(lp.x, lp.z) * 38.0; al *= 1.0 - 0.45 * smoothstep(0.35, 0.65, abs(fract(an) - 0.5) * 2.0) * step(0.5, rat) * (1.0 - smoothstep(0.002, 0.008, px)); } }
	else if (mt == 11) { al = rat > 0.5 ? vec3(0.66, 0.46, 0.20) : vec3(0.72, 0.62, 0.38); ro = 0.25; cc = 0.6; }
	else if (mt == 12) { al = vec3(0.42); ro = 0.5; }
	else if (mt == 13) { al = (teintes[13]); ro = 0.62; bs = 0.2; al *= 0.85 + 0.3 * t.g; float co = trait(lp.y - 0.86, 0.004) * fin; al *= 1.0 - 0.3 * co; }
	else if (mt == 14) { al = vec3(0.01, 0.012, 0.016); ro = 0.04; sp = 0.7; cc = 1.0; }
	else if (mt == 15) { al = (teintes[15]); ro = 0.22; cc = 1.0; al = mix(al, (teintes[14]), smoothstep(0.013, 0.011, abs(q.x))); }
#ifdef HABITS
	else if (mt >= 16) {
		int i = mt - 16; int j = i; float k = 0.0, x = abs(lp.x), y = lp.y, li = 0.0, me2 = 0.0, cr = 0.0; bool av = lp.z < 0.0, ex = ln.x * sign(lp.x) > 0.0; // k : part de la seconde couleur, li : coutures, me2 : métal, cr : creux du matelassage
		if (i == 0) { j = 1; float zc = y > 1.065 ? mix(0.03, 0.02, clamp((y - 1.065) / 0.27, 0.0, 1.0)) : mix(-0.005, 0.03, clamp((y - 0.82) / 0.245, 0.0, 1.0)), zl = mix(0.022, -0.004, clamp((y - 0.09) / 0.5, 0.0, 1.0));
			if (bit(motif_h, 1.0)) { k = max(k, smoothstep(0.42, 0.58, zo_)); li = max(li, trait(zo_ - 0.36, 0.10)); }
			if (bit(motif_h, 2.0)) { float s = abs(lp.z - zc); if ((zo_ > 0.5 && ex) || y > 1.31) { k = max(k, bord(s - 0.0150, px)); li = max(li, trait(s - 0.0175, 0.0012)); } }
			if (bit(motif_h, 4.0) && zo_ < 0.5) { float s = abs(y - 1.165); k = max(k, max(bord(s - 0.030, px), bord(abs(s - 0.042) - 0.004, px))); }
			if (bit(motif_h, 8.0)) { float s = 1.232 + 0.05 * smoothstep(0.0, 0.16, x) - y; k = max(k, bord(s, px)); li = max(li, trait(s + 0.004, 0.0013)); }
			if (bit(motif_h, 256.0)) k = max(k, bord(abs(fract(y * 24.0) - 0.5) / 24.0 - 0.0062, px));
			if (bit(motif_h, 128.0) && y < 0.95 && zo_ < 0.5 && ex) { float s = abs(lp.z - zl); k = max(k, bord(s - 0.0150, px)); li = max(li, trait(s - 0.0175, 0.0012)); }
			if (bit(motif_h, 64.0) && ((zo_ > 0.25 && y > 1.16) || y > 1.275 || (zo_ > 0.5 && y > 1.01 && y < 1.10))) cr = max(cr, 1.0 - smoothstep(0.0, 0.0030, abs(fract((y + 0.25 * x) * 62.0) - 0.5) / 62.0));
			if (bit(motif_h, 512.0) && av && zo_ < 0.4) { vec2 a = vec2(x - 0.078, y - 0.990), d = normalize(vec2(0.030, 0.085)); float u = clamp(dot(a, d), 0.0, 0.088), e = length(a - d * u); li = max(li, trait(e - 0.0055, 0.0014)); me2 = max(me2, 0.0); cr = max(cr, bord(e - 0.0016, px)); }
			if (bit(motif_h, 16.0) && av && y > (motif_h > 127.0 ? 0.905 : 0.70) && y < 1.40) { float s = abs(lp.x); li = max(li, trait(s - 0.0135, 0.0013)); cr = max(cr, 0.7 * trait(s - 0.0065, 0.0022)); me2 = bord(s - 0.0036, px); }
			if (bit(motif_h, 32.0) && av && zo_ < 0.4) { li = max(li, trait(lp.x - 0.0170, 0.0014)); float e = length(vec2(lp.x, (fract(y / 0.064) - 0.5) * 0.064)); if (y > 0.92 && y < 1.33) me2 = bord(e - 0.0062, px); } }
		else if (i == 4 || i == 1 && motif_b < 0.5 && y < 0.88) { j = i == 4 ? 5 : 1; float zl = mix(0.022, -0.004, clamp((y - 0.09) / 0.5, 0.0, 1.0));
			if (i == 4 && bit(motif_b, 1.0) && ex) { float s = abs(lp.z - zl); k = max(k, max(bord(s - 0.0055, px), bord(abs(s - 0.0150) - 0.0035, px))); }
			if (i == 1 || bit(motif_b, 2.0)) { if (av) { float s = (y - 0.905) + (x - 0.10) * 1.5; if (x > 0.075 && y > 0.80) { li = max(li, trait(s, 0.0014)); cr = max(cr, trait(s + 0.0035, 0.0018)); } } else { vec2 b = abs(vec2(x - 0.075, y - 0.835)) - vec2(0.040, 0.046); float s = max(b.x, b.y); li = max(li, trait(s, 0.0014)); } }
			if (i == 4 && bit(motif_b, 4.0) && av) { float s = max(abs(y - 0.50) - 0.085, abs(x - 0.10) - 0.052); li = max(li, trait(s, 0.0016)); if (s < 0.0) cr = max(cr, 0.8 * trait((fract(y * 24.0) - 0.5) / 24.0, 0.0034)); }
			if (i == 4 && bit(motif_b, 8.0) && ex && x > 0.150) { float s = abs(y - 0.698); if (abs(lp.z) < 0.052) { li = max(li, trait(s - 0.002, 0.0014)); cr = max(cr, trait(s, 0.0026)); } }
			if (y > 0.05) li = max(li, 0.7 * trait(ln.z, 0.05) * step(0.03, x)); }
		al = mix(robe_c[i], robe_c[j], k); int f = int((k > 0.5 ? robe_t[j] : robe_t[i]) + 0.5); vec3 base = al; float nap = pow(1.0 - nv, 4.0);
		if (f == 0) { ro = 0.92; sp = 0.22; bs = 0.30; al *= (0.88 + 0.22 * t.g) * (1.0 - 0.10 * fin * (0.5 + 0.5 * sin(y * 2600.0) * sin((lp.x + lp.z) * 2600.0))); al += nap * 0.10 * (base + 0.08); }
		else if (f == 1) { ro = 0.92; sp = 0.22; bs = 0.35; float u = fract((lp.x + lp.z + y * 1.6) * 520.0); al *= (0.80 + 0.36 * t.r) * mix(1.0, 0.82 + 0.34 * u, fin); al += nap * 0.07 * base; }
		else if (f == 2) { float g = t3.g * 0.6 + t2.r * 0.4; ro = 0.36 + 0.22 * g; sp = 0.5; bs = 0.34; al *= 0.78 + 0.40 * g; al = mix(al, al * 1.5 + 0.010, smoothstep(0.52, 0.72, t.r) * 0.35); }
		else if (f == 3) { ro = 0.40 + 0.10 * t2.g; sp = 0.45; bs = 0.22; vec2 q2 = fract(vec2(lp.x + lp.z, y) * 210.0); al *= (0.90 + 0.18 * t.g) * (1.0 - 0.07 * fin * step(0.86, max(q2.x, q2.y))); al += nap * 0.06; }
		else if (f == 4) { ro = 0.97; sp = 0.12; bs = 0.75; al *= 0.72 + 0.55 * t3.g; al *= 1.0 - 0.14 * fin * (0.5 + 0.5 * sin(y * 1500.0)); al += nap * 0.16 * (base + 0.05); }
		else if (f == 5) { ro = 0.92; sp = 0.2; bs = 0.25; al *= 0.88 + 0.24 * t.g; float an = y < 0.35 ? atan(x - 0.106, lp.z - 0.015) * 9.0 : (x > 0.17 && y < 1.0 ? atan(x - 0.25, lp.z + 0.03) * 9.0 : atan(lp.x, lp.z - 0.012) * 38.0); al *= 1.0 - 0.42 * smoothstep(0.35, 0.65, abs(fract(an) - 0.5) * 2.0) * (1.0 - smoothstep(0.002, 0.008, px)); }
		else if (f == 6) { ro = 0.30; me = 1.0; }
		else if (f == 7) { ro = 0.72; sp = 0.35; bs = 0.10; al *= 0.92 + 0.14 * t.g; }
		else if (f == 8) { ro = 0.98; sp = 0.10; bs = 1.30; al *= 0.55 + 0.75 * t2.g * (0.6 + 0.8 * t3.r); al += nap * 0.18 * base; }
		else if (f == 9) { ro = 0.94; sp = 0.18; bs = 0.40; al *= 0.80 + 0.34 * t.g + 0.12 * (t3.r - 0.5); al *= 1.0 - 0.08 * fin * step(0.5, fract((lp.x + lp.z) * 900.0)) * step(0.5, fract(y * 900.0)); al += nap * 0.10 * base; }
		else { ro = 0.66; sp = 0.32; bs = 0.24; al *= (0.92 + 0.14 * t.g) * (1.0 - 0.08 * fin * step(0.5, fract((lp.x + lp.z + y) * 640.0))); al += nap * 0.05 * base; }
		bn = (t3 - 0.5) * (f == 8 ? 1.0 : 0.55); float dash = f == 6 ? 0.0 : step(0.32, fract((y + x) * 230.0)); al = mix(al, al * 0.60 + 0.035 * dash, li * fin * 0.75); al *= 1.0 - 0.62 * cr * (1.0 - smoothstep(0.003, 0.010, px));
		if (me2 > 0.001) { vec3 mc = robe_c[3]; float de = bit(motif_h, 16.0) ? 0.55 + 0.45 * step(0.45, fract(y * 330.0)) : 0.75 + 0.35 * smoothstep(-0.006, 0.006, (fract(y / 0.064) - 0.5) * 0.064); al = mix(al, mc * mix(0.8, de, fin), me2); me = me2 * 0.9; ro = mix(ro, 0.32, me2); bs *= 1.0 - me2; } }
#endif
	n = normalize(n + mv * bn * bs * (0.35 + 0.65 * fin)); float w = wet * smoothstep(-0.2, 0.7, ln.y); al *= 1.0 - w * 0.35; ro = mix(ro, 0.35, w * 0.6);
}
