shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
#include "res://shaders/world.gdshaderinc"
#include "res://shaders/monts.gdshaderinc"
// Public : une carte par personne, vue choisie selon l'angle, geste animé. INSTANCE_CUSTOM : modèle, geste (0 acclame, 1 applaudit, 2 debout, 3 assis, 4 téléphone), phase, graine.
uniform sampler2D gp : filter_linear_mipmap_anisotropic, repeat_disable; // peau, cheveux, haut, pantalon
uniform sampler2D gn : filter_linear_mipmap, repeat_disable; // normale xy, occlusion, couverture
varying float ao_l; // ombre douce, pour light()
#define AOL ao_l
varying flat vec3 cTop; varying flat vec3 cPant; varying flat vec3 cPeau; varying flat vec3 cHair; varying flat vec3 bx; varying flat vec3 bz; varying flat float mir; varying flat float csh;
#ifdef STADE
uniform vec3 centre; uniform vec4 etat = vec4(0.0, 0.0, -9.0, 0.0); // joie des deux camps, angle de la ola
varying flat float ecl; // éclair d'un téléphone
#endif
float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
#include "res://shaders/foule_teintes.gdshaderinc"
void vertex() { MONTS(MODEL_MATRIX[3].xyz);
	vec3 o = MODEL_MATRIX[3].xyz, cp = INV_VIEW_MATRIX[3].xyz, f = normalize(-MODEL_MATRIX[2].xyz); float sc = length(MODEL_MATRIX[1].xyz), g = INSTANCE_CUSTOM.w, ph = INSTANCE_CUSTOM.z; vec2 d = normalize(cp.xz - o.xz + vec2(1e-4)); float a = atan(f.x * d.y - f.z * d.x, dot(f.xz, d)), aa = abs(a); int v = aa < 0.44 ? 0 : aa < 1.44 ? 1 : aa < 2.57 ? 2 : 3, ge = int(INSTANCE_CUSTOM.y + 0.5), c = 5;
#ifdef STADE
	float cote = step(0.0, o.x - centre.x + 14.0 * (h1(g * 5.7) - 0.5)), an = atan(o.z - centre.z, o.x - centre.x) + 3.14159, fr = etat.z - an; if ((etat.z > -5.0 && fr > 0.0 && fr < 0.42) || h1(g * 91.0) < (cote > 0.5 ? etat.y : etat.x)) ge = 0; ecl = step(0.9985, h1(g * 77.0 + floor(wtime * 5.0) * 0.137)) * lumieres(o);
#endif
	 mir = (v == 1 || v == 2) && a < 0.0 ? -1.0 : 1.0; float saut = 0.0;
	if (ge == 0) { float k = fract(wtime * (1.1 + 0.5 * ph) + ph * 7.0) * 4.0; int q = int(k); c = q == 3 ? 1 : q; saut = 0.10 * abs(sin(k * 1.5708)) * step(0.4, h1(g * 13.0)); } else if (ge == 1) c = fract(wtime * (3.0 + ph) + ph * 5.0) < 0.5 ? 3 : 4; else if (ge == 3) c = 6; else if (ge == 4) c = 7;
	bz = vec3(d.x, 0.0, d.y); bx = vec3(d.y, 0.0, -d.x); vec2 u = UV; VERTEX = o + (bx * (u.x - 0.5) * 1.1 + vec3(0.0, (1.0 - u.y) * 2.2 - (ge == 3 ? 0.51 : 0.06) + saut, 0.0)) * sc; if (mir < 0.0) u.x = 1.0 - u.x; UV = (vec2(float(c + (v % 2) * 8), INSTANCE_CUSTOM.x + float((v / 2) * 5)) + clamp(u, 0.015, 0.985)) / vec2(16.0, 10.0); NORMAL = bz; csh = cloud_shadow(o); vec3 t0, t1, t2, t3; teintes_gens(g, t0, t1, t2, t3); 
#ifdef STADE
	if (h1(g * 23.0) < 0.62) t0 = mix(vec3(0.030, 0.34, 0.60), vec3(0.62, 0.050, 0.22), cote) * (0.6 + 0.6 * h1(g * 41.0)); else if (h1(g * 23.0) < 0.74) t0 = vec3(0.62);
#endif
	cTop = t0; cPant = t1; cPeau = t2; cHair = t3;
}
void fragment() {
	vec4 w = texture(gp, UV), n = texture(gn, UV); float k = max(n.a, 0.02), mip = NIVMIP(gn, UV); ALPHA = n.a * (1.0 + mip * 0.20); ALPHA_SCISSOR_THRESHOLD = 0.45; vec3 al = (cPeau * w.r + cHair * w.g + cTop * w.b + cPant * w.a + vec3(0.045) * max(n.a - w.r - w.g - w.b - w.a, 0.0)) / k; vec2 q = clamp(n.rg / k * 2.0 - 1.0, -1.0, 1.0); float ao = clamp(n.b / k, 0.0, 1.0);
	vec3 wn = normalize(bx * q.x * mir + vec3(0.0, q.y, 0.0) + bz * sqrt(max(1.0 - dot(q, q), 0.02))); ALBEDO = cecr(al * mix(0.55, 1.0, ao)); NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz); AO = ao; ao_l = AO; ROUGHNESS = 0.85; SPECULAR = 0.2; EMISSION = cecr(al * lamp_light((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, 0.6) * 0.38);
#ifdef STADE
	EMISSION = cecr(al * lamp_light((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, 0.6) + vec3(0.8, 0.9, 1.0) * 7.0 * ecl);
#endif
}
#include "res://shaders/lumiere.gdshaderinc"
