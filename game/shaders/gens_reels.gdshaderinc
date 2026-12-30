// Passants réalistes : photo des vêtements, du visage et des cheveux. UV : image réunie (corps à gauche, visage et cheveux à droite). mt : 0 visage, 1 corps, 5 cheveux et cils.
#include "res://shaders/world.gdshaderinc"
uniform sampler2D photo : source_color, filter_linear_mipmap_anisotropic, repeat_disable; // alpha : cheveux découpés ; sur le corps, partie du haut qu'on peut reteindre
uniform sampler2D relief : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform float relief_k = 0.0; // force du relief (PC, de près)
uniform float clair = 0.2; // clarté moyenne du haut sur la photo
varying flat int mt; varying flat float graine; varying flat vec3 cTop; varying flat float teint; // teint : 1 si le haut change de couleur
float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
bool vide(vec2 uv) { vec4 c = texture(photo, uv); return mt == 5 && c.a * (1.0 + NIVMIP(photo, uv) * 0.22) < 0.42; }
void reel(vec2 uv, vec3 pv, float haut, inout vec3 n, out vec3 al, out float ro, out float sp) {
	vec4 c = clin4(texture(photo, uv)); al = c.rgb; ro = mt == 1 ? 0.86 : (mt == 0 ? 0.56 : 0.88); sp = mt == 1 ? 0.22 : (mt == 0 ? 0.36 : 0.10); // cheveux mats : sinon les mèches brillent en gris
	if (mt == 1 && teint > 0.5) { float l = dot(al, vec3(0.30, 0.59, 0.11)) / max(clair, 0.004); al = mix(al, cTop * clamp(l, 0.0, 2.6), c.a); }
	al = al / (1.0 + 0.55 * max(max(al.r, al.g), al.b)) * 1.06; // un tissu blanc réel renvoie 60 à 70 % de la lumière, pas 95 %
#ifdef HQ
	if (relief_k > 0.0) { vec2 r = texture(relief, uv).rg * 2.0 - 1.0; vec3 dx = dFdx(pv), dy = dFdy(pv); vec2 ux = dFdx(uv), uy = dFdy(uv); vec3 a = cross(dy, n), b = cross(n, dx), T = a * ux.x + b * uy.x, B = a * ux.y + b * uy.y; float m = max(dot(T, T), dot(B, B)); if (m > 1e-12) n = normalize(n + (T * r.x - B * r.y) * inversesqrt(m) * relief_k); }
#endif
	float w = wet * smoothstep(-0.2, 0.7, haut); al *= 1.0 - w * 0.35; ro = mix(ro, 0.38, w * 0.6);
}
