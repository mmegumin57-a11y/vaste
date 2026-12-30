shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/world.gdshaderinc"
#include "res://shaders/carte.gdshaderinc"
// Rubans des routes : CUSTOM0 = travers, UV.x = demi-largeur en mètres. Jamais plus fins que « mini » points à l'écran.
uniform float mini = 1.0; uniform float bord = 0.0; uniform vec3 jour = vec3(1.0); uniform vec3 soir = vec3(1.0);
void vertex() {
	vec4 c = PROJECTION_MATRIX * VIEW_MATRIX * vec4(VERTEX, 1.0); float w = max(c.w, 1.0), ppm = abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y * 0.5 / w; float f = clamp(recul / w, 0.35, 1.5);
	VERTEX += CUSTOM0.xyz * (max(UV.x, mini * f / ppm) + bord * min(f, 1.0) / ppm);
}
void fragment() { ALBEDO = sor(loin(mix(jour, soir, nuit), -VERTEX.z)); ALPHA = 1.0; }
