shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/world.gdshaderinc"
// Flashs d'appareils photo dans les tribunes : chaque point s'allume un instant, au hasard. INSTANCE_CUSTOM.x : graine.
uniform float force = 0.0; // 0 : personne ne photographie, 1 : départ et arrivée
varying flat float a;
#ifdef HQ
const float ECLAT = 9.0;
#else
const float ECLAT = 0.9;
#endif
void vertex() {
	float g = INSTANCE_CUSTOM.x, u = wtime * 0.9 + g * 57.0, n = floor(u), h = fract(sin(n * 12.9898 + g * 78.233) * 43758.5453); a = step(h, 0.16 * force) * smoothstep(0.10, 0.0, abs(fract(u) - 0.5));
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz; vec4 vp = VIEW_MATRIX * vec4(w, 1.0); vp.xy += (UV * 2.0 - 1.0) * (0.42 + distance(w, cam_pos) * 0.0022); POSITION = PROJECTION_MATRIX * vp; if (a < 0.01) POSITION = vec4(2.0, 2.0, 2.0, 1.0);
}
void fragment() { vec2 q = UV * 2.0 - 1.0; float r = dot(q, q); ALBEDO = cecr(vec3(0.86, 0.93, 1.0) * ECLAT); ALPHA = a * (exp(-r * 6.0) - 0.0025) * step(r, 1.0); }
