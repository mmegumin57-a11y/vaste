shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// Téléphone : halo du soleil et bords assombris posés par-dessus l'image, sans la relire (l'étalonnage passe par une table de couleurs, cinema.gd).
uniform vec3 soleil = vec3(0.5, 0.5, 0.0); uniform vec3 soleil_c = vec3(1.0, 0.75, 0.45); uniform float asp = 1.78; uniform float vign = 0.16; uniform float voile = 0.0; // brume dorée du matin et du soir, du côté du soleil
void fragment() {
	vec3 h = vec3(0.0); vec2 s = (UV - soleil.xy) * vec2(asp, 1.0); float l = length(s), b = voile * exp(-l * 1.30); if (soleil.z > 0.003) { h = clamp(soleil_c * (exp(-l * 3.4) * 0.30 + exp(-l * 11.0) * 0.35 + exp(-abs(s.y) * 95.0) * exp(-abs(s.x) * 2.6) * 0.13) * soleil.z, 0.0, 1.0); }
	float v = vign * smoothstep(0.30, 0.78, length((UV - 0.5) * vec2(1.0, 0.9))); h = h * (1.0 - b * 0.6) + mix(vec3(1.0, 0.93, 0.80), soleil_c, 0.42) * 0.96 * b; COLOR = vec4(h * (1.0 - v), 1.0 - (1.0 - max(dot(h, vec3(0.3333)), b)) * (1.0 - v));
}
