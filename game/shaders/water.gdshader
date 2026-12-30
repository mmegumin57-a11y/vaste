shader_type spatial;
render_mode world_vertex_coords, ambient_light_disabled, cull_disabled, depth_draw_always;
#include "res://shaders/world.gdshaderinc"
#include "res://shaders/monts.gdshaderinc"
#ifdef HQ
uniform sampler2D mirror : filter_linear, repeat_disable;
#endif
uniform sampler2D wtex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform highp sampler2D dep : hint_depth_texture, filter_nearest, repeat_disable;
uniform float grid = 32.0;
uniform float lodk = 3.0;
uniform float level = 0.0;
uniform float amp = 1.0;
uniform float use_mirror = 0.0;
#ifndef HQ
uniform sampler2D voute_a : filter_linear, repeat_disable;
uniform sampler2D voute_b : filter_linear, repeat_disable;
uniform float voute_k = 0.0;
uniform vec2 dep_a;
uniform vec2 dep_b;
vec2 vuv(vec3 d, vec2 dn) { d = normalize(vec3(d.x - dn.x * d.y, d.y, d.z - dn.y * d.y)); return 0.5 + normalize(d.xz + vec2(1e-6, 0.0)) * sqrt(1.0 - pow(clamp(d.y, 0.0, 1.0), 0.7)) * 0.49; }
#endif
uniform vec3 absorb = vec3(0.40, 0.085, 0.062);
uniform vec3 scat = vec3(0.0028, 0.0140, 0.0215);
uniform float flow = 0.0;
uniform int n_ondes = 0; // anneaux laissés par ce qui entre dans l'eau : x, z, instant, force
uniform vec4 ondes[24];
uniform vec3 nageur = vec3(0.0); // x, z, présence de Rato : son corps juste sous la surface ne doit pas se couvrir d'écume
global uniform vec4 sky_h; // horizon
global uniform vec4 sky_z; // zénith
global uniform float swell;
varying vec3 base_; // lumière propre de l'eau, pour light()
varying vec3 wp;
varying float dph;
const vec4 WV[6] = { vec4(0.92, 0.39, 61.0, 0.42), vec4(0.66, 0.75, 37.0, 0.26), vec4(0.98, -0.19, 23.0, 0.16), vec4(0.31, 0.95, 14.6, 0.095), vec4(0.77, -0.64, 9.3, 0.058), vec4(-0.35, 0.94, 6.1, 0.034) };

vec3 gerst(vec2 p, float a, float t, out vec2 sl) { vec3 o = vec3(0.0); sl = vec2(0.0); for (int i = 0; i < 6; i++) { float k = TAU / WV[i].z, f = k * dot(WV[i].xy, p) - sqrt(9.81 * k) * t, A = WV[i].w * a; float c = cos(f), s = sin(f); o += vec3(-WV[i].xy * s * A * 0.9, c * A).xzy; sl += WV[i].xy * k * A * -s; } return o; }

