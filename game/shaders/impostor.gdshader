shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
#include "res://shaders/world.gdshaderinc"
#define MONT_CSH
#include "res://shaders/monts.gdshaderinc"
#ifdef HQ
const float OMB_A = 58.0; // au-delà, l'ombre d'un arbre vient de sa version plate
#else
const float OMB_A = 32.0;
#endif
uniform sampler2D imp_a : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D imp_n : filter_linear_mipmap, repeat_disable;
uniform vec4 info[16];
uniform vec4 lod = vec4(118.0, 134.0, 5200.0, 5600.0);
uniform vec3 tint_a[16];
uniform vec3 tint_b[16];
varying float ao_l; // ombre douce, pour light()
#define AOL ao_l
varying float fade;
varying vec3 tint;
varying flat vec3 rot;
varying float csh;
varying float dst;
varying flat float sz;
varying flat vec2 rose; // cerisiers du Val des Pétales
vec3 hemi(vec2 u) { vec2 p = u * 2.0 - 1.0, q = vec2(p.x + p.y, p.x - p.y) * 0.5; return normalize(vec3(q.x, 1.0 - abs(q.x) - abs(q.y), q.y)); }
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; int sp = int(INSTANCE_CUSTOM.x + 0.5); float sc = INSTANCE_CUSTOM.y, yaw = INSTANCE_CUSTOM.z, d = distance(cam_pos, o); bool sh = PROJECTION_MATRIX[3][3] > 0.5; { float fi = 1.0 - clamp((d - (sh ? OMB_A : lod.x)) / (sh ? 8.0 : lod.y - lod.x), 0.0, 1.0), fo = clamp((d - lod.z) / (lod.w - lod.z), 0.0, 1.0); fade = fi > fo ? -fi : fo; } dst = d;
#ifndef HQ
	fade = fade > 0.5 ? 1.0 : fade < -0.5 ? -1.0 : 0.0; // téléphone : passage net, sans pointillés
	float garde = mix(1.0, 0.35, smoothstep(600.0, 3000.0, d)); if (INSTANCE_CUSTOM.w > garde) fade = 1.0; sc /= sqrt(garde); // au loin : moins d'arbres, un peu plus grands
#endif
	if (abs(fade) >= 0.999) VERTEX = vec3(0.0, -9000.0, 0.0);
	else {
		float port = 0.88 + 0.28 * fract(yaw / TAU * 7.0); /* même hauteur que l'arbre de près (veg.gd) */ vec3 ctr = o + vec3(0.0, info[sp].x * sc * port, 0.0) - (sh ? sun_dir * info[sp].y * sc * 0.85 : vec3(0.0)), vd = PROJECTION_MATRIX[3][3] > 0.5 ? INV_VIEW_MATRIX[2].xyz : normalize(INV_VIEW_MATRIX[3].xyz - ctr); float c = cos(yaw), s = sin(yaw);
		vec3 od = vec3(vd.x * c - vd.z * s, max(vd.y, 0.015), vd.x * s + vd.z * c); od /= abs(od.x) + abs(od.y) + abs(od.z); vec2 e = vec2(od.x + od.z, od.x - od.z) * 0.5 + 0.5, fr = clamp(floor(e * 7.0 + 0.5), 0.0, 7.0); vec3 fd = hemi(fr / 7.0), up = abs(fd.y) < 0.999 ? vec3(0.0, 1.0, 0.0) : vec3(0.0, 0.0, -1.0), x = normalize(cross(up, fd)), y = cross(fd, x);
		vec2 v = UV * 2.0 - 1.0; vec3 l = (x * v.x + y * v.y) * info[sp].y * sc; VERTEX = ctr + vec3(l.x * c + l.z * s, l.y * port, -l.x * s + l.z * c); UV = (vec2(mod(float(sp), 4.0), floor(float(sp) / 4.0)) + (fr + vec2(UV.x, 1.0 - UV.y)) / 8.0) / 4.0; rot = vec3(c, s, 0.0);
		float r = fract(sin(dot(floor(o.xz), vec2(12.9898, 78.233))) * 43758.5453); tint = mix(tint_a[sp], tint_b[sp], r) * (0.86 + 0.28 * fract(r * 57.0)) * mix(vec3(1.0), reg_sol(o.xz).rgb, 0.7); csh = cloud_shadow(o) * OMBRE_MONT(o); if (sp == 9 || sp == 10) rot.z = smoothstep(250.0, 390.0, o.y); rose = vec2(sp > 1 && sp < 5 ? val_rose(o.xz) : 0.0, r); sz = 0.0; if (saison.x + saison.y + saison.z > 0.01) { vec3 sa = sais(o.xz); rot.z = max(rot.z, sa.x * 0.85); if (sp < 5) { sz = max(sa.y, sa.x); rose.x = max(rose.x, sa.z * step(0.74, r) * 0.92); } }
	}
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
#ifdef HQ
	if (abs(fade) > 0.001) { float q = ign(FRAGCOORD.xy + jit); if (fade > 0.0 ? q < fade : 1.0 - q < -fade) discard; }
#endif
	vec4 a = clin4(texture(imp_a, UV)); float mip = NIVMIP(imp_a, UV);
#ifdef HQ
	ALPHA = a.a * (1.0 + mip * 0.12); ALPHA_SCISSOR_THRESHOLD = leaf_cut(FRAGCOORD.xy, mip * 0.5 + 0.6);
#else
	if (a.a * (1.0 + mip * 0.12) < 0.40) discard;
#endif
	vec4 n = texture(imp_n, UV); vec3 q = n.rgb * 2.0 - 1.0; vec3 w = normalize(vec3(q.x * rot.x + q.z * rot.y, q.y, -q.x * rot.y + q.z * rot.x)); vec3 al = a.rgb * tint; if (sz > 0.01) al = mix(al, roux(a.rgb, rose.y) * mix(vec3(1.0), vec3(0.42, 0.50, 0.90), clamp(saison.x, 0.0, 1.0)), sz); if (rose.x > 0.0) al = mix(al, fleurs(a.rgb, rose.y), rose.x * smoothstep(0.02, 0.07, a.r - a.b + 0.03)); al = mix(al, vec3(0.80, 0.85, 0.92), rot.z * smoothstep(0.35, 0.85, w.y * 0.8 + (n.a - 0.5) * 0.2) * 0.72);
	ALBEDO = cecr(al * mix(1.0, 0.72, wet) * mix(0.70, 0.95, clamp(w.y * 0.5 + 0.5, 0.0, 1.0))); NORMAL = normalize((VIEW_MATRIX * vec4(w, 0.0)).xyz); ROUGHNESS = 0.8; SPECULAR = 0.08; AO = 0.92; ao_l = AO; EMISSION = cecr(al * lamp_light((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, 0.6) * 0.38); float g = smoothstep(0.0, 0.05, a.g - a.b); BACKLIGHT = vec3(rose.x, 0.42 * g, csh);
}
#include "res://shaders/foliage_light.gdshaderinc"
