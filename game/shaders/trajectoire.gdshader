shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
#include "res://shaders/couleur.gdshaderinc"
// Trajectoire conseillée : flèches posées sur la route, vertes puis orange et rouge quand il faut freiner.
varying vec4 c;
void vertex() { c = INSTANCE_CUSTOM; vec4 w = MODEL_MATRIX * vec4(VERTEX, 1.0); vec3 o = INV_VIEW_MATRIX[3].xyz; w.xyz += normalize(o - w.xyz) * min(0.35, distance(o, w.xyz) * 0.012); POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * w); }
void fragment() { vec2 u = UV; float x = abs(u.x - 0.5) * 2.0, y = u.y + x * 0.42, f = fwidth(y) + 0.01; float a = smoothstep(0.42 - f, 0.42 + f, y) * smoothstep(0.80 + f, 0.80 - f, y) * smoothstep(1.0, 0.92, x); ALBEDO = cecr(c.rgb); ALPHA = a * c.a; }
