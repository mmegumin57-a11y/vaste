shader_type spatial;
render_mode cull_front, world_vertex_coords; // les maillages de rochers sont orientés à l’envers
#include "res://shaders/world.gdshaderinc"
#include "res://shaders/monts.gdshaderinc"
uniform sampler2DArray g_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray g_nrm : filter_linear_mipmap, repeat_enable;
uniform vec4 lod = vec4(-10.0, -5.0, 80.0, 92.0);
varying float ao_l; // ombre douce, pour light()
#define AOL ao_l
varying vec3 wp; varying vec3 wn; varying flat vec2 ly; varying float fade; varying float csh; varying flat vec3 rg;
void vertex() { MONTS(VERTEX); vec3 o = MODEL_MATRIX[3].xyz; float d = distance(cam_pos, o); bool sh = PROJECTION_MATRIX[3][3] > 0.5; fade = max(sh ? 0.0 : 1.0 - clamp((d - lod.x) / (lod.y - lod.x), 0.0, 1.0), clamp((d - lod.z) / (lod.w - lod.z), 0.0, 1.0)); 
#ifndef HQ
	fade = step(0.5, fade); // téléphone : passage net
#endif
	if (fade >= 0.999) VERTEX = vec3(0.0, -9000.0, 0.0); wp = VERTEX; wn = NORMAL; ly = vec2(INSTANCE_CUSTOM.x, max(o.y * smoothstep(0.12, 0.40, textureLod(w_bio, (o.xz + W_HALF) / 12288.0, 0.0).r), sais(o.xz).x * 380.0)); /* neige : seulement où il neige, ou en hiver */ csh = cloud_shadow(o); rg = ly.x < 9.5 || (ly.x > 10.5 && ly.x < 11.5) ? reg_roc(o.xz).rgb : vec3(1.0); }
void fragment() {
#ifdef HQ
	if (fade > 0.001 && ign(FRAGCOORD.xy + jit) < fade) discard;
#endif
	float T = 3.1; float Lc = ly.x > 11.5 ? 9.0 : ly.x; vec3 te = ly.x > 11.5 ? vec3(0.17, 0.16, 0.165) : ly.x > 9.5 && ly.x < 10.5 ? vec3(1.34, 0.92, 0.68) : vec3(1.0); vec3 N = normalize(wn), b = pow(abs(N), vec3(4.0)); b /= b.x + b.y + b.z; vec4 a = clin4(texture(g_alb, vec3(wp.zy * vec2(1.0, -1.0) / T, Lc))) * b.x + clin4(texture(g_alb, vec3(wp.xy * vec2(1.0, -1.0) / T, Lc))) * b.z + clin4(texture(g_alb, vec3(wp.xz / T, Lc))) * b.y; vec4 kx = texture(g_nrm, vec3(wp.zy * vec2(1.0, -1.0) / T, Lc)), kz = texture(g_nrm, vec3(wp.xy * vec2(1.0, -1.0) / T, Lc)), ky = texture(g_nrm, vec3(wp.xz / T, Lc));
	vec3 n = normalize(N + (vec3(0.0, kx.g - 0.5, kx.r - 0.5) * b.x + vec3(kz.r - 0.5, kz.g - 0.5, 0.0) * b.z + vec3(ky.r - 0.5, 0.0, 0.5 - ky.g) * b.y) * 1.9); vec3 al = a.rgb * te * rg * (0.86 + 0.3 * texture(w_noise, wp.xz / 3.7).r); float mo = smoothstep(0.35, 0.8, n.y + (texture(w_noise, wp.xz / 2.1).g - 0.5) * 0.9) * (ly.x < 9.5 || ly.x > 10.5 ? 0.55 : 0.0) * step(ly.x, 11.5); vec4 sp = texture(w_soil, w_uv(wp.xz, 3072.0));
	if (ly.y > 300.0 && ly.x < 9.5) al = mix(al, vec3(0.78, 0.82, 0.88), smoothstep(0.45, 0.75, n.y + (a.a - 0.5) * 0.3) * smoothstep(300.0, 390.0, ly.y)); else al = mix(al, vec3(0.070, 0.085, 0.030), mo * smoothstep(0.1, 0.6, sp.b)); if (wp.y < -0.6) { float cr = textureLod(w_noise, wp.xz / 5.3 + wp.y * 0.21, 1.0).g, c2 = textureLod(w_noise, wp.zx / 2.1 + wp.y * 0.4, 1.0).r; vec3 co = cr > 0.56 ? vec3(0.42, 0.10, 0.20) : cr > 0.47 ? vec3(0.44, 0.22, 0.06) : vec3(0.09, 0.17, 0.10); al = mix(al * vec3(0.75, 0.85, 0.80), co, smoothstep(0.42, 0.58, c2) * smoothstep(-0.6, -2.0, wp.y) * mix(0.8, 0.12, smoothstep(-55.0, -110.0, wp.y))); } al *= sous_lum(wp, n.y); ALBEDO = cecr(al * mix(1.0, 0.6, wet)); EMISSION = cecr(al * lamp_light(wp, n.y)); NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz); ROUGHNESS = mix(0.9, 0.35, wet); SPECULAR = 0.3; AO = COLOR.r; ao_l = AO; AO_LIGHT_AFFECT = 0.4;
}
#include "res://shaders/lumiere.gdshaderinc"
