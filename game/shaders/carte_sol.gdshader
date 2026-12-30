shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/world.gdshaderinc"
#include "res://shaders/carte.gdshaderinc"
// Sol de la carte : relief, eau, neige, sable, ville, lus dans les données du monde.
uniform sampler2D lacs : filter_linear, repeat_disable; // où sont les lacs (surface à 26 m)
varying highp vec2 p;
void vertex() { p = VERTEX.xz; }
void fragment() {
	float px = max(length(dFdx(p)), length(dFdy(p))), pm = min(length(dFdx(p)), length(dFdy(p))); px = mix(pm, px, 0.35); vec2 u2 = w_uv(p, 3072.0); float in_ = step(max(abs(p.x), abs(p.y)), W_HALF);
	vec4 bi = textureLod(w_bio, w_uv(p, 768.0), 0.0); float h = wh(p); vec3 n = textureLod(w_normal, w_uv(p, 6144.0), clamp(log2(px * 0.5), 0.0, 5.0)).rgb * 2.0 - 1.0; float li = clamp(0.62 + dot(n.rg, vec2(-0.75, -0.62)) * 1.25, 0.18, 1.35); vec4 so = textureLod(w_soil, u2, clamp(log2(px / 4.0), 0.0, 4.0)); vec4 rd = textureLod(w_road, u2, clamp(log2(px / 4.0), 0.0, 4.0));
	vec3 co = mix(vec3(0.43, 0.52, 0.34), vec3(0.26, 0.38, 0.26), smoothstep(0.35, 0.7, so.g)); co = mix(co, vec3(0.80, 0.70, 0.52), bi.g); co = mix(co, vec3(0.90, 0.93, 0.97), bi.r); co = mix(co, vec3(0.52, 0.51, 0.49), bi.a * 0.95);
	co = mix(co, vec3(0.50, 0.46, 0.42), smoothstep(0.75, 0.55, 1.0 - dot(n.rg, n.rg)) * 0.6 * (1.0 - bi.r)); co *= mix(1.0, li / 0.62, 0.55 * (1.0 - bi.a));
	float ea = rd.b * 40.0 - 8.0, wa = max(smoothstep(0.6, -0.6, h), smoothstep(px, -px, ea) * step(h, 27.5)); float la = smoothstep(0.02, 0.10, textureLod(lacs, (p + W_HALF) / 12288.0, 0.0).r) * smoothstep(26.4, 25.6, h); wa = max(wa, la); vec3 fo = vec3(0.10, 0.28, 0.45);
	co = mix(co, mix(vec3(0.24, 0.52, 0.66), fo, clamp((la > 0.5 ? 26.0 - h : -h) / 45.0, 0.0, 1.0)), wa); co += vec3(0.16) * smoothstep(px * 1.8, 0.0, abs(h)) * (1.0 - bi.a);
	co = mix(fo, co, in_); co *= mix(vec3(1.0), vec3(0.25, 0.31, 0.46), nuit); ALBEDO = sor(loin(co, -VERTEX.z));
}
