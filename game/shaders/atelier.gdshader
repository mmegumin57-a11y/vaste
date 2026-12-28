shader_type spatial;
render_mode unshaded;
#include "res://shaders/couleur.gdshaderinc"
// Atelier du Garage Hélios. Lumière précalculée (tools/blender/atelier_decor.py) : RVB = tubes, alpha = jour qui entre par la porte. Sol avec miroir plan, ombre douce et néon de la voiture calculés ici.
uniform int genre = 0; // 0 grandes pièces (lumière dans une image), 1 petites pièces (lumière aux sommets), 2 sol, 3 plateau tournant
uniform sampler2D lumiere : filter_linear, repeat_disable;
uniform sampler2D reflets : filter_linear_mipmap, repeat_enable;
uniform sampler2D images : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D miroir : filter_linear, repeat_disable;
uniform vec3 tubes = vec3(1.0); // trois zones, de gauche à droite
uniform vec3 jour = vec3(1.0);
uniform vec4 sol_uv = vec4(0.0286, 0.0286, 0.316, 0.244); // échelle, décalage : position au sol -> image de lumière
uniform vec4 caisse = vec4(0.9, 2.1, 0.14, 0.0); // demi-largeur, demi-longueur, garde au sol, cap
uniform float haut_c = 1.2;
uniform vec4 voisin = vec4(0.0); // voiture garée : x, z, cap, présence
uniform vec3 neon = vec3(0.0);
uniform vec3 halo = vec3(0.0); // contre-jours de l'invocation
varying vec3 wp; varying vec3 lp;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
const int NB = 20;
#else
const int NB = 8;
#endif
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float br(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
float fb(vec2 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 3; i++) { s += a * br(p); p = p * 2.03 + 7.1; a *= 0.55; } return s; }
float trait(float d, float l) { float w = fwidth(d) + 1e-5; return smoothstep(l + w, l, abs(d)) * clamp(l / w * 1.4, 0.0, 1.0); }
vec3 dec(vec3 c, float m) { return pow(c, vec3(2.2)) * m; }
vec3 pano(vec3 d, float lod) { vec4 t = textureLod(reflets, vec2(0.5 + atan(d.x, -d.z) / TAU, acos(clamp(d.y, -1.0, 1.0)) / PI), lod); return dec(t.rgb, 20.0) * dot(tubes, vec3(0.3333)) + min(dec(t.aaa, 20.0), vec3(1.1)) * jour; }
vec2 tourne(vec2 p, float a) { float c = cos(a), s = sin(a); return vec2(c * p.x - s * p.y, s * p.x + c * p.y); }
float cache(vec2 p, vec2 h, float y0, float y1) { // part du ciel cachée à un point du sol par une boîte posée au-dessus
	float s = 0.0; // face du dessous
	vec3 a = normalize(vec3(-h.x - p.x, y0, -h.y - p.y)), b = normalize(vec3(h.x - p.x, y0, -h.y - p.y)), c = normalize(vec3(h.x - p.x, y0, h.y - p.y)), d = normalize(vec3(-h.x - p.x, y0, h.y - p.y));
	s += acos(clamp(dot(a, b), -1.0, 1.0)) * normalize(cross(a, b)).y + acos(clamp(dot(b, c), -1.0, 1.0)) * normalize(cross(b, c)).y + acos(clamp(dot(c, d), -1.0, 1.0)) * normalize(cross(c, d)).y + acos(clamp(dot(d, a), -1.0, 1.0)) * normalize(cross(d, a)).y; s = abs(s) / TAU;
	vec2 e = max(abs(p) - h, vec2(0.0)); float r = length(e); return clamp(max(s, 0.42 * (1.0 - r / sqrt(r * r + (y1 - y0) * (y1 - y0) * 0.45)) * step(0.0001, r)), 0.0, 1.0); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - vec3(0.0, 3000.0, 0.0); lp = VERTEX; }
