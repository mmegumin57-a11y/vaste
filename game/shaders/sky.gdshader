shader_type sky;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
#define HQ
#endif
// Diffusion atmosphérique, soleil, lune, étoiles, aurore, anneau planétaire et nuages volumétriques.
#include "res://shaders/couleur.gdshaderinc"
#include "res://shaders/ciel.gdshaderinc"
uniform sampler2D voute_a : filter_linear, repeat_disable; // ciel et nuages calculés morceau par morceau (voute.gd)
uniform sampler2D voute_b : filter_linear, repeat_disable;
uniform float voute_k = 0.0;
uniform vec2 dep_a; // déplacement des nuages depuis chaque carte
uniform vec2 dep_b;
uniform float expo = 1.0; // téléphone : Godot multiplie déjà la carte de lumière par l'exposition, on la retire ici
uniform float aurora = 0.0;
uniform vec3 ring_n = vec3(0.42, 0.62, 0.66);
uniform vec3 gnd = vec3(0.16, 0.17, 0.12); // sol alentour, vu seulement par les reflets et la lumière ambiante
uniform vec4 hori = vec4(0.05, 0.08, 0.04, 0.10); // horizon proche : couleur, hauteur
uniform float ville = 0.0;
uniform float val = 0.0; uniform vec3 val_h = vec3(0.1, 0.2, 0.3); // Val des Pétales : ciel bleu profond, plus clair à l'horizon
float h13(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
vec3 stars(vec3 d) { vec3 c = vec3(0.0); for (int k = 0; k < 2; k++) { float s = k == 0 ? 130.0 : 260.0; vec3 p = d * s, i = floor(p), f = p - i - 0.5; float h = h13(i + float(k) * 57.0); if (h > 0.985) { vec3 o = vec3(h13(i + 1.7), h13(i + 5.1), h13(i + 9.4)) - 0.5; float r = length(f - o * 0.55), b = pow(fract(h * 917.0), 5.0) * 2.2 + 0.12; c += mix(vec3(1.0, 0.82, 0.66), vec3(0.72, 0.84, 1.0), fract(h * 3571.0)) * b * smoothstep(0.13, 0.02, r) * (0.8 + 0.2 * sin(t * 5.0 + h * 9000.0)); } } return c; }

vec3 ringc(vec3 d) { // disque d'anneaux vu depuis la surface, ombre de la planète comprise
	vec3 n = normalize(ring_n), O = vec3(0.0, 1.0, 0.0); float k = dot(d, n); if (abs(k) < 1e-4) return vec3(0.0); float u = -dot(O, n) / k; if (u <= 0.0) return vec3(0.0); vec3 P = O + d * u; float r = length(P); if (r < 1.28 || r > 2.35) return vec3(0.0);
	float x = (r - 1.28) / 1.07, b = textureLod(w_noise, vec2(x * 0.42, 0.13), 3.0).r * 0.62 + textureLod(w_noise, vec2(x * 1.6, 0.71), 3.0).g * 0.38; float a = smoothstep(0.0, 0.10, x) * smoothstep(1.0, 0.90, x) * mix(0.16, 1.0, smoothstep(0.38, 0.60, b)) * (1.0 - 0.94 * smoothstep(0.022, 0.010, abs(x - 0.62))) * (1.0 - 0.6 * smoothstep(0.010, 0.004, abs(x - 0.86))); float s = dot(P, sd), sh = s < 0.0 ? smoothstep(0.97, 1.03, length(P - s * sd)) : 1.0;
	return mix(vec3(0.78, 0.72, 0.64), vec3(0.62, 0.68, 0.78), x) * a * sh * (0.55 + 0.45 * pow(max(dot(d, sd), 0.0), 2.0));
}

void sky() {
	vec3 d = EYEDIR;
	vec4 vo = mix(textureLod(voute_a, voute_uv(d, dep_a), 0.0), textureLod(voute_b, voute_uv(d, dep_b), 0.0), voute_k); vec3 ve = vo.rgb * vo.rgb, c = ve / (1.004 - ve); float vt = vo.a; { float lo = max(c.r, max(c.g, c.b)); c /= 1.0 + max(lo - 1.3, 0.0) * 0.34 * (1.0 - vt); } /* nuages en plein soleil : le modelé reste visible, sans halo blanc tout autour */ vec3 T = exp(-vec3(0.06, 0.13, 0.32) / (max(d.y, 0.0) + 0.05)) * vt;
	float up = smoothstep(-0.01, 0.02, d.y); vec3 sp = vec3(0.0);
	if (nightf > 0.01) { vec3 mw = normalize(vec3(0.3, 0.25, -0.9)); float band = exp(-pow(dot(d, normalize(vec3(0.7, 0.55, 0.3))) * 3.2, 2.0)); float dust = texture(w_noise, d.xz * 0.9 + d.y * 0.4).r; sp += (stars(d) * 0.55 + band * vec3(0.10, 0.10, 0.14) * (0.25 + smoothstep(0.35, 0.8, dust)) * 0.38) * nightf; c += vec3(0.0065, 0.010, 0.020) * nightf * (0.6 + 0.7 * (1.0 - max(d.y, 0.0))); }
	vec3 an = ringc(d) * mix(0.34, 0.62, smoothstep(0.0, 0.5, sd.y)) * mix(vec3(1.0), vec3(0.115, 0.150, 0.215), nightf); // la nuit : fin et argenté
	float md_ = dot(d, md); if (md_ > 0.9994) { vec3 x = normalize(cross(md, vec3(0.0, 1.0, 0.1))), y = cross(x, md); vec2 q = vec2(dot(d, x), dot(d, y)) / 0.0215; float r2 = dot(q, q); if (r2 < 1.0) { vec3 n = normalize(x * q.x + y * q.y - md * sqrt(1.0 - r2) * -1.0 * -1.0); float l = clamp(dot(n, normalize(sd + md * -0.2)) * 1.4 + 0.75, 0.04, 1.0), cr = texture(w_noise, q * 0.21 + 0.4).r * 0.6 + texture(w_noise, q * 0.62).b * 0.4; sp = vec3(0.92, 0.90, 0.86) * (0.35 + cr * 0.95) * l * (0.35 + 1.2 * nightf) * smoothstep(1.0, 0.94, r2); an = vec3(0.0); } }
	c += sp * T * up + an * mix(T, vec3(T.g), nightf * 0.85) * up; if (!AT_CUBEMAP_PASS) c += vec3(1.0, 0.95, 0.88) * nightf * pow(max(md_, 0.0), 900.0) * 0.05;
	float m = dot(d, sd); if (!AT_CUBEMAP_PASS && m > 0.99995) { float r = acos(min(m, 1.0)) / 0.0088; if (r < 1.0) c += T * up * sun_e * 60.0 * (1.0 - 0.6 * (1.0 - sqrt(1.0 - r * r))); }
	if (aurora > 0.01 && d.y > 0.05) { vec3 a = vec3(0.0); for (int i = 0; i < 14; i++) { float h = 1.0 + float(i) * 0.055; vec2 q = d.xz / d.y * h; float w = abs(texture(w_noise, q * 0.045 + vec2(t * 0.0011, 0.0)).r - 0.5 + 0.09 * sin(q.x * 0.7 + t * 0.05)); float e = smoothstep(0.055, 0.0, w) * (0.4 + 0.6 * texture(w_noise, q * 0.31 + t * 0.004).g); a += e * mix(vec3(0.10, 0.95, 0.42), vec3(0.45, 0.16, 0.85), float(i) / 13.0) * exp(-float(i) * 0.17); } c += a * 0.055 * aurora * smoothstep(0.05, 0.35, d.y); }
	if (val > 0.001) { float l = dot(c, vec3(0.25, 0.60, 0.15)), lh = dot(val_h, vec3(0.25, 0.60, 0.15)), hh = clamp(d.y, 0.0, 1.0); vec3 g = val_h * mix(vec3(1.0), vec3(0.40, 0.62, 0.74), smoothstep(0.0, 0.55, hh)); c = mix(c, g * (0.62 + 0.34 * smoothstep(0.3, 2.4, l / max(lh, 1e-4))) + sp * T * up * 0.8, val * 0.94); }
	if (AT_CUBEMAP_PASS) {
		float l = max(c.r, max(c.g, c.b)); c *= min(1.0, (0.85 + 0.25 * min(l, 3.0)) / max(l, 0.001));
		vec3 Ld = sd.y > -0.03 ? sd : md; vec3 gl = gnd * (light_c * max(Ld.y, 0.0) * 0.72 + amb_c * 1.1) + vec3(0.05, 0.035, 0.02) * ville * smoothstep(0.02, 0.34, nightf);
		float az = atan(d.z, d.x), h0 = texture(w_noise, vec2(az * 0.35, 0.31)).r * 0.55 + texture(w_noise, vec2(az * 1.7, 0.63)).g * 0.45; float blk = floor(az * 8.0), h1 = fract(sin(blk * 12.99) * 43758.5), hh = hori.a * mix(0.35 + 1.2 * h0, 0.25 + 1.5 * h1, ville);
		vec3 bc = hori.rgb * (light_c * (0.20 + 0.65 * max(dot(normalize(vec3(-d.x, 0.35, -d.z)), Ld), 0.0)) + amb_c * 0.9); bc *= mix(1.0, 0.55 + 0.9 * step(0.5, fract(az * 60.0)) * step(0.45, fract(d.y * 70.0)), ville * 0.8); bc += vec3(1.0, 0.72, 0.42) * 0.30 * ville * smoothstep(0.02, 0.34, nightf) * step(0.72, fract(sin(floor(az * 60.0) * 7.1 + floor(d.y * 70.0) * 13.7) * 4375.5));
		c = mix(c, bc, smoothstep(hh + 0.02, hh - 0.02, d.y)); c = mix(c, mix(gl, bc * 0.6 + gl * 0.4, smoothstep(-0.12, -0.02, d.y)), smoothstep(0.004, -0.02, d.y));
	}
#ifndef HQ
	if (AT_CUBEMAP_PASS) c /= expo;
#endif
	COLOR = cecr(c * (1.0 - dark * 0.35));
}
