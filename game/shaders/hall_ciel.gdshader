shader_type sky;
#include "res://shaders/couleur.gdshaderinc"
// Lumière d'ambiance du hall : trois boîtes à lumière au plafond, la baie devant, le sol sombre. Sert aux reflets des carrosseries.
uniform vec3 boites = vec3(1.0);
uniform vec3 fenetre = vec3(0.6, 0.75, 1.0);
uniform vec3 fond = vec3(0.020, 0.022, 0.028);
uniform vec3 filet = vec3(0.35, 0.55, 1.0);
void sky() {
	vec3 d = EYEDIR, c = fond * mix(0.5, 2.2, smoothstep(-0.4, 0.7, d.y));
	if (d.y > 0.03) { vec2 q = d.xz / d.y; for (int i = 0; i < 3; i++) { vec2 p = q - vec2((float(i) - 1.0) * 0.62, 0.0); c += vec3(1.0, 0.975, 0.94) * smoothstep(0.17, 0.12, abs(p.x)) * smoothstep(0.80, 0.70, abs(p.y)) * boites[i] * 12.0; } }
	float w = smoothstep(0.62, 0.74, -d.z) * smoothstep(-0.02, 0.05, d.y) * smoothstep(0.52, 0.42, d.y); c += fenetre * w * 1.5;
	c += filet * smoothstep(0.028, 0.012, abs(d.y - 0.10)) * smoothstep(0.62, 0.86, abs(d.x)) * 2.2;
	COLOR = cecr(c);
}
