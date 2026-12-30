shader_type spatial;
render_mode world_vertex_coords, cull_disabled, diffuse_lambert;
#include "res://shaders/world.gdshaderinc"
// Carpes géantes du Val des Pétales : elles tournent sous la surface et bondissent hors de l'eau, sommet par sommet.
uniform vec4 zone = vec4(0.0, 22.0, 0.0, 150.0); // centre, rayon est-ouest
uniform vec4 forme = vec4(120.0, 6.0, 0.0, 8.0); // rayon nord-sud, vitesse, phase (m), hauteur du bond
uniform float ecart = 230.0; // distance entre deux bonds
uniform vec3 fond_c = vec3(0.80, 0.76, 0.68);
uniform vec3 tache = vec3(0.78, 0.16, 0.035);
varying float ao_l;
#define AOL ao_l
varying vec3 wp; varying vec3 lp; varying float nage;
vec3 chem(float s) { float a = s / (zone.w * 0.5 + forme.x * 0.5), d = (fract(s / ecart) - 0.5) * ecart; return zone.xyz + vec3(cos(a) * zone.w, forme.w * exp(-d * d / 98.0) - 1.4 * exp(-(abs(d) - 26.0) * (abs(d) - 26.0) / 160.0), sin(a) * forme.x); }
void vertex() {
	vec3 l = VERTEX, n = NORMAL; float s = wtime * forme.y + forme.z - l.z; vec3 p = chem(s), T = normalize(chem(s + 1.0) - chem(s - 1.0)), rx = normalize(cross(T, vec3(0.0, 1.0, 0.0))), uy = cross(rx, T); lp = l;
	p += rx * 0.85 * sin(wtime * 1.7 - l.z * 0.42 + forme.z) * smoothstep(-3.0, 8.0, l.z); VERTEX = p + rx * l.x + uy * l.y; NORMAL = normalize(rx * n.x + uy * n.y - T * n.z); nage = step(1.5, CUSTOM1.x * 255.0) * step(CUSTOM1.x * 255.0, 2.5); wp = VERTEX;
}
void fragment() {
	float a = texture(w_noise, vec2(lp.z * 0.052 + forme.z * 0.013, lp.y * 0.07 + abs(lp.x) * 0.05)).r, q = smoothstep(0.50, 0.56, a), no = smoothstep(0.66, 0.70, texture(w_noise, lp.zy * 0.09 + forme.z).g); vec2 e = vec2(lp.z * 2.1, lp.y * 2.6 + floor(lp.z * 2.1) * 0.5); vec2 f = fract(e) - 0.5; float ec = smoothstep(0.52, 0.30, length(f)); vec3 al = mix(fond_c, tache, q); al = mix(al, vec3(0.030, 0.028, 0.030), no * 0.8 * (1.0 - q * 0.4)); al *= 0.74 + 0.26 * ec; al = mix(al, mix(al, vec3(0.90, 0.84, 0.78), 0.55), smoothstep(-0.2, -0.9, normalize(lp.xy + vec2(0.0, 0.001)).y)); if (nage > 0.5) al = mix(tache, fond_c, 0.35) * (0.7 + 0.3 * sin(lp.x * 9.0 + lp.y * 11.0));
	if (!FRONT_FACING) NORMAL = -NORMAL; if (wp.y < 26.0) al *= exp(-(26.0 - wp.y) * vec3(0.16, 0.035, 0.03)); ALBEDO = cecr(al); EMISSION = cecr(al * lamp_light(wp, 0.8)); ROUGHNESS = wp.y > 26.0 ? 0.16 : 0.5; SPECULAR = 0.5; AO = 1.0; ao_l = 1.0;
}
#include "res://shaders/lumiere.gdshaderinc"
