shader_type spatial;
render_mode blend_mix, cull_front, depth_draw_never, shadows_disabled, unshaded, fog_disabled;
#include "res://shaders/world.gdshaderinc"
// Vitres vues de l'intérieur : poussière éclairée par le soleil, bandeau teinté, gouttes, essuie-glaces.
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform vec4 pb = vec4(-1.4, 0.7, -0.2, 1.1); // pare-brise : z et y du bas, z et y du haut
uniform float larg = 0.6;
uniform float vit = 0.0;
uniform float sous = 0.0; // dans le tunnel : la vitre ne reflète plus le ciel
varying vec3 lp; varying vec3 wp;
vec3 h33(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.xxy + p.yxx) * p.zyx); }
void vertex() { lp = VERTEX; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float mouille = wet * (1.0 - sous);
	vec3 V = normalize(wp - cam_pos); vec2 ax = normalize(pb.zw - pb.xy); float s = dot(vec2(lp.z, lp.y) - pb.xy, ax), L = length(pb.zw - pb.xy); bool av = lp.z < pb.z + 0.02; vec2 q = av ? vec2(lp.x, s) : vec2(lp.z, lp.y);
	float sale = texture(w_noise, q * 1.7).r * 0.6 + texture(w_noise, q * 7.1).g * 0.4, su = max(dot(V, sun_dir), 0.0), a = 0.012 + 0.030 * sale; vec3 c = sky_amb * 0.55 + sun_col * (0.05 + 0.9 * pow(su, 10.0) + 2.2 * pow(su, 60.0)) * cloud_shadow(wp); a *= 1.0 + 2.5 * pow(su, 10.0) * (1.0 - sous); c = mix(c, vec3(0.10, 0.075, 0.045), sous); a *= 1.0 - 0.8 * sous;
	if (av) { float t = smoothstep(L - 0.17, L - 0.03, s); c = mix(c, vec3(0.010, 0.022, 0.045), t); a = max(a, t * 0.62); }
	if (mouille > 0.03) {
		float age = 1.0, bl = 0.0; if (av) { float w = 4.4, ph = mod(wtime * w, TAU); for (int i = 0; i < 2; i++) { vec2 pv = vec2(i == 0 ? -larg * 0.92 : larg * 0.02, -0.05), d = vec2(lp.x, s) - pv; float r = length(d), th = degrees(atan(d.y, d.x)), R = larg * 0.98; if (r < R && r > 0.13 && th > 3.0 && th < 101.0) { float k = clamp((52.0 - th) / 49.0, -1.0, 1.0), t1 = acos(k), now = 52.0 - 49.0 * cos(ph); float g = min(mod(ph - t1, TAU), mod(ph - (TAU - t1), TAU)) / TAU; age = min(age, g); bl = max(bl, 1.0 - smoothstep(0.006, 0.010, abs(radians(th - now)) * r)); } else if (r <= 0.13 || (r < R && r > 0.02)) { float now = 52.0 - 49.0 * cos(ph); bl = max(bl, (1.0 - smoothstep(0.004, 0.007, abs(radians(th - now)) * r)) * step(r, 0.13)); } } }
		vec2 n = vec2(0.0); float m = 0.0; for (int k = 0; k < 3; k++) { float f = k == 0 ? 46.0 : (k == 1 ? 90.0 : 21.0); vec2 u = q * f; if (k == 2) u.y -= wtime * (0.25 + vit * 0.02) * (0.4 + h33(vec3(floor(u.x), 3.0, 1.0)).x); vec2 id = floor(u); vec3 h = h33(vec3(id, float(k) * 7.0)); float life = fract(h.z * 7.0 + wtime * (0.10 + 0.25 * h.x)); vec2 d = fract(u) - 0.5 - (h.xy - 0.5) * 0.55; if (k == 2) d.y *= 0.45; float R = (0.10 + 0.26 * h.y) * smoothstep(0.0, 0.08, life) * smoothstep(1.0, 0.7, life), on = step(h.x, mouille * (k == 2 ? 0.45 : 0.75)) * step(h.z * 0.75, age * 1.6); float b = smoothstep(R, R * 0.55, length(d)) * on; n += d / max(R, 0.05) * b; m = max(m, b); }
		vec3 r = cscr(textureLod(scr, clamp(SCREEN_UV - n * 0.045, vec2(0.002), vec2(0.998)), 1.0).rgb, expo_ecran); c = mix(c, r * 0.92 + sky_amb * 0.05, m); a = max(a, m); float film = mouille * 0.10 * smoothstep(0.0, 0.5, age); a = max(a, film); c = mix(c, vec3(0.006), bl); a = max(a, bl);
	}
	ALBEDO = cecr(c); ALPHA = clamp(a, 0.0, 1.0);
}
