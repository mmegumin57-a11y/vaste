shader_type canvas_item;
// Image de la mini-carte posée sur le jeu, bords fondus. plein = 1 : carte plein écran, sans fondu.
uniform float plein = 0.0; uniform vec2 taille = vec2(340.0, 206.0);
void fragment() {
	vec2 p = UV * taille, m = taille * vec2(0.13, 0.0); float a = smoothstep(0.0, m.x, p.x) * smoothstep(0.0, m.x, taille.x - p.x) * smoothstep(0.0, taille.y * 0.26, p.y) * smoothstep(0.0, taille.y * 0.15, taille.y - p.y);
	COLOR = vec4(texture(TEXTURE, UV).rgb, mix(a, 1.0, plein) * COLOR.a);
}
