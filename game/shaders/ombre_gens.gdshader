shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Ombre légère d'un passant : contact sous les pieds, et silhouette douce couchée du côté opposé au soleil. Dessinée là où les vraies ombres ne vont pas (téléphone, passants éloignés).
varying vec2 q; varying vec3 k;
void vertex() { // INSTANCE_CUSTOM : longueur de l'ombre, force au soleil, force du contact. Le côté −z du carré part à l'opposé du soleil
	k = INSTANCE_CUSTOM.xyz; q = vec2(VERTEX.x * 1.1, VERTEX.z > 0.0 ? 0.45 : -(k.x + 0.35));
	vec4 v = MODELVIEW_MATRIX * vec4(q.x, 0.0, q.y, 1.0); float d = length(v.xyz); v.xyz *= 1.0 - min(0.030 + d * 0.0015, d * 0.2) / d; POSITION = PROJECTION_MATRIX * v;
}
void fragment() {
	float c = 0.75 * k.z * exp(-dot(q / vec2(0.21, 0.19), q / vec2(0.21, 0.19)));
	float t = clamp(-q.y / max(k.x, 0.05), 0.0, 1.0), l = mix(0.12, 0.21, smoothstep(0.15, 0.6, t)) * (1.0 - 0.45 * smoothstep(0.80, 0.9, t)), fl = 0.03 + 0.10 * t;
	float s = (1.0 - smoothstep(l - fl, l + fl, abs(q.x))) * smoothstep(0.10, -0.05, q.y) * (1.0 - smoothstep(k.x - 0.10, k.x + 0.06, -q.y)) * mix(1.0, 0.6, t);
	ALBEDO = vec3(0.0); ALPHA = 1.0 - (1.0 - c) * (1.0 - s * k.y);
}
