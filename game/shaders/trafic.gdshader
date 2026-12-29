shader_type spatial;
render_mode cull_back, diffuse_burley;
#include "res://shaders/world.gdshaderinc"
#include "res://shaders/monts.gdshaderinc"
// Voitures de circulation, dessinées par centaines : carrosserie légère habillée par quatre vues de la voiture détaillée (peaux.png).
// INSTANCE_CUSTOM : couleur, a = frein 1, clignotant gauche 2, droit 4, garée 8.
uniform sampler2D peaux : filter_linear_mipmap_anisotropic, repeat_disable; // R peinture, V gris, B feux, A brillance
uniform vec2 cell; uniform vec3 b0; uniform vec3 b1;
varying float ao_l; // ombre douce, pour light()
#define AOL ao_l
varying float vern_; // vernis, pour light()
varying flat vec4 ic; varying vec3 wp; varying vec3 lp; varying vec3 ln;
void vertex() { MONTS((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz); ic = INSTANCE_CUSTOM; lp = VERTEX; ln = NORMAL; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
vec4 vue(vec2 o, vec2 t, vec2 q, vec2 dx, vec2 dy) { vec2 k = t / vec2(2048.0, 1024.0); return textureGrad(peaux, (cell + o + clamp(q, 1.5 / t, 1.0 - 1.5 / t) * t) / vec2(2048.0, 1024.0), dx * k, dy * k); }
void fragment() {
	int f = int(ic.a + 0.5); bool gare = (f & 8) != 0; float on = gare ? 0.0 : smoothstep(0.25, 0.5, night); vec3 q = (lp - b0) / (b1 - b0), dx = dFdx(q), dy = dFdy(q), n = normalize(ln), w = pow(abs(n), vec3(5.0)); float bas = step(n.y, 0.0) * w.y; w.y *= step(0.0, n.y); w /= w.x + w.y + w.z + bas + 1e-4; vec4 c = vec4(0.0);
	if (w.x > 0.03) c += vue(vec2(0.0), vec2(512.0, 128.0), vec2(q.z, 1.0 - q.y), vec2(dx.z, -dx.y), vec2(dy.z, -dy.y)) * w.x;
	if (w.z > 0.03) c += vue(n.z < 0.0 ? vec2(0.0, 128.0) : vec2(128.0), vec2(128.0), vec2(q.x, 1.0 - q.y), vec2(dx.x, -dx.y), vec2(dy.x, -dy.y)) * w.z;
	if (w.y > 0.03) c += vue(vec2(256.0, 128.0), vec2(256.0, 128.0), q.zx, dx.zx, dy.zx) * w.y;
	vec3 al = ic.rgb * c.r + vec3(c.g * c.g) + 0.003, em = vec3(0.0); float feu = smoothstep(0.35, 0.8, c.b), pe = smoothstep(0.1, 0.5, c.r);
	if (feu > 0.01) { if (q.z < 0.5) em = vec3(1.0, 0.95, 0.85) * on * 14.0 * feu; else { al = mix(al, vec3(0.20, 0.006, 0.008), feu); em = vec3(1.0, 0.03, 0.02) * (on * 1.6 + ((f & 1) != 0 ? 7.0 : 0.08)) * feu; } float cl = step(0.5, fract(wtime * 1.45)) * float((f & (lp.x < 0.0 ? 2 : 4)) != 0) * smoothstep(0.30, 0.36, abs(q.x - 0.5)); em = mix(em, vec3(1.0, 0.36, 0.02) * 8.0 * feu, cl); }
	float ro = mix(0.80, 0.07, c.a); ro = mix(ro, 0.33, pe); ro *= mix(1.0, 0.55, wet); vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); float ao = mix(0.45, 1.0, smoothstep(0.02, 0.30, q.y)); em += al * lamp_light(wp, wn.y) * ao;
	ALBEDO = cecr(al); ROUGHNESS = ro; METALLIC = 0.2 * pe; SPECULAR = 0.5; CLEARCOAT = max(pe, c.a * 0.6); vern_ = CLEARCOAT; CLEARCOAT_ROUGHNESS = 0.04; EMISSION = cecr(em); AO = ao; ao_l = AO; AO_LIGHT_AFFECT = 0.25;
}
#define VERNIS
#include "res://shaders/lumiere.gdshaderinc"