vec2 pente(vec2 p, float a, float t, float fp) { vec2 sl = vec2(0.0); for (int i = 0; i < 6; i++) { float k = TAU / WV[i].z, f = k * dot(WV[i].xy, p) - sqrt(9.81 * k) * t, A = WV[i].w * a * (1.0 - smoothstep(WV[i].z * 0.10, WV[i].z * 0.34, fp)); sl += WV[i].xy * k * A * -sin(f); } return sl; }
void vertex() { MONTS(VERTEX);
	vec2 p = VERTEX.xz;
	if (flow < 0.5 && amp > 0.3) { float s = MODEL_MATRIX[0].x, q = s / grid; vec2 o = MODEL_MATRIX[3].xz, g = floor((p - o) / q + 0.5); p = o + g * q; float d = distance(cam_pos, vec3(p.x, level, p.y)), r = s * lodk; p -= fract(g * 0.5) * 2.0 * q * clamp((d - r * 0.66) / (r * 0.27), 0.0, 1.0); }
	dph = (flow > 0.5 ? VERTEX.y : level) - wh(p); vec2 sl; float a = amp * swell * mix(0.10, 1.0, smoothstep(0.5, 11.0, dph)) * smoothstep(5200.0, 900.0, distance(cam_pos.xz, p)); if (abs(p.x) > 6138.0 || abs(p.y) > 6138.0) dph = 60.0; vec3 w = gerst(p, a, wtime, sl); w.xz *= smoothstep(0.3, 4.0, dph);
	VERTEX = vec3(p.x + w.x, (flow > 0.5 ? VERTEX.y : level) + w.y, p.y + w.z); wp = VERTEX; NORMAL = vec3(0.0, 1.0, 0.0);
}
float prof(vec2 uv, mat4 ip) {
	float d = textureLod(dep, uv, 0.0).r;
#ifdef HQ
	vec4 v = ip * vec4(uv * 2.0 - 1.0, d, 1.0);
#else
	vec4 v = ip * vec4(vec3(uv, d) * 2.0 - 1.0, 1.0);
#endif
	return -v.z / v.w;
}
void fragment() {
	float dist = length(wp - cam_pos), t = wtime; vec2 p = wp.xz, sl = vec2(0.0); vec3 V = normalize(cam_pos - wp); bool below = !FRONT_FACING; vec2 fl = flow > 0.5 ? UV2 : vec2(0.0);
	if (flow < 0.5) sl = pente(p, amp * swell * mix(0.10, 1.0, smoothstep(0.5, 11.0, dph)) * smoothstep(1500.0, 200.0, dist), t, max(length(dFdx(p)), length(dFdy(p))));
	float k1 = smoothstep(220.0, 20.0, dist), k2 = smoothstep(1500.0, 120.0, dist), rough_w = mix(0.55, 1.0, clamp(amp * swell, 0.0, 1.4));
	vec2 d1 = texture(wtex, p / 6.7 + vec2(0.031, 0.017) * t - fl * t * 0.5).rg - 0.5, d2 = texture(wtex, (flow > 0.5 ? mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80)) * p.yx * (17.3 / 26.9) + 9.0 * texture(w_noise, p / 210.0).rg : p.yx) / 17.3 + vec2(-0.013, 0.021) * t - fl.yx * t * 0.24).gr - 0.5, d3 = texture(wtex, p / 71.0 + vec2(0.006, -0.004) * t).rg - 0.5; { float k3 = smoothstep(500.0, 2000.0, dist); vec2 pr = mat2(vec2(0.82, 0.57), vec2(-0.57, 0.82)) * p; d3 = mix(d3, (texture(wtex, pr / 437.0 + vec2(0.0011, 0.0007) * t).rg - 0.5) * 0.55 + (texture(wtex, pr.yx / 1370.0).rg - 0.5) * 0.35, k3); }
	sl += (d1 * 0.52 * k1 + d2 * 0.42 * k2 + d3 * 0.24) * rough_w * (0.75 + 0.5 * texture(w_noise, p / 390.0 + t * 0.001).r); sl += (texture(wtex, p / 1.1 + t * vec2(0.4, -0.7)).rg - 0.5) * 0.35 * wet * k1;
	float crete = 0.0; if (n_ondes > 0 && dist < 140.0) for (int i = 0; i < n_ondes; i++) { vec4 o = ondes[i]; float a = t - o.z; if (a < 0.0 || a > 4.0) continue; vec2 dv2 = p - o.xy; float l = length(dv2), x = l - 0.25 - 1.9 * a; if (abs(x) > 1.6) continue; float e = exp(-x * x * 2.2) * exp(-a * 0.75) * o.w * smoothstep(4.0, 3.0, a); sl += dv2 / max(l, 0.05) * cos(x * 6.5) * e * 0.62; crete += e * smoothstep(0.55, 1.0, cos(x * 6.5 - 0.9)) * 0.16 * smoothstep(1.1, 0.1, a) * smoothstep(0.35, 0.75, texture(wtex, p / 2.3 + t * 0.03).b); }
	sl *= mix(1.0, 0.30, smoothstep(900.0, 5000.0, dist)); vec3 N = normalize(vec3(-sl.x, 1.0, -sl.y)); if (below) N = -N; float nv = clamp(dot(N, V), 0.0, 1.0), vz = -VERTEX.z, sc = length(VERTEX) / max(vz, 0.01);
	vec2 of = sl * vec2(1.0, -1.0) * 0.055 / (1.0 + dist * 0.012), ruv = clamp(SCREEN_UV + of, vec2(0.002), vec2(0.998)); float zd = prof(ruv, INV_PROJECTION_MATRIX); if (zd < vz) { ruv = SCREEN_UV; zd = prof(ruv, INV_PROJECTION_MATRIX); } float th = max(zd - vz, 0.0) * sc; if (flow < 0.5) th = mix(max(th, 170.0), th, smoothstep(0.0, 460.0, 4096.0 - max(abs(p.x), abs(p.y)))); /* le fond s'arrête au bord du monde : l'eau devient profonde avant, sans ligne droite */ float dv = min(th * max(V.y, 0.06), max(dph, 0.0) + 0.2);
	float sh = cloud_shadow(wp); vec3 inl = sun_col * max(sun_dir.y, 0.0) * sh * 0.85 + sky_amb * 1.1;
	vec3 abso = absorb, scatt = scat; if (flow > 0.5) { float m = smoothstep(0.2, 10.0, wp.y); abso = mix(vec3(0.40, 0.085, 0.062), absorb, m); scatt = mix(vec3(0.0028, 0.0140, 0.0215), scat, m); } // à l'embouchure, la rivière prend peu à peu la couleur de la mer
	if (level > 20.0) { float vr = val_rose(wp.xz); abso = mix(abso, vec3(0.30, 0.052, 0.036), vr); scatt = mix(scatt, vec3(0.0060, 0.0330, 0.0430), vr); } // lac turquoise du Val des Pétales
	vec3 bg = cscr(textureLod(scr, ruv, 0.0).rgb, expo_ecran), tr = exp(-abso * (th * 0.75 + dv * 0.8)); float ca = min(texture(wtex, (p + sl * 2.0) / 5.3 + t * 0.021).a, texture(wtex, (p.yx - sl) / 6.9 - t * 0.017).a); bg *= 1.0 + ca * 3.2 * smoothstep(7.0, 0.2, dv) * smoothstep(0.02, 0.5, dv) * sh * min(1.0, sun_col.g) * k2;
	vec3 body = scatt * inl * (1.0 - exp(-th * 0.22)) * (1.0 + 2.2 * (flow > 0.5 ? 0.0 : max(wp.y - level, 0.0)) * pow(max(dot(-V, sun_dir), 0.0), 3.0)) , under = bg * tr + body * 3.1;
	float fr = 0.02 + 0.98 * pow(1.0 - nv, 5.0) / (1.0 + 2.4 * rough_w * smoothstep(10.0, 420.0, dist)); vec3 R = reflect(-V, N); R.y = abs(R.y); vec3 re = mix(sky_h.rgb, sky_z.rgb, pow(R.y, 0.45));
