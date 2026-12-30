shader_type spatial;
render_mode cull_disabled, diffuse_burley, world_vertex_coords;
#include "res://shaders/world.gdshaderinc"
#define MONT_CSH
#include "res://shaders/monts.gdshaderinc"
// Cerisiers pleureurs du Val des Pétales : écorce (uv.y > 50), touffes et longs rideaux de fleurs qui ondulent. Couleur : r ombre douce, g souplesse du rideau, b balancement, a hasard. Modèle : tools/nature/pleureur.py.
uniform sampler2D leaf_a : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D leaf_n : filter_linear_mipmap, repeat_disable;
uniform sampler2DArray bark_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray bark_n : filter_linear_mipmap, repeat_enable;
varying float ao_l; // ombre douce, pour light()
#define AOL ao_l
varying float csh; varying vec3 wp; varying float hz;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; hz = fract(sin(dot(floor(o.xz), vec2(12.9898, 78.233))) * 43758.5453); float g = 0.45 + 1.1 * textureLod(w_noise, VERTEX.xz / 310.0 - wind.xy * wtime * 0.018, 0.0).r; vec2 w = wind.xy * wind.z;
	VERTEX.xz += w * COLOR.b * g * (0.9 + 0.35 * sin(wtime * 0.8 + hz * 6.3));
	if (UV.y < 50.0) { float a = wtime * 1.05 + VERTEX.x * 0.16 + VERTEX.z * 0.13 + COLOR.a * 2.0, q = COLOR.g * COLOR.g; VERTEX.xz += (vec2(sin(a), cos(a * 0.83 + 1.0)) * 0.30 + w * 0.55 * g) * q; } // les rameaux pendent et ondulent : le bas bouge le plus
	wp = VERTEX; csh = cloud_shadow(o) * OMBRE_MONT(o);
}
void fragment() {
	{ float pc = smoothstep(1.0, 3.6, -VERTEX.z); if (PROJECTION_MATRIX[3][3] < 0.5 && pc < 0.999 && ign(FRAGCOORD.xy + jit + 7.3) >= pc) discard; }
	vec3 al, n = NORMAL; float ro, tr = 0.0, ao = COLOR.r;
	if (UV.y > 50.0) {
		vec3 u = vec3(UV - vec2(0.0, 100.0), 0.0); vec4 b = clin4(texture(bark_a, u)), k = texture(bark_n, u); al = b.rgb * vec3(0.62, 0.54, 0.55); ro = 0.85; ao *= k.a; vec3 t = normalize(cross(vec3(0.0, 1.0, 0.0), n) + 0.0001), bi = cross(n, t); if (!FRONT_FACING) n = -n; n = normalize(n + (t * (k.r * 2.0 - 1.0) + bi * (k.g * 2.0 - 1.0)) * 0.9);
		float up = (INV_VIEW_MATRIX * vec4(n, 0.0)).y; al = mix(al, vec3(0.075, 0.105, 0.040), smoothstep(0.15, 0.75, up + texture(w_noise, wp.xz / 3.0).r * 0.5 - 0.25) * 0.7); // mousse sur le dessus
	} else {
		vec4 a = clin4(texture(leaf_a, UV)); float mip = NIVMIP(leaf_a, UV), fa = abs(dot(normalize(cross(dFdx(VERTEX), dFdy(VERTEX))), VIEW)), op = a.a * (1.0 + mip * 0.16) * smoothstep(0.03, 0.26, fa);
#ifdef HQ
		ALPHA = op; ALPHA_SCISSOR_THRESHOLD = leaf_cut(FRAGCOORD.xy, mip);
#else
		if (op < 0.38) discard;
#endif
		vec4 k = texture(leaf_n, UV); al = min(a.rgb * mix(vec3(1.0, 0.93, 0.98), vec3(0.97, 0.98, 1.04), hz) * (1.22 + 0.24 * COLOR.a), vec3(0.93)); ao *= mix(0.60, 1.0, k.a); n = normalize(n + vec3(k.rg * 2.0 - 1.0, 0.0) * 0.45); ro = 0.7; tr = 0.85;
	}
	ALBEDO = cecr(al * mix(0.66, 1.0, ao)); EMISSION = cecr(al * lamp_light(wp, 0.7) * 0.6 + (tr > 0.0 ? al * sky_amb * 0.16 * ao : vec3(0.0))); NORMAL = n; ROUGHNESS = ro; SPECULAR = 0.10; AO = ao; ao_l = ao; AO_LIGHT_AFFECT = 0.5; BACKLIGHT = vec3(0.0, tr, csh);
}
void light() {
	float nl = dot(NORMAL, LIGHT), tr = BACKLIGHT.g, w = clamp(nl * 0.60 + 0.40, 0.0, 1.0), dif = tr > 0.01 ? w * w * 1.10 : max(nl, 0.0), bk = tr * pow(clamp(dot(-LIGHT, VIEW) * 0.5 + 0.5, 0.0, 1.0), 3.0) * clamp(0.7 - nl * 0.6, 0.0, 1.0); vec3 e = LIGHT_COLOR / PI * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? BACKLIGHT.b : 1.0);
	ECLAIRE(e * dif + e * bk * vec3(1.15, 0.98, 1.05), vec3(0.0))
}
