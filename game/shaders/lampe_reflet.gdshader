shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
// Téléphone, route mouillée : reflet étiré de chaque lampe, posé sur le sol au point exact où l'œil le verrait dans un miroir.
#include "res://shaders/world.gdshaderinc"
float solv(vec2 p) { float h = wh(p); return p.x > -420.0 && p.x < 1330.0 && p.y > 1700.0 && p.y < 3260.0 ? max(h, 6.13) : h + 0.18; } // hauteur de la chaussée
varying vec3 col; varying float kf; varying vec2 sol; varying vec2 lg;
void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz, e = CAMERA_POSITION_WORLD; vec2 v = c.xz - e.xz; float D = max(length(v), 0.1); vec2 d = v / D; float yc = solv(c.xz), on = smoothstep(0.05, 0.26, night) * smoothstep(0.05, 0.5, wet) * step(INSTANCE_CUSTOM.r, 5.5) * smoothstep(210.0, 90.0, D);
	float H = max(c.y - yc, 0.5), hc = max(e.y - yc, 0.6), k = hc / (hc + H), dp = D * k; on *= smoothstep(22.0, 9.0, hc) * step(c.y - yc, 30.0); vec2 p = e.xz + d * dp; float ys = solv(p); on *= 1.0 - smoothstep(1.5, 4.0, abs(ys - yc));
	float a = dp * 0.50, b = dp * 2.7 + 0.6, w = 0.10 + dp * 0.017, t = VERTEX.y + 0.5; vec2 g = e.xz + d * mix(a, b, t) + vec2(-d.y, d.x) * VERTEX.x * 2.0 * w; lg = vec2(VERTEX.x * 2.0, t); sol = g;
	vec3 q = vec3(g.x, ys + 0.05, g.y), to = e - q; float L = length(to); q += to / L * min(1.6, L * 0.10); col = INSTANCE_CUSTOM.r > 4.5 ? vec3(0.30, 0.55, 1.0) : INSTANCE_CUSTOM.r > 3.5 ? vec3(0.75, 0.9, 1.0) : INSTANCE_CUSTOM.r > 2.5 ? vec3(1.0, 0.08, 0.05) : INSTANCE_CUSTOM.r > 1.5 ? vec3(0.82, 0.92, 1.0) : vec3(1.0, 0.68, 0.36); kf = on;
	if (kf < 0.003) POSITION = vec4(0.0, 0.0, -9.0, 1.0); else POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(q, 1.0);
}
void fragment() {
	float n = texture(w_noise, sol / 7.0).r, m = texture(w_noise, sol / 0.9).g, x = lg.x + (n - 0.5) * 1.1 + (m - 0.5) * 0.7, g = (exp(-x * x * 9.0) + 0.25 * exp(-x * x * 3.0)) * smoothstep(1.0, 0.6, abs(lg.x)), t = lg.y, u = t * 2.2 + 0.5; // u = 1 au point de miroir
	g *= smoothstep(0.5, 0.95, u) * exp(-max(u - 1.0, 0.0) * 2.1) * smoothstep(1.0, 0.8, t) * (0.25 + 1.2 * smoothstep(0.38, 0.62, n)) * (0.45 + 1.1 * smoothstep(0.35, 0.65, m));
	ALBEDO = cecr(cadd(col * g * kf * 0.30, 0.006)); ALPHA = 1.0;
}
