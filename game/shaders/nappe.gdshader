shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, world_vertex_coords;
#include "res://shaders/world.gdshaderinc"
// Bancs de nuages bas du Val des Pétales : longues nappes horizontales qui glissent devant le mont et sur les rives. Données : r hasard, g densité, b vitesse.
global uniform vec4 sky_h;
#ifdef HQ
uniform highp sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
#endif
varying vec4 dn; varying vec3 wp; varying float f;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; float l = length(MODEL_MATRIX[0].xyz), h = length(MODEL_MATRIX[1].xyz); dn = INSTANCE_CUSTOM; vec2 d = normalize(o.xz - cam_pos.xz + 0.001); vec3 r = vec3(-d.y, 0.0, d.x); o.xz += vec2(0.8, 0.3) * sin(wtime * 0.010 * (0.6 + dn.b) + dn.r * 6.3) * l * 0.10;
	VERTEX = o + r * (UV.x - 0.5) * l + vec3(0.0, 0.5 - UV.y, 0.0) * h; wp = VERTEX; float q = distance(cam_pos, o); f = smoothstep(l * 0.25, l * 0.75, q) * smoothstep(3600.0, 2600.0, q) * smoothstep(0.34, 0.12, abs(cam_pos.y - o.y) / q);
}
void fragment() {
	vec2 u = UV - 0.5; float n = texture(w_noise, vec2(UV.x * 0.9 + dn.r * 7.0 + wtime * 0.0011, UV.y * 0.16 + dn.r * 3.1)).r * 0.62 + texture(w_noise, vec2(UV.x * 2.6 - wtime * 0.0017 + dn.r, UV.y * 0.55)).g * 0.38;
	float b = smoothstep(0.5, 0.16, abs(u.x)) * smoothstep(0.5, 0.10, abs(u.y + (n - 0.5) * 0.30)), a = smoothstep(0.40, 0.72, n * 0.62 + b * 0.38) * b * dn.g * f; if (a < 0.004) discard;
#ifdef HQ
	{ vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, textureLod(depth_tex, SCREEN_UV, 0.0).r, 1.0); a *= smoothstep(0.0, 45.0, VERTEX.z - v.z / v.w); } // fondu contre le relief et les toits
#endif
	ALBEDO = cecr((sky_h.rgb * 1.55 + sky_amb * 0.10) * (0.85 + 0.30 * n) + sun_col * 0.035); ALPHA = calp(a * 0.82);
}
