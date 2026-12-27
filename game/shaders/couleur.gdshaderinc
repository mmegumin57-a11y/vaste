// Couleurs : sur PC tout est linéaire. Sur téléphone, Godot lit les textures sans les décoder et décode lui-même ALBEDO, EMISSION et le ciel : clin() à l'entrée, cecr() à la sortie.
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
vec3 clin(vec3 x) { return x * (x * (x * 0.305306011 + 0.682171111) + 0.012522878); }
vec4 clin4(vec4 c) { return vec4(clin(c.rgb), c.a); }
vec3 cecr(vec3 y) { y = max(y, vec3(0.0)); vec3 x = (sqrt(0.000157 + 2.728684 * y) - 0.012523) * 0.732954; x -= (x * (x * (x * 0.305306 + 0.682171) + 0.012523) - y) / (0.012523 + x * (1.364342 + x * 0.915918)); x -= (x * (x * (x * 0.305306 + 0.682171) + 0.012523) - y) / (0.012523 + x * (1.364342 + x * 0.915918)); return x; }
// Sur téléphone les mélanges se font sur les couleurs déjà encodées : cadd() pour une lumière ajoutée (f = clarté du fond), calp() pour l'opacité d'un voile clair.
vec3 cadd(vec3 y, float f) { return pow(max(pow(y + f, vec3(0.4545)) - pow(f, 0.4545), vec3(0.0)), vec3(2.2)); }
float calp(float a) { return pow(clamp(a, 0.0, 1.0), 0.72); }
#else
#define cadd(y, f) (y)
#define calp(a) (a)
#define clin(x) (x)
#define clin4(x) (x)
#define cecr(x) (x)
#endif
