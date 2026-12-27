shader_type canvas_item;
#include "res://shaders/world.gdshaderinc"
// Carte dessinée en direct depuis les données du monde : relief, eau, neige, sable, ville, routes.
uniform vec2 centre = vec2(0.0); uniform float ech = 700.0; // mètres sur la hauteur
uniform float angle = 0.0; uniform float asp = 1.0; uniform float rond = 0.0; uniform float alpha = 1.0;
void fragment() {
	vec2 q = (UV - 0.5) * vec2(asp, 1.0); float c = cos(angle), s = sin(angle); vec2 p = centre + vec2(q.x * c - q.y * s, q.x * s + q.y * c) * ech; float px = ech * fwidth(UV.y); vec2 u2 = w_uv(p, 2048.0); float in_ = step(max(abs(p.x), abs(p.y)), W_HALF);
	vec4 bi = texture(w_bio, w_uv(p, 512.0)); float h = wh(p); vec3 n = textureLod(w_normal, w_uv(p, 4096.0), clamp(log2(px * 0.5), 0.0, 5.0)).rgb * 2.0 - 1.0; float li = clamp(0.62 + dot(n.rg, vec2(-0.75, -0.62)) * 1.25, 0.18, 1.35); vec4 rd = textureLod(w_road, u2, clamp(log2(px / 4.0), 0.0, 4.0)); vec4 so = texture(w_soil, u2);
	vec3 co = mix(vec3(0.235, 0.300, 0.215), vec3(0.150, 0.215, 0.165), smoothstep(0.35, 0.7, so.g)); co = mix(co, vec3(0.62, 0.53, 0.39), bi.g); co = mix(co, vec3(0.78, 0.82, 0.88), bi.r); co = mix(co, vec3(0.245, 0.255, 0.285), bi.a * 0.92); co *= mix(li, 1.0, bi.a * 0.7); co = mix(co, vec3(0.30, 0.28, 0.26) * li, smoothstep(0.75, 0.55, 1.0 - dot(n.rg, n.rg)) * 0.6 * (1.0 - bi.r));
	float ea = rd.b * 40.0 - 8.0, wa = max(smoothstep(0.6, -0.6, h), smoothstep(px, -px, ea) * step(h, 27.5)); float pr = clamp(-h / 45.0, 0.0, 1.0); co = mix(co, mix(vec3(0.115, 0.300, 0.440), vec3(0.045, 0.125, 0.230), pr), wa); co += vec3(0.35) * smoothstep(px * 1.6, 0.0, abs(h)) * (1.0 - bi.a) * 0.25;
	float sd = rd.r * 24.0 - 8.0, lw = max(px * 0.55 - 0.5, 0.0); float d = sd - lw; co = mix(co, vec3(0.05, 0.06, 0.08), (1.0 - smoothstep(px * 0.9, px * 2.1, d)) * 0.75); vec3 rc = mix(vec3(0.93, 0.94, 0.96), vec3(0.78, 0.66, 0.48), step(0.4, rd.g)); co = mix(co, rc, 1.0 - smoothstep(-px * 0.2, px * 0.9, d));
	co = mix(vec3(0.035, 0.105, 0.20), co, in_); float a = alpha; if (rond > 0.5) { float r = length(UV - 0.5), w = fwidth(r); a *= 1.0 - smoothstep(0.5 - w * 1.5, 0.5, r); co = mix(co, vec3(1.0), (1.0 - smoothstep(0.0, w * 1.5, abs(r - 0.492) - 0.006)) * 0.75); co *= 1.0 - 0.35 * smoothstep(0.36, 0.5, r) * step(r, 0.484); } COLOR = vec4(co, a);
}
