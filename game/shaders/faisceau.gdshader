shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/couleur.gdshaderinc"
global uniform float night;
uniform vec3 col = vec3(1.0, 0.93, 0.78);
void fragment() { float e = 1.0 - abs(UV.x * 2.0 - 1.0), f = abs(dot(NORMAL, VIEW)); ALBEDO = cecr(cadd(col * pow(f, 2.5) * pow(1.0 - UV.y, 2.2) * 0.42 * smoothstep(0.05, 0.45, night), 0.012)); ALPHA = 1.0; }
