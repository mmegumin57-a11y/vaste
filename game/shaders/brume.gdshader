shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
#include "res://shaders/world.gdshaderinc"
// Mer de brume : couche posée au fond des vallées et sur le lac, parcourue par rayon ; se voit de haut comme une mer, s'éclaircit autour de la caméra.
uniform sampler2D champ : filter_linear, repeat_disable; // densité, base, épaisseur, teinte
uniform sampler3D bruit3 : filter_linear, repeat_enable;
uniform highp sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform float force = 1.0;
uniform vec3 bleu = vec3(0.52, 0.68, 1.0);
uniform vec2 derive;
void vertex() { POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0); }
#ifdef HQ
const int NB = 16;
#else
const int NB = 6;
#endif
vec4 ch(vec2 p) { return textureLod(champ, (p + W_HALF) / 12288.0, 0.0); }
void fragment() {
	float z = textureLod(depth_tex, SCREEN_UV, 0.0).r;
#ifdef HQ
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
#else
	vec4 v = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, z) * 2.0 - 1.0, 1.0);
#endif
	vec3 o = INV_VIEW_MATRIX[3].xyz, q = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).xyz, d = q - o; float tm = length(d); d /= max(tm, 0.001); if (!(tm < 7000.0)) tm = 7000.0; if (d.y < 0.0 && o.y > 0.0) tm = min(tm, o.y / -d.y); /* le rayon s'arrête à la surface de la mer, pas au fond : sinon la mer devenait bleu pâle au bord de la carte */
#ifdef HQ
	const int NH = 6;
#else
	if (tm < 26.0) discard; // téléphone : à moins de 26 m, la brume ne se voit pas
	int NH = tm < 500.0 ? 3 : 6;
#endif
	vec4 c0 = ch(o.xz); float haut = -1e9, quel = 0.0; for (int i = 0; i < NH; i++) { vec4 c = ch(o.xz + d.xz * tm * float(i) / float(NH - 1)); haut = max(haut, c.y + c.z * 2.4); quel = max(quel, c.x); } haut += 3.0;
#ifndef HQ
	if (quel < 0.004) discard; // téléphone : aucune brume sur ce rayon
#endif
	float a = 0.0, b = tm; if (o.y > haut) { if (d.y >= -0.0005) discard; a = (o.y - haut) / -d.y; } else if (d.y > 0.0005) b = min(b, (haut - o.y) / d.y); if (a >= b) discard;
	float dedans = (1.0 - smoothstep(c0.y + c0.z * 1.0, c0.y + c0.z * 2.6, o.y)) * clamp(c0.x * 2.0, 0.0, 1.0), T = 1.0, j = fract(ign(FRAGCOORD.xy) + jit * 0.618), mu = dot(d, sun_dir), hg = 0.06 + 0.42 * pow(max(mu, 0.0), 5.0) + 0.9 * pow(max(mu, 0.0), 40.0); vec3 L = vec3(0.0); float len = b - a, pt = a;
	for (int i = 0; i < NB; i++) { // opacité intégrée analytiquement en hauteur : pas de trou même vue de très loin
		float u = (float(i) + 1.0) / float(NB), t1 = a + len * mix(1.0 - pow(1.0 - u, 2.4), pow(u, 1.9), dedans), dt = t1 - pt, t0 = pt, t = mix(t0, t1, j); pt = t1; vec3 p = o + d * t; vec4 c = ch(p.xz); float ya = (o.y + d.y * t0 - c.y) / c.z, yb = (o.y + d.y * t1 - c.y) / c.z; if (min(ya, yb) > 2.4) continue;
		float k = abs(yb - ya) > 0.02 ? clamp((0.9 - ya) / (yb - ya), 0.0, 1.0) : j; if (ya < 0.9 && yb < 0.9) k = j; vec3 e3 = o + d * mix(t0, t1, k);
#ifdef HQ
		vec3 w = vec3(e3.x + derive.x, e3.y * 1.7, e3.z + derive.y); float n = texture(bruit3, w / 560.0).r * 0.62 + texture(bruit3, w.zyx / 171.0 + 0.3).r * 0.38;
#else
		float n = textureLod(w_noise, (e3.xz + derive) / 640.0, 0.0).r * 0.65 + textureLod(w_noise, (e3.zx - derive) / 210.0, 0.0).g * 0.35;
#endif
		float dc = (0.52 - n) * 2.6; ya += dc; yb += dc; vec2 yy = vec2(ya, yb), F = -mix(vec2(0.45) + (0.35 - yy), max(1.25 - yy, 0.0) * max(1.25 - yy, 0.0) / 1.8, step(0.35, yy)); float g = abs(yb - ya) > 0.002 ? (F.y - F.x) / (yb - ya) : clamp((1.25 - ya) / 0.9, 0.0, 1.0), y = clamp(mix(ya, yb, 0.5), -1.0, 1.2);
		float r = c.x * clamp(g, 0.0, 1.0) * (0.35 + 1.3 * n); r *= mix(1.0, smoothstep(25.0, 420.0, t) * 0.55, dedans); if (r < 0.0005) continue;
		float e = exp(-r * force * 0.040 * dt), pr = exp(-max(1.3 - y, 0.0) * 0.85); vec3 am = sky_amb * mix(bleu, vec3(0.80, 0.88, 1.0), clamp(y * 0.5 + 0.2, 0.0, 1.0)) * (0.62 + 0.75 * pr) * 0.80, so = sun_col * (hg + 0.10) * pr * 0.62; vec3 col = am + so; col = mix(col, (am + so) * mix(vec3(1.55, 1.10, 0.50), vec3(1.10, 1.0, 0.84), night) + vec3(0.10, 0.058, 0.012) * (0.25 - 0.17 * night) /* la nuit, la brume dorée reste à peine tiède : sinon elle ressemble à une fumée orange */, clamp(c.w, 0.0, 1.0) * 0.85); col = mix(col, (am + so) * vec3(0.95, 0.72, 0.58), clamp(-c.w, 0.0, 1.0)); if (night > 0.02) col += lamp_light(vec3(p.x, c.y, p.z), 1.0) * 0.10;
		L += col * T * (1.0 - e); T *= e; if (T < 0.015) { T = 0.0; break; }
	}
#ifdef HQ
	ALBEDO = L; ALPHA = 1.0 - T;
#else
	float al = 1.0 - T, a2 = calp(al); ALBEDO = cecr(L / max(al, 0.0001) * pow(a2, 2.2)); ALPHA = a2;
#endif
}