#ifdef HQ
	if (use_mirror > 0.5) { vec2 mo = sl * vec2(0.55, 0.9) * 0.16 / (1.0 + dist * 0.0035), mu = vec2(SCREEN_UV.x + mo.x, 1.0 - SCREEN_UV.y + abs(mo.y) * 0.8 * -1.0); float sm = 0.045 * rough_w * smoothstep(20.0, 500.0, dist); re = textureLod(mirror, clamp(mu, vec2(0.002), vec2(0.998)), 0.0).rgb * 0.4 + textureLod(mirror, clamp(mu - vec2(0.0, sm), vec2(0.002), vec2(0.998)), 0.0).rgb * 0.35 + textureLod(mirror, clamp(mu - vec2(0.0, sm * 2.3), vec2(0.002), vec2(0.998)), 0.0).rgb * 0.25; }
#else // téléphone : les nuages de la voûte se reflètent dans l'eau
	{ R = reflect(-V, normalize(vec3(N.x * 0.4, N.y, N.z * 0.4))); R.y = abs(R.y); vec3 ve = mix(textureLod(voute_a, vuv(R, dep_a), 0.0), textureLod(voute_b, vuv(R, dep_b), 0.0), voute_k).rgb; ve *= ve; re = mix(re, ve / (1.004 - ve), 0.92 * smoothstep(5000.0, 700.0, dist)); }
