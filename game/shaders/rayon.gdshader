shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled, world_vertex_coords;
#include "res://shaders/world.gdshaderinc"
// Rayon de lumière dorée : ruban orienté vers la caméra entre A et B (COLOR.r = graine)
uniform vec3 col = vec3(1.0, 0.70, 0.26);
uniform float force = 1.0;
varying float gr; varying float vis;
void vertex() { vec3 ax = normalize(NORMAL), v = normalize(cam_pos - VERTEX), w = normalize(cross(ax, v)); VERTEX += w * (UV.x * 2.0 - 1.0) * UV2.x; gr = COLOR.r; vis = smoothstep(60.0, 420.0, distance(cam_pos, VERTEX)); }
void fragment() { float x = UV.x * 2.0 - 1.0, e = pow(max(1.0 - x * x, 0.0), 2.2), n = textureLod(w_noise, vec2(UV.x * 0.21 + gr * 7.0, UV.y * 0.05 + wtime * 0.004), 0.0).r, n2 = textureLod(w_noise, vec2(UV.x * 0.9 + gr * 3.0, UV.y * 0.02 - wtime * 0.0023), 0.0).g; float a = e * smoothstep(0.0, 0.10, UV.y) * smoothstep(1.0, 0.45, UV.y) * (0.35 + 1.5 * n * n2 * 2.0) * (0.75 + 0.25 * sin(wtime * 0.21 + gr * 40.0)); ALBEDO = cecr(cadd(col * a * force * vis * 0.16, mix(0.22, 0.012, night))); ALPHA = 1.0; }
