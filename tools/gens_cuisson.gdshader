shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/perso.gdshaderinc"
uniform sampler2D poses : filter_nearest, repeat_disable; uniform int passe = 0; uniform vec3 fw; varying vec3 wn;
mat4 os(int b, int r) { return transpose(mat4(texelFetch(poses, ivec2(b * 3, r), 0), texelFetch(poses, ivec2(b * 3 + 1, r), 0), texelFetch(poses, ivec2(b * 3 + 2, r), 0), vec4(0.0, 0.0, 0.0, 1.0))); }
void vertex() { vec4 ic = INSTANCE_CUSTOM; int a = int(ic.x + 0.5); ivec4 B = ivec4(CUSTOM0 * 255.0 + 0.5); vec4 W = CUSTOM1; W /= W.x + W.y + W.z + W.w; mat4 M = mat4(0.0); for (int i = 0; i < 4; i++) if (W[i] > 0.02) M += os(B[i], a) * W[i];
	lp = VERTEX; ln = NORMAL; mt = int(floor(CUSTOM2.a * 255.0 / 8.0 + 0.01)); ao_ = CUSTOM2.r; graine = ic.w; VERTEX = (M * vec4(VERTEX, 1.0)).xyz; NORMAL = normalize(mat3(M) * NORMAL); }
void fragment() { vec3 n = normalize(NORMAL); if (n.z < 0.0) n = -n; vec3 q = (lp - tete); float vis = 1.0; if (mt == 0 && q.z < -0.05 && q.y > -0.115) { vec2 b = vec2(abs(q.x), q.y); vis -= 0.55 * smoothstep(0.021, 0.010, length((b - vec2(0.031, 0.0042)) * vec2(0.80, 1.5))); vis -= 0.35 * smoothstep(0.0215, 0.0165, b.x) * smoothstep(0.0100, 0.0072, abs(q.y + 0.0612)); }
	vec4 w = vec4(mt == 0 ? 1.0 : 0.0, mt == 5 ? 1.0 : 0.0, mt == 1 ? 1.0 : 0.0, mt == 2 ? 1.0 : 0.0); ALBEDO = passe == 0 ? w.rgb : passe == 1 ? vec3(w.a, ao_ * vis, 0.0) : n * 0.5 + 0.5; }
