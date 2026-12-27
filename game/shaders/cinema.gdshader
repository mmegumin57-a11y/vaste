shader_type canvas_item;
render_mode unshaded;
// Passe de cinéma : flou de vitesse radial, halo du soleil, contraste, ombres froides et hautes lumières chaudes.
uniform sampler2D ecran : hint_screen_texture, repeat_disable, filter_linear;
uniform vec3 ombre = vec3(0.93, 0.98, 1.07); uniform vec3 haute = vec3(1.03, 1.01, 0.97); uniform float contraste = 0.3; uniform float vib = 0.28;
uniform float flou = 0.0; uniform vec2 fuite = vec2(0.5); uniform vec4 masque = vec4(0.5, 0.6, 0.0, 0.0); uniform float asp = 1.78;
uniform vec3 soleil = vec3(0.5, 0.5, 0.0); uniform vec3 soleil_c = vec3(1.0, 0.75, 0.45); uniform float img = 0.0; uniform float vign = 0.16;
float ign(vec2 p) { return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715)))); }
void fragment() {
	vec2 d = UV - fuite; float r = length(d * vec2(asp, 1.0)), k = flou * smoothstep(0.10, 0.98, r) * 0.098, b = ign(FRAGCOORD.xy + img * 5.588); if (masque.z > 0.0) k *= smoothstep(0.80, 1.45, length((UV - masque.xy) / masque.zw)); vec3 c;
	if (k > 0.0012) { c = vec3(0.0); for (int i = 0; i < 10; i++) c += textureLod(ecran, UV - d * k * (float(i) + b) * 0.1, 0.0).rgb; c *= 0.1; } else c = textureLod(ecran, UV, 0.0).rgb;
	if (soleil.z > 0.003) { vec2 s = (UV - soleil.xy) * vec2(asp, 1.0); float l = length(s); vec3 h = soleil_c * (exp(-l * 3.4) * 0.30 + exp(-l * 11.0) * 0.35) + soleil_c * exp(-abs(s.y) * 95.0) * exp(-abs(s.x) * 2.6) * 0.13; vec2 g = (vec2(0.5) - soleil.xy); for (int i = 0; i < 3; i++) { vec2 q = (UV - soleil.xy - g * (0.75 + 0.55 * float(i))) * vec2(asp, 1.0); h += mix(vec3(0.35, 0.65, 1.0), vec3(1.0, 0.55, 0.25), float(i) * 0.5) * smoothstep(0.045 + 0.02 * float(i), 0.035, length(q)) * 0.022; } c = 1.0 - (1.0 - c) * (1.0 - clamp(h * soleil.z, 0.0, 1.0)); }
	float l = dot(c, vec3(0.2126, 0.7152, 0.0722)); c = mix(c, c * c * (3.0 - 2.0 * c), contraste); c *= mix(ombre, vec3(1.0), smoothstep(0.0, 0.42, l)); c *= mix(vec3(1.0), haute, smoothstep(0.38, 0.95, l));
	float sa = max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b)); c = mix(vec3(dot(c, vec3(0.2126, 0.7152, 0.0722))), c, 1.0 + vib * (1.0 - sa));
	vec2 v = (UV - 0.5) * vec2(1.0, 0.9); c *= 1.0 - vign * smoothstep(0.30, 0.78, length(v)); c += (b - 0.5) / 160.0; COLOR = vec4(c, 1.0);
}
