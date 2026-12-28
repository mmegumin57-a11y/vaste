shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
#include "res://shaders/couleur.gdshaderinc"
// Oiseaux et poissons : battement calculé au sommet, trajectoire en orbite autour du groupe. INSTANCE_CUSTOM = rayon, phase, vitesse, taille
global uniform float wtime;
global uniform vec3 cam_pos;
uniform float poisson = 0.0;
uniform vec3 col = vec3(0.9);
varying vec3 tint; varying float prf; varying float ve; varying vec3 lq;
void vertex() {
	vec4 c = INSTANCE_CUSTOM; float t = wtime * c.z + c.y * 6.2832, R = c.x; vec3 p = vec3(cos(t) * R, sin(t * 1.7 + c.y * 9.0) * R * (poisson > 0.5 ? 0.06 : 0.10), sin(t) * R * 0.7), d = normalize(vec3(-sin(t) * sign(c.z), 0.0, cos(t) * 0.7 * sign(c.z))), s = vec3(-d.z, 0.0, d.x); vec3 v = VERTEX * c.w;
	ve = VERTEX.y; lq = vec3(abs(VERTEX.x), UV.y, VERTEX.z); if (poisson > 2.5) { float pu = sin(wtime * 2.1 + c.y * 30.0), b = smoothstep(-0.10, 0.10, VERTEX.y); v.xz *= 1.0 + (0.16 * pu) * mix(0.4, 1.0, b); v.y *= 1.0 - 0.12 * pu * b; p.y += sin(wtime * 0.35 + c.y * 20.0) * 1.6 + 0.10 * pu; v.xz += vec2(sin(wtime * 1.3 + VERTEX.y * 3.0 + c.y * 9.0), cos(wtime * 1.1 + VERTEX.y * 2.6)) * 0.10 * max(-VERTEX.y, 0.0) * c.w; } else if (poisson > 1.5) { ve = UV.x * 2.0 - 1.0; v.y += sin(wtime * 1.5 + c.y * 30.0 - abs(VERTEX.x) * 1.1) * VERTEX.x * VERTEX.x * 0.26 * c.w; } else if (poisson > 0.5) v.x += sin(wtime * 9.0 + c.y * 50.0 + VERTEX.z * 4.0) * 0.10 * c.w * clamp(0.5 - VERTEX.z, 0.0, 1.0); else { float f = sin(wtime * (6.5 + 2.0 * c.y) + c.y * 40.0) * smoothstep(-0.35, 0.25, sin(wtime * 0.6 + c.y * 21.0)); v.y += abs(VERTEX.x) * f * 0.75 * c.w; }
	if (poisson > 0.5) v *= smoothstep(1.0, 1.0 + 2.6 * max(c.w, 0.4), distance(cam_pos, (MODEL_MATRIX * vec4(p, 1.0)).xyz) - c.w * 0.5); // rien ne traverse l'objectif
	VERTEX = p + s * v.x + vec3(0.0, v.y, 0.0) + d * v.z; NORMAL = normalize(s * NORMAL.x + vec3(0.0, NORMAL.y, 0.0) + d * NORMAL.z); tint = COLOR.rgb; prf = smoothstep(-40.0, -110.0, MODEL_MATRIX[3].y);
}
global uniform float night;
void fragment() { vec3 al = tint; if (!FRONT_FACING) NORMAL = -NORMAL; if (poisson > 1.5 && poisson < 2.5) al = ve > 0.0 ? mix(tint, vec3(0.30, 0.32, 0.34), 0.75 * smoothstep(0.14, 0.30, lq.x) * smoothstep(0.85, 0.55, lq.x) * smoothstep(0.0, 0.18, lq.z) * smoothstep(0.72, 0.45, lq.z)) : mix(vec3(0.46, 0.48, 0.48), tint, max(0.8 * smoothstep(0.45, 0.95, lq.y), 0.7 * step(abs(lq.x - 0.27), 0.09) * step(abs(lq.z - 0.18), 0.24) * step(0.55, fract(lq.z * 11.0)))); else if (poisson > 0.5 && poisson < 1.5) al = mix(mix(tint, vec3(0.70, 0.72, 0.70), 0.40) * 0.9, tint * 0.45, smoothstep(-0.10, 0.05, ve)); ALBEDO = cecr(al); ROUGHNESS = poisson > 0.5 ? 0.35 : 0.8; float bo = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0); EMISSION = cecr(poisson > 2.5 ? tint * (0.10 + 0.55 * bo) * (0.35 + 1.6 * max(night, prf)) : al * 0.04); }
#include "res://shaders/lumiere.gdshaderinc"
