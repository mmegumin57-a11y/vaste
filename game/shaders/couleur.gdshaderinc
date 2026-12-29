// Couleurs : sur PC tout est linéaire. Sur téléphone, Godot lit les textures sans les décoder et décode lui-même ALBEDO, EMISSION et le ciel : clin() à l'entrée, cecr() à la sortie.
global uniform float expo_ecran; // téléphone : exposition appliquée à l'image
global uniform vec3 amb_tel; // téléphone : lumière ambiante moyenne
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
vec3 clin(vec3 x) { return x * (x * (x * 0.305306011 + 0.682171111) + 0.012522878); }
vec4 clin4(vec4 c) { return vec4(clin(c.rgb), c.a); }
vec3 cecr(vec3 y) { y = max(y, vec3(0.0)); vec3 x = (sqrt(0.000157 + 2.728684 * y) - 0.012523) * 0.732954; x -= (x * (x * (x * 0.305306 + 0.682171) + 0.012523) - y) / (0.012523 + x * (1.364342 + x * 0.915918)); x -= (x * (x * (x * 0.305306 + 0.682171) + 0.012523) - y) / (0.012523 + x * (1.364342 + x * 0.915918)); return x; }
// Sur téléphone les mélanges se font sur les couleurs déjà encodées : cadd() pour une lumière ajoutée (f = clarté du fond), calp() pour l'opacité d'un voile clair.
vec3 cadd(vec3 y, float f) { return pow(max(pow(y + f, vec3(0.4545)) - pow(f, 0.4545), vec3(0.0)), vec3(2.2)); }
float calp(float a) { return pow(clamp(a, 0.0, 1.0), 0.72); }
// Image relue par un effet (eau, pare-brise) : lumière de la scène × exposition e, encodée. La courbe de l'appareil photo n'est appliquée qu'à la toute fin, par la table de cinema.gd.
vec3 cscr(vec3 s, float e) { return clin(s) / e; }
// Le soleil (lumière avec ombres) est dessiné dans une seconde passe et ajouté à une image déjà encodée : enc(a) + enc(b) dépasse enc(a + b), d'où un soleil trop fort et des blancs brûlés.
// soleil_tel() renvoie la lumière à fournir pour que la somme soit juste. s : soleil reçu, albédo compris ; b : lumière déjà dessinée à cet endroit (AOL : ombre douce de la matière, ao_l ou 1).
vec3 soleil_tel(vec3 s, vec3 b) { b *= expo_ecran; return clin(cecr(min(b + s * expo_ecran, vec3(1.0))) - cecr(min(b, vec3(1.0)))) / expo_ecran; }
#ifndef MONT
#define MONT 1.0 // part de soleil qui passe au-dessus des montagnes (monts.gdshaderinc)
#endif
#define ECLAIRE(d, s) if (!LIGHT_IS_DIRECTIONAL) { DIFFUSE_LIGHT += (d); SPECULAR_LIGHT += (s); } else if (ATTENUATION * MONT > 0.001) SPECULAR_LIGHT += soleil_tel((ALBEDO * (d) + (s)) * MONT, ALBEDO * amb_tel * AOL);
#else
#define cadd(y, f) (y)
#define calp(a) (a)
#define cscr(s, e) (s)
#define ECLAIRE(d, s) DIFFUSE_LIGHT += (d); SPECULAR_LIGHT += (s);
#define clin(x) (x)
#define clin4(x) (x)
#define cecr(x) (x)
#endif
