shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://shaders/world.gdshaderinc"
// Nuage d'embruns au pied des cascades : grands panneaux tournés vers la caméra, bruit qui monte doucement.
uniform float force = 0.42; varying vec3 id; varying float loin;
void vertex() { vec3 o = MODEL_MATRIX[3].xyz; float t = length(MODEL_MATRIX[0].xyz); vec3 r = INV_VIEW_MATRIX[0].xyz, u = normalize(mix(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[1].xyz, 0.4)); id = fract(o * 0.137); loin = length(o - cam_pos); vec3 p = o + (r * VERTEX.x + u * VERTEX.y) * t; VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz; POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0); }
void fragment() {
	vec2 q = UV - 0.5; float r = length(q) * 2.0, n = texture(w_noise, UV * 0.42 + id.xy + vec2(0.0, wtime * 0.010)).r * 0.6 + texture(w_noise, UV * 1.1 + id.yz + vec2(wtime * 0.006, wtime * 0.021)).g * 0.4; float a = smoothstep(1.0, 0.15, r + (n - 0.5) * 0.9) * smoothstep(0.25, 0.75, n);
	ALBEDO = cecr(sky_amb.rgb * 0.62 + sun_col.rgb * 0.30 * smoothstep(-0.05, 0.2, sun_dir.y)); ALPHA = calp(a * force * smoothstep(4.0, 40.0, loin));
}
