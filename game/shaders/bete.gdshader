shader_type spatial;
render_mode world_vertex_coords, cull_disabled, diffuse_lambert;
#include "res://shaders/world.gdshaderinc"
// Géants des profondeurs : le corps entier suit sa trajectoire, sommet par sommet. serpent 0 : baleine, 1 : serpent de mer
uniform vec4 zone = vec4(0.0, -100.0, 0.0, 400.0); // centre, demi-longueur est-ouest
uniform vec2 forme = vec2(120.0, 10.0); // demi-longueur nord-sud, montée et descente
uniform float vit = 4.0;
uniform float serpent = 0.0;
varying float ao_l;
#define AOL ao_l
varying vec3 tint; varying float feu; varying vec3 wp; varying vec3 lp;
vec3 chem(float s) { float a = s / (zone.w * 0.72 + forme.x * 0.28); return zone.xyz + vec3(cos(a) * zone.w, forme.y * sin(a * 2.0 + 0.6), sin(a) * forme.x); }
vec3 lin(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c)); }
void vertex() {
	vec3 l = VERTEX, n = NORMAL; float s = wtime * vit - l.z; vec3 p = chem(s), T = normalize(chem(s + 1.5) - chem(s - 1.5)), rx = normalize(cross(T, vec3(0.0, 1.0, 0.0))), uy = cross(rx, T); lp = l;
	float on = serpent > 0.5 ? 3.2 * sin(wtime * 0.95 + l.z * 0.135) * smoothstep(-4.0, 22.0, l.z) : 1.25 * sin(wtime * 0.85 - l.z * 0.20) * smoothstep(-5.0, 14.0, l.z), dv = serpent > 0.5 ? 0.0 : on; if (serpent > 0.5) p += rx * on + uy * 0.9 * sin(wtime * 0.6 + l.z * 0.09); else p += uy * dv;
	VERTEX = p + rx * l.x + uy * l.y; NORMAL = normalize(rx * n.x + uy * n.y - T * n.z); tint = lin(CUSTOM0.rgb); feu = step(11.5, CUSTOM1.x * 255.0) * step(CUSTOM1.x * 255.0, 12.5); wp = VERTEX;
}
void fragment() {
	float n = texture(w_noise, lp.zy / 7.0 + lp.x * 0.05).r, m = texture(w_noise, lp.zx / 2.1).g, ve = smoothstep(0.1, -0.9, normalize(lp.xy + vec2(0.0, 0.001)).y); vec3 al = tint * (0.55 + 0.9 * n) * (0.8 + 0.4 * m); if (feu < 0.5) al = mix(al, serpent > 0.5 ? tint * 2.2 : vec3(0.42, 0.45, 0.46) * (0.7 + 0.5 * m), ve * 0.75); if (serpent < 0.5 && lp.y < -0.2 && lp.z < -1.0) al *= 0.72 + 0.28 * smoothstep(0.15, 0.4, abs(fract(lp.x * 3.4) - 0.5)); // sillons de la gorge
	if (!FRONT_FACING) NORMAL = -NORMAL; al *= sous_lum(wp, 0.6); float pu = 0.45 + 0.55 * sin(wtime * 1.6 - lp.z * 0.22); ALBEDO = cecr(al); EMISSION = cecr(al * lamp_light(wp, 0.8) + feu * tint * (0.5 + 2.6 * pu * pu)); ROUGHNESS = 0.42; SPECULAR = 0.35; AO = 1.0; ao_l = 1.0;
}
#include "res://shaders/lumiere.gdshaderinc"
