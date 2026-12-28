shader_type sky;
#include "res://shaders/couleur.gdshaderinc"
// Image à 360° de l'atelier, prise à la place de la voiture : sert aux reflets et à la lumière d'ambiance des carrosseries.
uniform sampler2D reflets : filter_linear_mipmap, repeat_enable;
uniform vec3 tubes = vec3(1.0);
uniform vec3 jour = vec3(1.0);
void sky() { vec3 d = EYEDIR; vec4 t = textureLod(reflets, vec2(0.5 + atan(d.x, -d.z) / TAU, acos(clamp(d.y, -1.0, 1.0)) / PI), 0.0); COLOR = cecr(pow(t.rgb, vec3(2.2)) * 20.0 * (d.x < -0.3 ? tubes.x : (d.x < 0.3 ? tubes.y : tubes.z)) + min(pow(t.a, 2.2) * 20.0, 1.1) * jour); }
