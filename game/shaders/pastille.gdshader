shader_type canvas_item;
// Icône d'application : carré aux coins continus, dégradé vertical, léger reflet en haut.
uniform vec4 c1 : source_color = vec4(0.2, 0.6, 1.0, 1.0); uniform vec4 c2 : source_color = vec4(0.0, 0.3, 0.9, 1.0);
void fragment() {
	vec2 p = abs(UV * 2.0 - 1.0); float d = pow(pow(p.x, 5.0) + pow(p.y, 5.0), 0.2); float w = fwidth(d); vec4 c = mix(c1, c2, UV.y);
	c.rgb += 0.16 * smoothstep(1.0, 0.90, d) * smoothstep(0.93, 1.0, d) * smoothstep(0.5, 0.0, UV.y); c.a *= smoothstep(1.0, 1.0 - 1.6 * w, d); COLOR = c * vec4(vec3(1.0), COLOR.a);
}