#endif
	float fo = 0.0;
	if (flow < 0.5) { float f1 = texture(wtex, p / 4.3 + vec2(0.012, 0.008) * t).b, f2 = texture(wtex, p.yx / 9.7 - vec2(0.006, 0.01) * t).b, fx = f1 * 0.65 + f2 * 0.55; float ph = sin(dph * 2.1 - t * 0.85 + texture(w_noise, p / 60.0).r * 9.0), sw = smoothstep(0.62, 1.0, ph) * smoothstep(2.0, 0.3, dph) * smoothstep(0.35, 0.65, texture(w_noise, p / 23.0 + t * 0.004).g) * amp; float pn = nageur.z * smoothstep(3.2, 2.0, length(wp.xz - V.xz * th - nageur.xy)), edge = mix(smoothstep(0.9, 0.0, min(dv, dph + 0.15)), max(smoothstep(0.9, 0.0, dph + 0.15), smoothstep(0.10, 0.0, dv) * 0.35), pn) * mix(0.35, 1.0, min(1.0, amp)); { float de = smoothstep(-3.0, -0.6, dph); edge *= de; sw *= de; } /* sous le relief : pas d'écume, sinon des triangles blancs au pied des falaises */ fo = smoothstep(0.42, 0.95, fx * 0.75 + max(edge, sw * 0.85) * 0.62) * max(edge, sw); fo += smoothstep(0.80, 1.22, (wp.y - level) * 0.75 / max(swell, 0.4) + fx * 0.55) * 0.6 * smoothstep(0.8, 1.6, swell * amp + 0.35) * k2; }
	else { float f1 = texture(wtex, p / 3.1 - fl * t * 0.8).b, f2 = texture(wtex, p.yx / 5.7 - fl.yx * t * 0.55).b; fo = smoothstep(0.55 - UV.y * 0.45, 1.0, f1 * 0.7 + f2 * 0.6) * (0.25 + UV.y); fo += smoothstep(0.35, 0.0, dv) * 0.4 * f1; }
	fo = clamp(fo + crete, 0.0, 1.0);
	if (below) { fr = nv < 0.66 ? 1.0 : pow(1.0 - (nv - 0.66) / 0.34, 4.0); { vec3 rd = reflect(-V, N); bool lac = level > 1.0; vec3 ha = lac ? vec3(0.036, 0.150, 0.140) : vec3(0.016, 0.205, 0.300), ba = lac ? vec3(0.008, 0.040, 0.050) : vec3(0.002, 0.040, 0.100); float kk = clamp(exp(min(rd.y, 0.0) * 1.33), 0.0, 1.0), jo = sun_col.g * max(sun_dir.y, 0.0) * sh * 0.34 + sky_amb.g * 0.95 + 0.010 * night; re = mix(ba, ha, kk) * (0.55 + 0.75 * kk) * 0.80 * jo; } under = cscr(textureLod(scr, SCREEN_UV + of * 2.0, 0.0).rgb, expo_ecran); }
	vec3 em = mix(under, re, clamp(fr, 0.0, 1.0)) * (1.0 - fo), ec = vec3(0.82, 0.86, 0.88) * fo; em += ec * sky_amb * 1.05; { float lo = below ? 0.0 : smoothstep(2600.0, 11000.0, dist); em = mix(em, sky_h.rgb, lo * 0.92); } EMISSION = cecr(em); ALBEDO = cecr(ec); base_ = em; ROUGHNESS = mix(0.075, 0.24, smoothstep(30.0, 1400.0, dist)) * (0.8 + 0.4 * rough_w); SPECULAR = 0.25 * (1.0 - fo); NORMAL = normalize((VIEW_MATRIX * vec4(N, 0.0)).xyz); ALPHA = below ? 1.0 : smoothstep(0.0, 0.10, th + fo * 0.02);
}
void light() {
	float nl = max(dot(NORMAL, LIGHT), 0.0); vec3 e = LIGHT_COLOR * ATTENUATION * nl; vec3 di = e / PI; vec3 h = normalize(LIGHT + VIEW); float nh = max(dot(NORMAL, h), 0.0), r = ROUGHNESS * ROUGHNESS, r2 = r * r, d = nh * nh * (r2 - 1.0) + 1.0, lh = max(dot(LIGHT, h), 0.0); vec3 sp = e * min(r2 / (PI * d * d), 900.0) * (0.02 + 0.98 * pow(1.0 - lh, 5.0)) * 0.25 / max(lh * lh * (r + 0.5), 0.08) * (1.0 - ALBEDO.g);
#ifdef HQ
	DIFFUSE_LIGHT += di; SPECULAR_LIGHT += sp;
#else
	if (LIGHT_IS_DIRECTIONAL) SPECULAR_LIGHT += soleil_tel((ALBEDO * di + sp) * MONT, base_); else { DIFFUSE_LIGHT += di; SPECULAR_LIGHT += sp; }
#endif

}
