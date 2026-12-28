shader_type spatial;
render_mode cull_back, diffuse_burley, shadows_disabled;
#include "res://shaders/perso.gdshaderinc"
uniform float couche = 0.5; // 0 racine, 1 pointe
uniform float longueur = 0.011;
varying mat3 nm;
void vertex() { lp = CUSTOM3.xyz; ln = normalize(CUSTOM1.xyz * 2.0 - 1.0); mt = 7; graine = 0.0; ao_ = CUSTOM2.r; vec3 q = (lp - tete) / ech; float L = longueur * mix(0.35, 1.0, smoothstep(-0.19, -0.06, q.z)) * mix(1.0, 0.45, smoothstep(0.055, 0.075, abs(q.x)) * smoothstep(0.04, 0.07, q.y)); L *= smoothstep(0.019, 0.029, length(vec3(abs(q.x), q.y, q.z) - vec3(0.050, 0.015, -0.074))); L *= smoothstep(0.014, 0.024, length(q - vec3(0.0, -0.029, -0.213))); VERTEX += bouge_oreille(CUSTOM3.xyz, tete, ech); VERTEX += (NORMAL + (vec4(0.0, -0.45, 0.55, 0.0)).xyz * couche) * L * couche; nm = mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX); cTop = cPant = cPeau = cHair = vec3(0.0); }
void fragment() {
	vec3 g = lp - (vec3(0.0, -0.45, 0.55)) * 0.010 * couche; vec3 p = g * 620.0, c = floor(p); float d = 9.0, h = 0.0; for (int i = 0; i < 8; i++) { vec3 o = c + vec3(float(i & 1), float((i >> 1) & 1), float((i >> 2) & 1)) + floor(fract(p) - 0.5) + 0.0; float r = hv(o); vec3 q = o + 0.5 + 0.35 * (vec3(hv(o + 3.1), hv(o + 7.7), hv(o + 5.3)) - 0.5) - p; q -= ln * dot(q, ln) * 0.85; float e = dot(q, q); if (e < d) { d = e; h = r; } }
	float len = 0.45 + 0.55 * h; if (couche > len || sqrt(d) > 0.62 * (1.0 - couche / len * 0.75)) discard;
	vec3 n = NORMAL, al, em; float ro, sp, me, cc; matiere(n, VIEW, nm, al, ro, sp, me, cc, em); al *= mix(0.45, 1.25, couche) * (0.8 + 0.4 * h); NORMAL = n; ALBEDO = cecr(al); ROUGHNESS = 0.7; SPECULAR = 0.3; AO = mix(0.45, 1.0, couche); RIM = 0.25; RIM_TINT = 0.7;
}
