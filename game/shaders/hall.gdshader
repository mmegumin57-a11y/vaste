shader_type spatial;
#include "res://shaders/couleur.gdshaderinc"
// Garage Hélios : béton banché, métal sombre, sol poli avec miroir plan, lames de bois, plateau brossé.
uniform int genre = 0;
uniform sampler2D miroir : filter_linear, repeat_disable;
uniform float miroir_on = 1.0;
uniform vec3 teinte = vec3(1.0);
varying vec3 lp; varying vec3 ln;
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float br(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
float fb(vec2 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 4; i++) { s += a * br(p); p = p * 2.03 + 7.1; a *= 0.5; } return s; }
float trait(float d, float l) { float w = fwidth(d) + 1e-5; return smoothstep(l + w, l, abs(d)) * clamp(l / w * 1.4, 0.0, 1.0); }
void vertex() { lp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - vec3(0.0, 3000.0, 0.0); ln = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec3 a = abs(ln); vec2 q = a.y > 0.6 ? lp.xz : (a.x > a.z ? lp.zy : lp.xy); vec3 al = vec3(0.3), em = vec3(0.0); float ro = 0.6, me = 0.0, sp = 0.4;
	if (genre == 0) { // béton banché : panneaux de 2,4 x 1,2 m, trous de banche
		vec2 g = q / vec2(2.4, 1.2), c = fract(g), id = floor(g); float n = fb(q * 1.3 + id * 3.1), n2 = fb(q * 9.0); al = vec3(0.150, 0.152, 0.158) * (0.72 + 0.55 * n) * (0.93 + 0.14 * h21(id)) * (0.92 + 0.16 * n2);
		float j = max(trait((c.x - 0.5) * 2.4 - 1.2, 0.008) + trait((c.x - 0.5) * 2.4 + 1.2, 0.008), trait((c.y - 0.5) * 1.2 - 0.6, 0.008) + trait((c.y - 0.5) * 1.2 + 0.6, 0.008)); al *= 1.0 - 0.6 * min(j, 1.0);
		vec2 t = abs(vec2((c.x - 0.5) * 2.4, (c.y - 0.5) * 1.2)) - vec2(0.75, 0.32); float r = length(t); al *= 1.0 - 0.7 * smoothstep(0.032, 0.026, r); ro = 0.62 + 0.2 * n2;
	} else if (genre == 1) { float n = fb(q * 3.0); al = vec3(0.022, 0.023, 0.026) * (0.8 + 0.4 * n); ro = 0.42; me = 0.6; vec2 c = fract(q / 1.2); float j = max(trait(c.x - 0.5, 0.004), trait(c.y - 0.5, 0.004)); al *= 1.0 - 0.6 * j; }
	else if (genre == 2 || genre == 4) {
		float n = fb(lp.xz * 0.9), n2 = fb(lp.xz * 14.0), r = length(lp.xz); al = vec3(0.020, 0.021, 0.024) * (0.75 + 0.5 * n) * (0.92 + 0.16 * n2); ro = 0.20 + 0.16 * n;
		if (genre == 2) { vec2 c = fract(lp.xz / 6.0 + 0.5) - 0.5; al *= 1.0 - 0.55 * max(trait(c.x * 6.0, 0.006), trait(c.y * 6.0, 0.006)); }
		else { al = vec3(0.027, 0.028, 0.032); ro = 0.28 + 0.10 * br(vec2(r * 160.0, 0.0)); float an = atan(lp.z, lp.x); al *= 1.0 - 0.5 * max(trait(r - 3.0, 0.01), trait(r - 1.2, 0.01)) - 0.35 * trait(fract(an * 1.9099 + 0.5) - 0.5, 0.0016) * step(3.0, r); }
		vec3 V = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz); float nv = clamp(V.y, 0.0, 1.0), F = 0.085 + 0.62 * pow(1.0 - nv, 4.0); vec2 b = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y); vec3 c = vec3(0.0); float w = 0.0; float gr = h21(FRAGCOORD.xy);
		for (int i = 0; i < 8; i++) { float t = (float(i) + gr) / 8.0, an2 = (t * 2.4 + gr) * 6.2832, k = 1.0 - 0.5 * t; vec2 o = vec2(cos(an2), sin(an2) * 1.9) * t * (0.0025 + 0.005 * n + 0.010 * ro); c += min(textureLod(miroir, clamp(b + o, vec2(0.002), vec2(0.998)), 0.0).rgb, vec3(9.0)) * k; w += k; }
		em = c / w * F * miroir_on; sp = mix(0.4, 0.12, miroir_on);
	} else if (genre == 3) { float x = q.x / 0.085, f = fract(x); float n = fb(vec2(floor(x) * 7.3, q.y * 0.8)), v = fb(vec2(q.x * 60.0, q.y * 2.2 + floor(x) * 5.0)); al = mix(vec3(0.115, 0.062, 0.030), vec3(0.190, 0.108, 0.055), n) * (0.72 + 0.5 * v); float jo = smoothstep(0.30, 0.22, abs(f - 0.5)); al *= mix(0.05, 1.0, jo); ro = 0.55; }
	ALBEDO = cecr(al * teinte); ROUGHNESS = ro; METALLIC = me; SPECULAR = sp; EMISSION = cecr(em);
}
