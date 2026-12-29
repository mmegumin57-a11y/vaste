// Téléphone : ombre des montagnes au-delà de la portée des ombres (tools/world/ombres_monts.py). À inclure après world.gdshaderinc, puis MONTS(position dans le monde) à la fin de vertex().
// Une matière qui transporte déjà l'ombre des nuages (csh) définit MONT_CSH avant l'inclusion et y multiplie OMBRE_MONT(position) : rien de plus à transporter jusqu'aux pixels, 2 % de gagnés.
// La carte est rangée sous celle des roches (w_roc) et lue dans vertex() : le téléphone n'accepte que 16 textures par pixel.
#ifdef HQ
#define MONTS(p)
#define OMBRE_MONT(p) 1.0
#else
global uniform float soleil_h; // heure du soleil ; -1 la nuit
#ifndef MONT_CSH
varying float mont_;
#undef MONT
#define MONT mont_
#endif
float ombre_mont(vec3 p) {
	if (soleil_h < 0.0) return 1.0;
	vec2 q = clamp(w_uv(p.xz, 768.0), 0.001, 0.999); vec4 m = textureLod(w_roc, vec2(q.x, q.y * 0.5 + 0.5), 0.0); float a = 5.0 + 14.0 * m.r, b = 5.0 + 14.0 * m.g;
	return mix(smoothstep(a - 0.08, a + 0.08, soleil_h) * (1.0 - smoothstep(b - 0.08, b + 0.08, soleil_h)), 1.0, smoothstep(25.0, 110.0, p.y - m.b * 1600.0 + 310.0));
}
#define MONTS(p) mont_ = ombre_mont(p)
#define OMBRE_MONT(p) ombre_mont(p)
#endif
