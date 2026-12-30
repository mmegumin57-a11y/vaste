shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/gens_reels.gdshaderinc"
// Cuisson du public lointain (tools/jeux/gens.json) : 0 couleur (racine carrée), 1 partie à reteindre et sa clarté, 2 normale.
uniform sampler2D poses : filter_nearest, repeat_disable; uniform int passe = 0;
mat4 os(int b, int r) { return transpose(mat4(texelFetch(poses, ivec2(b * 3, r), 0), texelFetch(poses, ivec2(b * 3 + 1, r), 0), texelFetch(poses, ivec2(b * 3 + 2, r), 0), vec4(0.0, 0.0, 0.0, 1.0))); }
void vertex() { vec4 ic = INSTANCE_CUSTOM; int a = int(ic.x + 0.5); ivec4 B = ivec4(CUSTOM0 * 255.0 + 0.5); vec4 W = CUSTOM1; W /= W.x + W.y + W.z + W.w; mat4 M = mat4(0.0); for (int i = 0; i < 4; i++) if (W[i] > 0.02) M += os(B[i], a) * W[i];
	mt = int(floor(CUSTOM2.a * 255.0 / 8.0 + 0.01)); graine = 0.0; teint = 0.0; cTop = vec3(0.0); VERTEX = (M * vec4(VERTEX, 1.0)).xyz; NORMAL = normalize(mat3(M) * NORMAL); }
void fragment() { if (vide(UV)) discard; vec3 n = normalize(NORMAL); if (n.z < 0.0) n = -n; vec4 c = texture(photo, UV); float m = mt == 1 ? c.a : 0.0, l = dot(c.rgb, vec3(0.30, 0.59, 0.11)) / max(clair, 0.004);
	ALBEDO = passe == 0 ? sqrt(c.rgb) : passe == 1 ? vec3(m, clamp(l / 2.6, 0.0, 1.0), 0.0) : n * 0.5 + 0.5; }
