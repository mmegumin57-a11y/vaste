// À inclure à la fin d'une matière sans fonction light() : sur téléphone, éclairage standard avec le soleil corrigé (voir soleil_tel). Sur PC, rien : le moteur éclaire.
// Définir VERNIS avant l'inclusion et remplir vern_ dans fragment() pour un reflet de vernis.
#ifndef AOL
#define AOL 1.0
#endif
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
void light() {
	float nl = max(dot(NORMAL, LIGHT), 0.0), nv = max(dot(NORMAL, VIEW), 0.02); vec3 h = normalize(LIGHT + VIEW), c = LIGHT_COLOR * ATTENUATION, e = c * nl; float nh = max(dot(NORMAL, h), 0.0), f5 = pow(1.0 - max(dot(h, VIEW), 0.0), 5.0), a2 = pow(max(ROUGHNESS, 0.06), 4.0), dd = nh * nh * (a2 - 1.0) + 1.0;
	vec3 f0 = mix(vec3(0.03), ALBEDO, METALLIC); f0 += (1.0 - f0) * f5; vec3 d = e * (1.0 - METALLIC) / PI + c * (1.0 - nl) * BACKLIGHT / PI, s = e * f0 * min(a2 / (PI * dd * dd) * 0.25 / mix(nl * nv, 1.0, 0.25 + 0.5 * ROUGHNESS), 40.0) * SPECULAR_AMOUNT;
#ifdef VERNIS
	{ float dc = nh * nh * (2.5e-5 - 1.0) + 1.0; s += e * vern_ * (0.04 + 0.96 * f5) * min(2.5e-5 / (PI * dc * dc) * 0.25, 60.0); }
#endif
	ECLAIRE(d, s)
}
#endif