void fragment() {
	int m = genre == 3 ? 2 : int(floor(COLOR.a * 255.0 / 8.0 + 0.01)); vec3 al = genre == 3 ? clin(texture(images, vec2(0.5 - lp.x / 7.4, 0.5 - lp.z / 7.4)).rgb) : dec(COLOR.rgb, 1.0);
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), V = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz), a = abs(n); vec2 q = a.y > 0.6 ? wp.xz : (a.x > a.z ? wp.zy : wp.xy);
	vec3 L, lj, em = vec3(0.0); float ro = 0.5, me = 0.0, kf = 1.0;
	if (genre == 1) { L = dec(UV2.xxx, 8.0) * vec3(1.0, 0.975, 0.94); lj = dec(UV2.yyy, 8.0); } else { vec4 t = texture(lumiere, genre >= 2 ? wp.xz * sol_uv.xy + sol_uv.zw : UV2); L = dec(t.rgb, 8.0); lj = dec(t.aaa, 8.0); }
	float zone = wp.x < -1.6 ? tubes.x : (wp.x < 1.6 ? tubes.y : tubes.z), kt = dot(tubes, vec3(0.3333));
	if (m == 0) { float g = fb(q * 2.2), g2 = br(q * 34.0); al *= 0.86 + 0.20 * g + 0.015 * g2; ro = 0.7; kf = 0.35; } // plâtre peint
	else if (m == 1 || m == 13) { al *= 0.72 + 0.5 * fb(q * 1.6); al *= 0.90 + 0.2 * br(q * 22.0); kf = 0.0; }
	else if (m == 3) { al *= 0.94 + 0.10 * fb(q * 3.0); ro = 0.42; }
	else if (m == 4) { me = 0.55; ro = 0.40; al *= 0.88 + 0.2 * br(q * vec2(3.0, 60.0)); }
	else if (m == 5) { ro = 0.62; kf = 0.7; }
	else if (m == 6) { float x = q.x / 0.16, k = floor(x); al *= 0.72 + 0.5 * br(vec2(q.x * 7.0 + k * 9.0, q.y * 70.0)) * (0.8 + 0.4 * h21(vec2(k, 3.0))); al *= 1.0 - 0.5 * trait(fract(x) - 0.5, 0.004); ro = 0.38; }
	else if (m == 8) ro = 0.14;
	else if (m == 9) kf = 0.3;
	else if (m == 10) { al = clin(texture(images, UV).rgb) * 0.9; ro = 0.45; }
	else if (m == 14) { me = 0.9; ro = 0.20; }
	else if (m == 17) { vec2 c = fract(q / 0.045) - 0.5; float w = fwidth(q.x) / 0.045; al *= 1.0 - 0.75 * mix(smoothstep(0.17 + w, 0.17 - w, length(c)), 0.09, clamp(w * 1.6, 0.0, 1.0)); ro = 0.45; }
	if (m == 7) em = al * 6.5 * zone; // tubes
	else if (m == 11) em = al * vec3(1.0, 0.72, 0.42) * 3.4 * kt; // enseigne
	else if (m == 16) em = clin(texture(images, UV).rgb) * 1.5 * kt;
	vec3 c;
	if (m == 2) { // résine du sol : éclats, joints de dalle, usure
		float g = fb(wp.xz * 0.8), r = length(wp.xz); vec3 F0 = vec3(0.045);
		if (genre == 2) { float e = h21(floor(wp.xz * 70.0)), w = fwidth(wp.x) * 70.0; al *= (0.86 + 0.24 * g) * (1.0 + mix(0.30 * (step(0.90, e) - step(e, 0.10)), 0.0, clamp(w, 0.0, 1.0))); vec2 j = (fract((wp.xz + vec2(11.0, 8.5)) / vec2(5.5, 5.0) + 0.5) - 0.5) * vec2(5.5, 5.0); al *= 1.0 - 0.6 * max(trait(j.x, 0.005), trait(j.y, 0.005)); ro = 0.16 + 0.16 * g; }
		else { al *= 0.85; ro = 0.13 + 0.12 * g; }
		if (genre == 2) { float d = min(min(abs(wp.x + 9.15), abs(wp.x + 5.05)), 9.0), z = wp.z; float b = max(step(d, 0.05) * step(-6.1, z) * step(z, -1.95), step(-9.2, wp.x) * step(wp.x, -5.0) * step(min(abs(z + 6.05), abs(z + 2.0)), 0.05)); al = mix(al, vec3(0.72, 0.42, 0.03) * (0.8 + 0.3 * g), b * smoothstep(0.24, 0.40, fb(wp.xz * 5.0) + 0.12)); } // marquage du poste de levage
		vec2 p = tourne(wp.xz, caisse.w); float o = r < 9.5 && caisse.x > 0.01 ? cache(p, caisse.xy, caisse.z, haut_c) : 0.0;
		if (voisin.w > 0.5) o = max(o, cache(tourne(wp.xz - voisin.xy, voisin.z), vec2(0.86, 2.05), 0.15, 1.2));
		L *= (1.0 - 0.96 * o) * kt; lj *= 1.0 - 0.96 * o;
		if (neon.x + neon.y + neon.z > 0.0) { vec2 e = abs(p) - caisse.xy * vec2(0.92, 0.80); float d = length(max(e, vec2(0.0))) + 0.35 * min(max(e.x, e.y), 0.0); al = max(al, vec3(0.05)); L += neon * (d > 0.0 ? 1.0 / (1.0 + 14.0 * d * d + 3.0 * d) * exp(-1.1 * d) : 1.0) * 2.6; }
		L += halo * exp(-r * r * 0.05);
		c = al * (L + lj * jour);
		float nv = clamp(V.y, 0.0, 1.0), F = 0.045 + 0.80 * pow(1.0 - nv, 5.0); vec2 b = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y); vec3 s = vec3(0.0); float w = 0.0, gr = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		for (int i = 0; i < NB; i++) { float t = (float(i) + gr) / float(NB), an = (t * 2.4 + gr) * 6.2832, k = 1.0 - 0.5 * t; vec2 of = vec2(cos(an), sin(an) * 1.9) * t * (0.002 + 0.030 * ro); vec3 z = min(clin(textureLod(miroir, clamp(b + of, vec2(0.002), vec2(0.998)), 0.0).rgb), vec3(9.0)); k /= 1.0 + 0.7 * dot(z, vec3(0.3333)); s += z * k; w += k; } // les points très clairs pèsent moins : pas de grain
		c += s / w * F * (1.0 - 0.35 * g);
	} else {
		L = L * kt + lj * jour; vec3 R = reflect(-V, n); float nv = clamp(dot(n, V), 0.0, 1.0); vec3 f0 = mix(vec3(0.04), al, me), F = f0 + (max(vec3(1.0 - ro), f0) - f0) * pow(1.0 - nv, 5.0);
		// reflets ramenés aux murs de la pièce
		vec3 t = (sign(R) * vec3(11.0, 2.8, 10.0) - (wp - vec3(0.0, 2.8, 1.5))) / (R + vec3(1e-4) * sign(R)); vec3 d = normalize(wp + R * max(min(t.x, min(t.y, t.z)), 0.3) - vec3(0.0, 1.05, 0.0));
		c = al * L * (1.0 - me) + pano(d, 1.0 + ro * 7.0) * F * kf * smoothstep(0.0, 0.10, dot(L, vec3(0.3333))) + em;
	}
	ALBEDO = cecr(c);
}
