void light() {
	float nl = dot(NORMAL, LIGHT), at = ATTENUATION, tr = BACKLIGHT.g; float w = clamp(nl * 0.62 + 0.38, 0.0, 1.0); float dif = tr > 0.01 ? w * w * 1.15 : max(nl, 0.0); float bk = tr * pow(clamp(dot(-LIGHT, VIEW) * 0.5 + 0.5, 0.0, 1.0), 4.0) * clamp(0.6 - nl * 0.6, 0.0, 1.0); vec3 e = LIGHT_COLOR / PI * at * (LIGHT_IS_DIRECTIONAL ? BACKLIGHT.b : 1.0);
	vec3 di = e * dif + e * bk * mix(vec3(1.30, 1.40, 0.42), vec3(1.30, 0.98, 1.12), BACKLIGHT.r) * 1.75; vec3 h = normalize(LIGHT + VIEW); vec3 sp = e * max(nl, 0.0) * pow(max(dot(NORMAL, h), 0.0), 18.0) * 0.10; ECLAIRE(di, sp)
}
