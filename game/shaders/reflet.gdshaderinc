// Reflet plan des routes mouillées (rendu miroir partagé avec l'eau ; version complète seulement).
global uniform float refl_y;
#ifdef HQ
uniform sampler2D miroir : filter_linear, repeat_disable;
uniform float miroir_on = 0.0;
vec3 reflet(vec3 wp_, vec3 n_, vec2 suv, float px_y, float flaque, float mouil, float nv, float bruit, inout float sp_) {
	float f = miroir_on * mouil * (1.0 - smoothstep(0.30, 1.5, abs(wp_.y - refl_y))); if (f < 0.01) return vec3(0.0);
	vec2 b = vec2(suv.x, 1.0 - suv.y) + n_.xz * mix(0.10, 0.022, flaque); float et = mix(0.075, 0.006, flaque); vec3 c = vec3(0.0); float w = 0.0;
	for (int i = 0; i < 6; i++) { float t = (float(i) + bruit) / 6.0 * 2.0 - 1.0, k = 1.0 - 0.75 * abs(t); c += min(textureLod(miroir, clamp(b + vec2(0.0, t * et), vec2(0.002), vec2(0.998)), 0.0).rgb, vec3(24.0)) * k; w += k; }
	float F = (0.035 + 0.965 * pow(1.0 - nv, 5.0)) * mix(0.62, 1.0, flaque) * f; sp_ *= 1.0 - f * 0.85; return c / w * F;
}
#endif
