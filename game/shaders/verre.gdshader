shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_opaque, diffuse_burley;
#include "res://shaders/world.gdshaderinc"
// Vitres des véhicules : teinte, reflets forts, gouttes de pluie, fissures.
uniform vec3 teinte = vec3(0.0035, 0.005, 0.0055);
uniform float opaque = 0.80;
uniform float fissure = 0.0;
varying vec3 lp; varying vec3 wp;
vec3 h33(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.xxy + p.yxx) * p.zyx); }
void vertex() { lp = VERTEX; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 n = NORMAL; float nv = clamp(dot(n, VIEW), 0.0, 1.0), f = pow(1.0 - nv, 5.0), px = length(fwidth(lp)); float a = mix(opaque, 1.0, f); vec3 al = teinte; float ro = 0.02;
	if (wet > 0.02) { vec2 q = vec2(lp.x, lp.z * 0.8 + lp.y + wtime * 0.06) * 48.0, id = floor(q); vec3 r = h33(vec3(id, 3.0)); vec2 d = fract(q) - 0.5 - (r.xy - 0.5) * 0.6; float R = 0.10 + 0.30 * r.z, b = smoothstep(R, R * 0.4, length(d)) * step(0.4, r.z) * wet * (1.0 - smoothstep(0.004, 0.02, px)); n = normalize(n + (VIEW_MATRIX * vec4(normalize(vec3(d.x, 0.2, d.y)), 0.0)).xyz * b); a = mix(a, 0.75, b * 0.6); al = mix(al, vec3(0.25), b * 0.3); }
	if (fissure > 0.01) { vec2 q = vec2(lp.x, lp.y - lp.z) * 3.0; float an = atan(q.y, q.x), r = length(q); float c = min(abs(fract(an * 2.2 + texture(w_noise, q * 0.2).r * 1.5) - 0.5), abs(fract(r * 3.2 + texture(w_noise, q * 0.3).g) - 0.5)); float k = (1.0 - smoothstep(0.004, 0.02, c)) * fissure; al = mix(al, vec3(0.7), k); a = max(a, k); ro = mix(ro, 0.5, k); }
	float sp = 0.85; vec3 em = al * lamp_light(wp, 0.5); if (cam_pos.y < 0.3 && wp.y < 0.0) { float fr = 0.03 + 0.55 * pow(1.0 - nv, 3.5); sp = 0.0; em += vec3(0.020, 0.200, 0.270) * (sun_col.g * max(sun_dir.y, 0.0) * 0.30 + sky_amb.g * 0.9) * fr; al *= 0.3; a = clamp(max(opaque * 0.5, fr), 0.0, 1.0); } // sous l'eau : plus de ciel dans le reflet
	ALBEDO = cecr(al); ROUGHNESS = ro; METALLIC = 0.0; SPECULAR = sp; NORMAL = n; ALPHA = a; EMISSION = cecr(em);
}
#include "res://shaders/lumiere.gdshaderinc"
