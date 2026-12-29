shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, shadows_disabled, unshaded, skip_vertex_transform;
#include "res://shaders/world.gdshaderinc"
// Éclats de verre, de plastique et de peinture : ils volent, tournoient, glissent un peu puis restent à plat sur la route.
// Matrice de l'instance : x vitesse de départ, y (taille, durée de vie, hauteur du sol), z (genre, hasard, pente au repos), origine. genre : 0 verre, 1 plastique, 2 tôle peinte
varying flat vec4 co; varying flat vec3 ty; varying vec3 wp; varying vec3 wn;
void vertex() {
	vec3 v = MODEL_MATRIX[0].xyz, s = MODEL_MATRIX[1].xyz, z = MODEL_MATRIX[2].xyz, o = MODEL_MATRIX[3].xyz; float t = wtime - INSTANCE_CUSTOM.x; co = COLOR; ty = vec3(z.x, z.y, t / s.y); wp = o; wn = vec3(0.0, 1.0, 0.0);
	if (t < 0.0 || t >= s.y || INSTANCE_CUSTOM.x <= 0.0 || length(o - cam_pos) > 90.0) { VERTEX = vec3(0.0); POSITION = vec4(0.0, 0.0, -9.0, 1.0); }
	else {
		float g = 9.81, T = (v.y + sqrt(max(v.y * v.y + 2.0 * g * max(o.y - s.z, 0.0), 0.0))) / g, a = min(t, T), u = max(t - T, 0.0); vec3 p = o + vec3(v.x, 0.0, v.z) * (a + 0.16 * (1.0 - exp(-5.0 * u))); p.y = t < T ? o.y + v.y * a - 0.5 * g * a * a : s.z + 0.10 * abs(sin(min(u * 11.0, PI * 2.0))) * exp(-6.0 * u) * min(-(v.y - g * T) * 0.2, 1.0);
		float k = exp(-7.0 * u), an = z.y * TAU, w = (5.0 + 14.0 * fract(z.y * 7.3)) * a * k + z.z * (1.0 - k); vec3 ax = vec3(cos(an), 0.0, sin(an)), ay = vec3(-sin(an), 0.0, cos(an)); vec3 up = vec3(0.0, cos(w), 0.0) + ay * sin(w), fw = ay * cos(w) - vec3(0.0, sin(w), 0.0);
		float r = s.x * (1.0 - smoothstep(0.92, 1.0, ty.z)); p += ax * VERTEX.x * r * (0.55 + 0.45 * fract(z.y * 3.7)) + fw * VERTEX.z * r + up * (VERTEX.y * r + 0.004); wp = p; wn = up;
		VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz; POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p + normalize(cam_pos - p) * 0.01, 1.0);
	}
}
void fragment() {
	vec3 d = normalize(cam_pos - wp), n = normalize(wn); if (dot(n, d) < 0.0) n = -n; float jour = smoothstep(-0.05, 0.1, sun_dir.y) * cloud_shadow(wp); vec3 L = sky_amb * 1.05 + sun_col * 0.32 * max(dot(n, sun_dir), 0.0) * jour + lamp_light(wp, 0.0);
	float f = pow(1.0 - clamp(dot(d, n), 0.0, 1.0), 4.0), h = pow(max(dot(n, normalize(d + sun_dir)), 0.0), ty.x < 0.5 ? 60.0 : 24.0) * jour; bool verre = ty.x < 0.5; vec3 c = co.rgb * L + sky_amb * (verre ? 0.10 + 0.6 * f : 0.03 + 0.25 * f) + sun_col * h * (verre ? 1.6 : 0.35);
	ALBEDO = cecr(c); ALPHA = calp(verre ? 0.62 + 0.38 * max(f, h) : 1.0);
}
