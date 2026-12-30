shader_type spatial;
render_mode diffuse_burley;
#include "res://shaders/world.gdshaderinc"
// Ballon blanc à taches sombres.
varying vec3 p; varying vec3 wp;
void vertex() { p = normalize(VERTEX); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float m = 0.0, f = 1.618034; vec3 q = abs(p); m = max(dot(q, normalize(vec3(0.0, 1.0, f))), max(dot(q, normalize(vec3(1.0, f, 0.0))), dot(q, normalize(vec3(f, 0.0, 1.0))))); vec3 al = mix(vec3(0.80), vec3(0.02, 0.05, 0.16), smoothstep(0.945, 0.955, m));
	ALBEDO = cecr(al); ROUGHNESS = 0.35; EMISSION = cecr(al * lamp_light(wp, 0.8));
}
#include "res://shaders/lumiere.gdshaderinc"
