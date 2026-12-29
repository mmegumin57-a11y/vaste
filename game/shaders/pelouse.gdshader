shader_type spatial;
render_mode diffuse_burley;
#include "res://shaders/world.gdshaderinc"
// Pelouse du stade : bandes de tonte, lignes blanches du terrain, piste sombre autour. Coordonnées du modèle en mètres, but au nord et au sud.
varying vec3 q; varying vec3 wp; varying float ao_l;
#define AOL ao_l
float lig(float d, float w, float px) { return smoothstep(w * 0.5 + px, w * 0.5 - px * 0.2, abs(d)) * clamp(w / px, 0.0, 1.0); }
float arc(vec2 p, vec2 c, float r, float px) { return lig(length(p - c) - r, 0.13, px); }
void vertex() { q = VERTEX; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = q.xz, a = abs(p); float px = max(length(fwidth(p)) * 0.6, 0.004); vec4 n1 = texture(w_noise, p * 0.031), n2 = texture(w_noise, p * 0.47), n3 = texture(w_noise, p * vec2(2.9, 2.3)); float fin = 1.0 - smoothstep(0.02, 0.20, px);
	float ba = 0.5 + 0.5 * clamp(sin(p.y / 5.25 * PI) * 9.0, -1.0, 1.0), b2 = 0.5 + 0.5 * clamp(sin(p.x / 6.8 * PI) * 9.0, -1.0, 1.0); float te = step(a.x, 37.4) * step(a.y, 56.4); vec3 al = mix(vec3(0.040, 0.115, 0.018), vec3(0.070, 0.175, 0.030), mix(ba, b2, 0.28) * te + 0.4 * (1.0 - te)); al *= 0.80 + 0.40 * n1.r; al *= mix(1.0, 0.62 + 0.76 * n2.g * (0.6 + 0.8 * n3.r), 0.35 + 0.5 * fin);
	float us = smoothstep(9.0, 1.0, length(vec2(p.x, a.y - 49.0) / vec2(1.0, 0.5))) * smoothstep(0.45, 0.70, n2.r + 0.25 * n1.g); al = mix(al, vec3(0.115, 0.098, 0.045), us * 0.42); // usure devant les buts
	float l = 0.0; if (a.x < 34.1 && a.y < 52.6) { l = max(lig(a.x - 34.0, 0.13, px), max(lig(a.y - 52.5, 0.13, px), max(lig(p.y, 0.13, px), arc(p, vec2(0.0), 9.15, px)))); vec2 s = vec2(a.x, 52.5 - a.y); l = max(l, max(lig(s.x - 20.16, 0.13, px) * step(s.y, 16.56), lig(s.y - 16.5, 0.13, px) * step(s.x, 20.22))); l = max(l, max(lig(s.x - 9.16, 0.13, px) * step(s.y, 5.56), lig(s.y - 5.5, 0.13, px) * step(s.x, 9.22))); l = max(l, arc(s, vec2(0.0, 11.0), 9.15, px) * step(16.5, s.y)); l = max(l, smoothstep(0.16 + px, 0.16, min(length(p), length(s - vec2(0.0, 11.0)))) * clamp(0.2 / px, 0.0, 1.0)); l = max(l, arc(vec2(34.0 - a.x, 52.5 - a.y), vec2(0.0), 1.0, px)); }
	al = mix(al, vec3(0.62, 0.65, 0.62) * (0.8 + 0.3 * n3.g), l * 0.92); float bord = 1.0 - te; al = mix(al, vec3(0.050, 0.055, 0.072) * (0.8 + 0.4 * n2.b), bord);
	vec3 N = normalize(vec3((n3.r - 0.5) * 0.7 * fin, 1.0, (n3.g - 0.5) * 0.7 * fin)); NORMAL = normalize((VIEW_MATRIX * vec4(N, 0.0)).xyz); ALBEDO = cecr(al); ROUGHNESS = mix(0.86, 0.35, wet * 0.6); SPECULAR = 0.25; ao_l = 1.0; EMISSION = cecr(al * lamp_light(wp, 1.0));
}
#include "res://shaders/lumiere.gdshaderinc"
