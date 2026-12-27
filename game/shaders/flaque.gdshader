shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://shaders/world.gdshaderinc"
// Lumière des phares posée sur la route devant chaque voiture de circulation.
void vertex() { vec4 v = VIEW_MATRIX * MODEL_MATRIX * vec4(VERTEX, 1.0); v.xyz *= 0.996; VERTEX = v.xyz; POSITION = PROJECTION_MATRIX * v; }
void fragment() { vec2 q = UV * 2.0 - 1.0; float z = 1.0 - UV.y, a = 0.0; for (int i = 0; i < 2; i++) { float x = q.x - (i == 0 ? -0.22 : 0.22) * (1.0 + z * 0.4); a += exp(-x * x / (0.03 + 0.16 * z)) * smoothstep(0.0, 0.10, z) * exp(-z * 2.6); } ALBEDO = cecr(cadd(vec3(1.0, 0.93, 0.80) * a * 0.22 * smoothstep(0.2, 0.6, night) * smoothstep(1.0, 0.7, abs(q.x)) * smoothstep(1.0, 0.8, z), 0.012)); }
