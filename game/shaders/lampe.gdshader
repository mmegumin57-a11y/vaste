shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, fog_disabled;
// Halo d'un point lumineux : garde une taille minimale à l'écran pour scintiller au loin.
#include "res://shaders/world.gdshaderinc"
varying vec3 col; varying float kf;
void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz; float d = distance(c, CAMERA_POSITION_WORLD), on = max(smoothstep(0.03, 0.24, night + (INSTANCE_CUSTOM.w - 0.5) * 0.06), dans_salle(c)), px = d * (2.0 / PROJECTION_MATRIX[1][1]) / VIEWPORT_SIZE.y; if (INSTANCE_CUSTOM.r > 2.5 && INSTANCE_CUSTOM.r < 4.5) on *= step(0.5, fract(wtime * 0.45 + 0.0));
	float base = INSTANCE_CUSTOM.r > 6.5 ? 0.42 : INSTANCE_CUSTOM.r > 2.5 ? 1.3 : 0.62, r = max(base * (1.0 + 0.5 * wet), px * 2.0); kf = min(1.0, pow(base / r, 1.25)) * on * exp(-d * 0.00022); col = INSTANCE_CUSTOM.r > 6.5 ? vec3(1.0, 0.93, 0.80) * 2.4 : INSTANCE_CUSTOM.r > 5.5 ? vec3(1.0, 0.42, 0.10) * (2.6 + 0.8 * sin(wtime * 11.0 + INSTANCE_CUSTOM.a * 40.0) * sin(wtime * 7.3 + INSTANCE_CUSTOM.a * 90.0)) : INSTANCE_CUSTOM.r > 4.5 ? vec3(0.30, 0.55, 1.0) * 3.0 : INSTANCE_CUSTOM.r > 3.5 ? vec3(0.75, 0.9, 1.0) * 6.0 : INSTANCE_CUSTOM.r > 2.5 ? vec3(1.0, 0.08, 0.05) * 4.0 : INSTANCE_CUSTOM.r > 1.5 ? vec3(0.82, 0.92, 1.0) * 2.2 : vec3(1.0, 0.66, 0.34) * 1.9;
	if (kf < 0.002) r = 0.0;
#ifndef HQ
	r *= 3.0;
#endif
	 vec3 rt = INV_VIEW_MATRIX[0].xyz, up = INV_VIEW_MATRIX[1].xyz, to = normalize(CAMERA_POSITION_WORLD - c); vec3 w = c + (rt * VERTEX.x + up * VERTEX.y) * r * 2.0 + to * 0.35; POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
#ifdef HQ
	float g = exp(-d * d * 7.0) + 0.35 * exp(-d * 5.0); g *= smoothstep(1.0, 0.7, d);
#else
	float g = exp(-d * d * 60.0) + 0.05 * exp(-d * 5.0) + 0.02 * exp(-d * 2.6); g *= smoothstep(1.0, 0.5, d); // halo large : remplace le flou lumineux du PC
#endif
	ALBEDO = cecr(cadd(col * g * kf, 0.006)); ALPHA = 1.0;
}
