shader_type spatial;
render_mode cull_back, blend_mix, depth_draw_never, unshaded, shadows_disabled;
#include "res://shaders/world.gdshaderinc"
// Écrans de bord redessinés en transparence par-dessus l'habitacle (PC) : le lissage temporel ne garde pas la trace des anciens chiffres.
uniform vec3 neon : source_color = vec3(0.85, 0.93, 1.0);
uniform float phares = 0.0;
uniform vec4 bord = vec4(0.7, 0.4, 0.0, 0.0);
uniform vec4 cadran = vec4(0.0);
uniform vec4 air = vec4(0.0); // avions et hélicoptères : altitude (m), montée (m/s), roulis, tangage (rad)
uniform vec4 air2 = vec4(0.0); // cap (rad), échelle du compteur (0 : pas un appareil volant), panne moteur
uniform sampler2D car_ : filter_linear_mipmap, repeat_disable;
#include "res://shaders/cadran.gdshaderinc"
void vertex() { VERTEX += NORMAL * 0.0005; }
void fragment() {
	vec3 em = cadr(UV, max(COLOR.g * 4.0, 0.2), MODEL_MATRIX[3].xz, normalize(-MODEL_MATRIX[2].xz + 1e-5)) * mix(0.50, 0.13, night) * (1.0 + 0.9 * smoothstep(0.1, 0.5, sun_dir.y) * (1.0 - night)) * (UV.x > 17.9 || UV.x > 3.9 && UV.x < 9.1 ? mix(3.2, 4.2, night) : 1.0);
	ALBEDO = cecr(em); ALPHA = 0.72;
}
