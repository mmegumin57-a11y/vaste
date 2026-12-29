shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform vec4 nu; // nuages figés pendant le calcul d'une carte
#define CLD nu
// Calcule un morceau de la voûte céleste (téléphone) : mêmes nuages volumétriques que sur PC, étalés sur ~130 images.
#include "res://shaders/ciel.gdshaderinc"
uniform float cote = 1024.0;
uniform int pas = 44;
varying vec2 px;
void vertex() { px = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
void fragment() {
	vec2 q = (px / cote - 0.5) / 0.49; float r = length(q); if (r > 1.03) COLOR = vec4(0.0, 0.0, 0.0, 1.0);
	else {
		float y = pow(max(1.0 - r * r, 0.0), 1.0 / 0.7); vec3 d = vec3(normalize(q + vec2(1e-6, 0.0)) * sqrt(max(1.0 - y * y, 0.0)), y).xzy; vec3 T, c = atmo(d, T, 12, 4);
		float j = texelFetch(w_noise, ivec2(px) % 512, 0).a; vec4 k = clouds(d, j, pas); float o = 1.0 - k.a; c = c * k.a + mix(k.rgb, c * o, smoothstep(0.20, 0.015, d.y) * 0.85);
		vec3 e = sqrt(c / (1.004 + c)); COLOR = vec4(e + (fract(52.98 * fract(dot(px, vec2(0.0671, 0.00584)))) - 0.5) / 255.0, k.a);
	}
}
