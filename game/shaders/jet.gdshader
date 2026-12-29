shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, world_vertex_coords;
#include "res://shaders/world.gdshaderinc"
// Jets d'eau des fontaines : un ruban par jet, qui monte, se courbe et retombe en gerbe. Données : r hauteur (m), g portée (m), b direction (tours), a hasard.
global uniform vec4 sky_h;
varying vec4 dn; varying float tt; varying float f;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; dn = INSTANCE_CUSTOM; float t = UV.y, h = dn.r * (0.94 + 0.06 * sin(wtime * 2.1 + dn.a * 40.0)), a = dn.b * 6.28319; vec3 d = vec3(cos(a), 0.0, sin(a)); vec2 v = wind.xy * 0.10 * h * t * t;
	vec3 p = o + d * dn.g * t + vec3(v.x, 4.0 * h * t * (1.0 - t), v.y), g = normalize(d * dn.g + vec3(0.001, 4.0 * h * (1.0 - 2.0 * t), 0.0)), e = normalize(cam_pos - p), s = normalize(cross(g, e) + vec3(1e-4, 0.0, 0.0)); if (abs(1.0 - 2.0 * t) < 0.2) s = normalize(mix(s, normalize(vec3(-e.z, 0.0, e.x)) * sign(dot(s, vec3(-e.z, 0.0, e.x)) + 1e-4), 1.0 - abs(1.0 - 2.0 * t) * 5.0));
	float q = distance(cam_pos, o), w = (0.05 + 0.030 * h) * (0.5 + 1.0 * t + 2.2 * t * t) + q * 0.0004; VERTEX = p + s * (UV.x - 0.5) * 2.0 * w; tt = t; f = smoothstep(420.0, 320.0, q);
}
void fragment() {
	float x = abs(UV.x - 0.5) * 2.0, vit = 1.1 / sqrt(max(dn.r, 0.4)), n = texture(w_noise, vec2(UV.x * 0.13 + dn.a, tt * 0.9 * (0.5 + 0.2 * dn.r) - wtime * vit)).r, n2 = texture(w_noise, vec2(UV.x * 0.31 + dn.a * 3.0, tt * 2.3 * (0.5 + 0.2 * dn.r) - wtime * vit * 1.6)).g;
	float c = mix(smoothstep(1.0, 0.1, x), smoothstep(0.42, 0.62, n * 0.55 + n2 * 0.45 + 0.16 * (1.0 - x)) * smoothstep(1.0, 0.6, x), smoothstep(0.12, 0.62, tt)), a = c * mix(0.92, 0.50, tt) * smoothstep(1.0, 0.92, tt) * f; if (a < 0.01) discard;
	ALBEDO = cecr((sky_h.rgb * 1.25 + sky_amb * 0.10) * (0.72 + 0.6 * n2) + sun_col * 0.05 * (0.5 + n) + night * vec3(1.0, 0.80, 0.52) * (0.22 + 0.9 * (1.0 - tt) * (1.0 - tt))); ALPHA = calp(a);
}
