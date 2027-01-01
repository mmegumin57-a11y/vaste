shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Ombre de contact sous une voiture : douce sous la caisse, serrée là où chaque pneu touche le sol.
uniform vec4 roue[6]; // place (x, z), demi-largeur, rayon
uniform int nr = 4;
uniform vec4 caisse = vec4(0.9, 2.2, 0.0, 0.0); // demi-largeur, demi-longueur, milieu en z, garde au sol
uniform float force = 1.0;
varying vec2 q;
void vertex() {
	q = VERTEX.xz; vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); float d = length(v.xyz); v.xyz *= 1.0 - min(0.030 + d * 0.0015, d * 0.2) / d; // rapprochée de l'œil : jamais mangée par la route
	POSITION = PROJECTION_MATRIX * v;
}
void fragment() {
	vec2 p = vec2(abs(q.x), abs(q.y - caisse.z)) - caisse.xy + 0.30; float d = length(max(p, 0.0)) + min(max(p.x, p.y), 0.0) - 0.30, fl = 0.16 + caisse.w * 0.75;
	float a = (1.0 - smoothstep(-fl * 1.5, fl * 0.45, d)) * mix(0.90, 0.78, clamp(caisse.w * 2.0, 0.0, 1.0)), c = 0.0;
	for (int i = 0; i < nr; i++) { vec2 e = abs(q - roue[i].xy); float r = roue[i].w; vec2 k = vec2(max(e.x - roue[i].z * 0.80, 0.0) / 0.075, e.y / (r * 0.62)); c = max(c, exp(-dot(k, k) * 1.9)); }
	ALBEDO = vec3(0.0); ALPHA = clamp(1.0 - (1.0 - a) * (1.0 - 0.94 * c), 0.0, 0.97) * force;
}
