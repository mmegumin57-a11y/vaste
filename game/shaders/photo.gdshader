shader_type canvas_item;
// Photo de lieu : coins arrondis, dégradé sombre en bas et à droite pour porter le texte.
uniform vec2 taille = vec2(900.0, 230.0); uniform float rayon = 20.0; uniform float ombre = 1.0;
varying vec2 v;
void vertex() { v = VERTEX / taille; }
void fragment() {
	vec2 p = (v - 0.5) * taille; vec2 q = abs(p) - taille * 0.5 + rayon; float d = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - rayon;
	vec4 c = texture(TEXTURE, UV); c.rgb *= mix(1.0, 1.0 - 0.78 * smoothstep(0.38, 1.0, v.y), ombre); c.rgb *= mix(1.0, 1.0 - 0.50 * smoothstep(0.62, 0.95, v.x), ombre); c.a *= smoothstep(0.75, -0.75, d); COLOR = c * vec4(vec3(1.0), COLOR.a);
}
