shader_type spatial;
render_mode blend_mul, depth_draw_never, cull_disabled, shadows_disabled, unshaded, fog_disabled;
#include "res://shaders/world.gdshaderinc"
// Traces de pneus : assombrit le sol, granuleux, s'efface avec le temps.
varying flat vec4 cu; varying vec3 wp;
void vertex() { cu = INSTANCE_CUSTOM; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float k = (wtime - cu.x) / cu.y; vec4 v = VIEW_MATRIX * vec4(wp, 1.0); v.xyz *= 0.9975; VERTEX = v.xyz; POSITION = PROJECTION_MATRIX * v; if (k < 0.0 || k >= 1.0 || cu.x <= 0.0) POSITION = vec4(0.0, 0.0, -9.0, 1.0); }
void fragment() { float k = (wtime - cu.x) / cu.y, x = abs(UV.x * 2.0 - 1.0), n = texture(w_noise, wp.xz * 1.9).r, st = 0.75 + 0.25 * step(0.22, fract(UV.x * 5.0)); float a = cu.z * smoothstep(1.0, 0.72, x) * (0.45 + 0.75 * n) * st * (1.0 - smoothstep(0.6, 1.0, k)) * smoothstep(160.0, 90.0, length(wp - cam_pos)); ALBEDO = cecr(mix(vec3(1.0), cu.w > 0.5 ? vec3(0.62, 0.56, 0.50) : vec3(0.16, 0.16, 0.17), clamp(a, 0.0, 1.0))); }
