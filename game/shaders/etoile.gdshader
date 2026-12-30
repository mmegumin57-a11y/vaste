shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, unshaded;
#include "res://shaders/world.gdshaderinc"
// Grandes étoiles de verre du stade : voile translucide, nervures parallèles aux bords, lumière qui part des arêtes. UV.x : 0 au bord, 1 au centre. CUSTOM0 : couleur, CUSTOM1.g : numéro d'étoile.
global uniform vec4 sky_h;
uniform float joie = 0.0; // un but : les étoiles battent
varying vec3 wp; varying vec3 co; varying float k;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; co = pow(CUSTOM0.rgb, vec3(2.2)); k = CUSTOM1.g * 255.0; }
void fragment() {
	vec3 n = normalize(NORMAL), v = normalize(cam_pos - wp); float fr = pow(1.0 - abs(dot(n, VIEW)), 3.0), e = UV.x, px = max(fwidth(e), 1e-4), nu = lumieres(wp + vec3(0.0, 1.0, 0.0));
	float ner = 0.0; for (int i = 1; i < 6; i++) ner = max(ner, smoothstep(0.006 + px, 0.006, abs(e - float(i) * 0.165)) * clamp(0.012 / px, 0.15, 1.0)); float av = fwidth(UV.y); ner = max(ner, smoothstep(0.018 + av, 0.018, abs(fract(UV.y * 3.0 + 0.5) - 0.5)) * 0.6 * step(0.04, e));
	float on = 0.5 + 0.5 * sin(wtime * 0.9 - e * 5.0 + k * 0.9), ba = joie * (0.5 + 0.5 * sin(wtime * 11.0 - e * 9.0)), hal = exp(-e * 7.0), bri = texture(w_noise, wp.xz * 0.012 + vec2(wtime * 0.003, k * 0.13)).r;
	vec3 jr = mix(sky_h.rgb * 1.1 + sun_col * 0.05, co * (0.5 + 0.8 * sun_col * 0.2), 0.30), c = jr * (0.55 + 0.35 * bri) + ner * jr * 0.8; float a = mix(0.42, 0.72, fr) + ner * 0.30 + hal * 0.12;
	c = mix(c, co * (0.42 + 0.22 * on + 0.16 * bri + 1.5 * hal + 0.55 * ner + 1.1 * ba), nu); a = mix(a, 0.40 + 0.10 * on + 0.42 * hal + 0.30 * ner + 0.2 * fr, nu);
	ALBEDO = cecr(c); ALPHA = calp(clamp(a, 0.0, 0.92));
}
