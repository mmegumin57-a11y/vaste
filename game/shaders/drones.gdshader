shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/world.gdshaderinc"
// Ballet de drones : chaque point connaît sa place dans trois figures (rangées dans la matrice de l'instance) et passe de l'une à l'autre. INSTANCE_CUSTOM.x : graine.
uniform float t = 0.0; // temps depuis le décollage, en secondes
uniform vec3 base = vec3(0.0); // centre des figures
uniform vec3 droite = vec3(1.0, 0.0, 0.0);
varying flat vec4 c;
#ifdef HQ
const float ECLAT = 1.9, GROS = 1.0;
#else
const float ECLAT = 0.85, GROS = 1.5;
#endif
vec3 teinte(int f, vec3 p) { return f == 0 ? mix(vec3(0.55, 0.85, 1.0), vec3(1.0, 0.72, 0.86), clamp(p.y / 62.0 + 0.5, 0.0, 1.0)) : f == 1 ? vec3(1.0, 0.72, 0.26) : vec3(0.35, 0.72, 1.0); }
void vertex() {
	vec3 F[3] = vec3[3](MODEL_MATRIX[0].xyz, MODEL_MATRIX[1].xyz, MODEL_MATRIX[2].xyz); float g = INSTANCE_CUSTOM.x, u = max(t - 9.0, 0.0) / 17.0, n = floor(u); int a = int(mod(n + 2.0, 3.0)), b = int(mod(n, 3.0)); float k = smoothstep(0.0, 0.30, u - n - g * 0.06);
	vec3 p = mix(F[a], F[b], k), arc = vec3(0.0, 0.0, 14.0 * sin(k * PI) * (g - 0.5)); p += arc; float an = 0.22 * sin(t * 0.17); p.xz = mat2(vec2(cos(an), sin(an)), vec2(-sin(an), cos(an))) * p.xz; p += 0.35 * vec3(sin(wtime * 0.9 + g * 50.0), sin(wtime * 1.1 + g * 90.0), cos(wtime * 0.8 + g * 70.0));
	float m = smoothstep(0.0, 9.0, t - g * 3.0); vec3 w = base + droite * p.x + vec3(0.0, p.y, 0.0) + cross(droite, vec3(0.0, 1.0, 0.0)) * p.z; w.y = mix(base.y - 150.0, w.y, m); // décollage depuis l'eau
	c = vec4(mix(teinte(a, F[a]), teinte(b, F[b]), k), smoothstep(0.0, 0.25, m)); vec4 vp = VIEW_MATRIX * vec4(w, 1.0); vp.xy += (UV * 2.0 - 1.0) * (0.45 + distance(w, cam_pos) * 0.0013) * GROS; POSITION = PROJECTION_MATRIX * vp;
}
void fragment() { vec2 q = UV * 2.0 - 1.0; float r = dot(q, q); ALBEDO = cecr(c.rgb * ECLAT); ALPHA = c.a * (exp(-r * 6.0) - 0.0025) * step(r, 1.0); }
