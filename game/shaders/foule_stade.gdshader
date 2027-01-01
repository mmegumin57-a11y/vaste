shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/perso.gdshaderinc"
#include "res://shaders/monts.gdshaderinc"
#include "res://shaders/foule_teintes.gdshaderinc"
// Foule : poses précalculées lues dans une texture (3 texels par os). INSTANCE_CUSTOM : rangée de départ, nombre d'images (négatif = animé par l'horloge ; la partie après la virgule accélère), phase, graine (sa partie entière donne la tenue de travail ou de soirée).
uniform sampler2D poses : filter_nearest, repeat_disable;
varying float ao_l; // ombre douce, pour light()
#define AOL ao_l
varying mat3 nm; varying flat float kit; // 1 : footballeur (short, chaussettes)
uniform vec3 ph_pos; uniform vec3 ph_dir = vec3(0.0, 0.0, -1.0); uniform float ph_e = 0.0; varying float ph_f; // phares du joueur : près d'eux, la peau et les habits renvoient moins, comme un œil qui s'adapte
mat4 os(int b, int r) { return transpose(mat4(texelFetch(poses, ivec2(b * 3, r), 0), texelFetch(poses, ivec2(b * 3 + 1, r), 0), texelFetch(poses, ivec2(b * 3 + 2, r), 0), vec4(0.0, 0.0, 0.0, 1.0))); }
void vertex() { MONTS((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
	vec4 ic = INSTANCE_CUSTOM; float n = abs(ic.y), vit = 1.0 - fract(n), ten = floor(ic.w); n = floor(n); float ph = fract(ic.z + (ic.y < 0.0 ? wtime / (n * 0.20 * vit) : 0.0)) * n; int r0 = int(ic.x + 0.5), f0 = int(floor(ph)), a = r0 + f0, b = r0 + int(mod(float(f0) + 1.0, n)); float t = fract(ph);
	ivec4 B = ivec4(CUSTOM0 * 255.0 + 0.5); vec4 W = CUSTOM1; W /= W.x + W.y + W.z + W.w; mat4 M = mat4(0.0);
	for (int i = 0; i < 4; i++) if (W[i] > 0.02) M += (os(B[i], a) * (1.0 - t) + os(B[i], b) * t) * W[i];
	lp = VERTEX; ln = NORMAL; mt = int(floor(CUSTOM2.a * 255.0 / 8.0 + 0.01)); ao_ = CUSTOM2.r; graine = ic.w - ten; VERTEX = (M * vec4(VERTEX, 1.0)).xyz; mat3 R = mat3(M); NORMAL = normalize(R * NORMAL); nm = mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * R;
	vec3 hp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - ph_pos; float dh = length(hp); ph_f = 1.0 / (1.0 + ph_e * night * smoothstep(0.55, 0.85, dot(hp, ph_dir) / max(dh, 0.01)) * 3.5 * exp(-dh * 0.055));
	vec3 t0, t1, t2, t3; teintes_gens(graine, t0, t1, t2, t3); if (ten > 0.5) tenue(int(ten), graine, t0, t1); kit = step(7.5, ten); if ((ten > 0.5 && ten < 3.5) || kit > 0.5) graine = 0.02 + 0.16 * graine; cTop = t0; cPant = t1; cPeau = t2; cHair = t3;
}
void fragment() { vec3 n = NORMAL, al, em; float ro, sp, me, cc; matiere(n, VIEW, nm, al, ro, sp, me, cc, em); if (kit > 0.5 && mt == 2 && lp.y < 0.60) { al = lp.y < 0.43 ? cTop * (0.8 + 0.3 * step(0.5, fract(lp.y * 30.0)) * step(0.36, lp.y)) : cPeau; em = al * lamp_light((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, 0.6); } NORMAL = n; ALBEDO = cecr(al * ph_f); ROUGHNESS = ro; SPECULAR = sp; METALLIC = me; CLEARCOAT = cc; CLEARCOAT_ROUGHNESS = 0.03; AO = ao_; ao_l = AO; EMISSION = cecr(em); }
#include "res://shaders/lumiere.gdshaderinc"
