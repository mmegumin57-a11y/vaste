shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/gens_reels.gdshaderinc"
#include "res://shaders/monts.gdshaderinc"
#include "res://shaders/foule_teintes.gdshaderinc"
// Foule : poses précalculées lues dans une texture (3 texels par os). INSTANCE_CUSTOM : rangée de départ, nombre d'images (négatif = animé par l'horloge ; la partie après la virgule accélère), phase, graine (sa partie entière donne la tenue de travail ou de soirée).
uniform sampler2D poses : filter_nearest, repeat_disable;
varying float ao_l; // ombre douce, pour light()
#define AOL ao_l
varying float ht;
uniform vec3 ph_pos; uniform vec3 ph_dir = vec3(0.0, 0.0, -1.0); uniform float ph_e = 0.0; varying float ph_f; // phares du joueur : près d'eux, la peau et les habits renvoient moins, comme un œil qui s'adapte
mat4 os(int b, int r) { return transpose(mat4(texelFetch(poses, ivec2(b * 3, r), 0), texelFetch(poses, ivec2(b * 3 + 1, r), 0), texelFetch(poses, ivec2(b * 3 + 2, r), 0), vec4(0.0, 0.0, 0.0, 1.0))); }
mat4 pose(vec3 c, ivec4 B, vec4 W) { // squelette de la personne : c = rangée de départ, nombre d'images, phase
	float n = abs(c.y), vit = 1.0 - fract(n); n = floor(n); float ph = fract(c.z + (c.y < 0.0 ? wtime / (n * 0.20 * vit) : 0.0)) * n; int r0 = int(c.x + 0.5), f0 = int(floor(ph)), a = r0 + f0, b = r0 + int(mod(float(f0) + 1.0, n)); float t = fract(ph); mat4 M = mat4(0.0);
	for (int i = 0; i < 4; i++) if (W[i] > 0.02) M += (os(B[i], a) * (1.0 - t) + os(B[i], b) * t) * W[i];
	return M; }
void vertex() { MONTS((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
	vec4 ic = INSTANCE_CUSTOM; vec4 av = COLOR; // geste précédent, et sa part dans le mélange
	ivec4 B = ivec4(CUSTOM0 * 255.0 + 0.5); vec4 W = CUSTOM1; W /= W.x + W.y + W.z + W.w; mat4 M = pose(ic.xyz, B, W); if (av.a > 0.01) M = M * (1.0 - av.a) + pose(av.rgb, B, W) * av.a;
	mt = int(floor(CUSTOM2.a * 255.0 / 8.0 + 0.01)); float ten = floor(ic.w); graine = ic.w - ten; VERTEX = (M * vec4(VERTEX, 1.0)).xyz; NORMAL = normalize(mat3(M) * NORMAL); ht = (MODEL_MATRIX * vec4(NORMAL, 0.0)).y;
	vec3 hp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - ph_pos; float dh = length(hp); ph_f = 1.0 / (1.0 + ph_e * night * smoothstep(0.55, 0.85, dot(hp, ph_dir) / max(dh, 0.01)) * 3.5 * exp(-dh * 0.055));
	vec3 t0, t1, t2, t3; teintes_gens(graine, t0, t1, t2, t3); if (ten > 0.5) tenue(int(ten), graine, t0, t1); cTop = t0; teint = ten > 0.5 ? 1.0 : step(0.35, h1(graine * 11.3)); // un sur trois garde la couleur de la photo
}
void fragment() { if (vide(UV)) discard; vec3 n = NORMAL, al; float ro, sp; reel(UV, VERTEX, ht, n, al, ro, sp); NORMAL = n; ALBEDO = cecr(al * ph_f); ROUGHNESS = ro; SPECULAR = sp; AO = 1.0; ao_l = 1.0; }
#include "res://shaders/lumiere.gdshaderinc"
