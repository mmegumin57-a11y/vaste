// Atmosphère et nuages volumétriques, partagés par le ciel (PC) et par la voûte précalculée (téléphone).
global uniform vec4 cloud;
#ifndef CLD
#define CLD cloud
#endif
global uniform sampler2D w_noise : filter_linear_mipmap, repeat_enable;
uniform sampler3D noise3 : filter_linear, repeat_enable;
uniform vec3 sd = vec3(0.3, 0.8, 0.2);
uniform vec3 md = vec3(-0.3, 0.6, 0.2);
uniform float sun_e = 3.4;
uniform float haze = 1.0;
uniform vec3 light_c = vec3(3.0);
uniform vec3 amb_c = vec3(0.3, 0.45, 0.7);
uniform float nightf = 0.0;
uniform float cam_h = 100.0;
uniform float dark = 0.0; // orage
uniform float t = 0.0;
const float RE = 6371e3; const float RA = 6461e3;
const vec3 BR = vec3(5.802e-6, 13.558e-6, 33.1e-6); const vec3 BO = vec3(0.650e-6, 1.881e-6, 0.085e-6);

float ex(vec3 o, vec3 d, float r) { float b = dot(o, d), c = dot(o, o) - r * r, h = b * b - c; return h < 0.0 ? -1.0 : -b + sqrt(h); }
vec3 od(vec3 o, vec3 d, int n) { // profondeur optique (R, M, O) vers l'espace
	float T = ex(o, d, RA), p = 0.0; vec3 s = vec3(0.0);
	for (int i = 1; i <= n; i++) { float q = float(i) / float(n); float e = T * q * q; float x = (p + e) * 0.5, h = max(length(o + d * x) - RE, 0.0); s += vec3(exp(-h / 8000.0), exp(-h / 1200.0), max(0.0, 1.0 - abs(h - 25000.0) / 15000.0)) * (e - p); p = e; }
	return s;
}
vec3 trans(vec3 s) { return exp(-(BR * s.x + 4.4e-6 * haze * s.y + BO * s.z)); }
float pr(float m) { return 0.0596831 * (1.0 + m * m); }
float hg(float m, float g) { float k = 1.0 + g * g - 2.0 * g * m; return 0.0795775 * (1.0 - g * g) / (k * sqrt(k)); }
vec3 atmo(vec3 d, out vec3 T, int N, int K) {
	vec3 o = vec3(0.0, RE + max(cam_h, 2.0), 0.0); d = normalize(vec3(d.x, max(d.y, 0.0) + 0.002 + 0.02 * smoothstep(0.03, -0.3, d.y), d.z)); float L = ex(o, d, RA), p = 0.0, m = dot(d, sd); vec3 c = vec3(0.0), s = vec3(0.0);
	float shade = smoothstep(-0.16, 0.04, sd.y);
	for (int i = 1; i <= N; i++) {
		float q = float(i) / float(N), e = L * q * q, x = (p + e) * 0.5, dt = e - p; p = e; vec3 P = o + d * x; float h = max(length(P) - RE, 0.0), r = exp(-h / 8000.0) * dt, mi = exp(-h / 1200.0) * dt; s += vec3(r, mi, max(0.0, 1.0 - abs(h - 25000.0) / 15000.0) * dt);
		float u = dot(P, sd); bool blk = u < 0.0 && length(P - u * sd) < RE; vec3 Tv = trans(s), sc = BR * r + 4.0e-6 * haze * mi;
		if (!blk) { vec3 Ts = trans(od(P, sd, K)); c += Tv * Ts * (BR * r * pr(m) + 4.0e-6 * haze * mi * (hg(m, 0.76) * 0.8 + hg(m, -0.1) * 0.2)); c += Tv * sc * sqrt(Ts) * 0.052 * shade; }
		else c += Tv * BR * r * 0.0035 * shade * vec3(0.5, 0.62, 1.0);
	}
	T = trans(s); return c * sun_e * PI;
}
float cov(vec2 q) { float a = textureLod(w_noise, q * 0.0000361, 0.0).r, b = textureLod(w_noise, q * 0.000143 + 0.37, 0.0).g; return clamp(CLD.z + (a - 0.5) * 1.5 + (b - 0.5) * 0.85, 0.0, 1.0); }
const float CB = 1500.0; const float CT = 3700.0;
float dens(vec3 p, float lod) {
	float h = (p.y - CB) / (CT - CB); if (h < 0.0 || h > 1.0) return 0.0; vec2 q = p.xz - CLD.xy; float c = cov(q), top = mix(0.28, 1.0, smoothstep(0.35, 0.85, c)); float g = smoothstep(0.0, 0.07, h) * smoothstep(top, top * 0.45, h);
	float s = textureLod(noise3, vec3(q.x, p.y * 1.25, q.y) * 0.000235, lod).r; float x = s * g - (1.0 - c) * 0.86; if (x <= 0.0) return 0.0;
	if (lod < 1.0) { float f = textureLod(noise3, vec3(q.x, p.y, q.y).zxy * 0.00142 + t * 0.0004, 0.0).g * 0.62 + textureLod(noise3, vec3(q.x, p.y, q.y).yzx * 0.0047, 0.0).g * 0.38; x -= mix(1.0 - f, f, clamp(h * 4.0, 0.0, 1.0)) * 0.24 * (1.0 - clamp(x * 1.7, 0.0, 1.0)); }
	return clamp(x * 3.4, 0.0, 1.0);
}
vec4 clouds(vec3 d, float jit, int N) {
	if (d.y < 0.012) return vec4(0.0, 0.0, 0.0, 1.0); float y0 = cam_h, r = RE; // couche courbe : les nuages plongent vers l'horizon
	float b = d.y * r, a0 = -b + sqrt(b * b + 2.0 * r * (CB - y0)), a1 = -b + sqrt(b * b + 2.0 * r * (CT - y0)); a1 = min(a1, a0 + 13000.0); float st = (a1 - a0) / float(N), T = 1.0; vec3 c = vec3(0.0); vec3 L = sd.y > -0.06 ? sd : md; float m = dot(d, L), ph = mix(hg(m, 0.72), hg(m, -0.18), 0.45) * 1.15 + 0.022; if (a0 > 90000.0) return vec4(0.0, 0.0, 0.0, 1.0);
	float x = a0 + st * jit; for (int i = 0; i < N; i++) {
		vec3 p = d * x; p.y = y0 + d.y * x + x * x / (2.0 * r); float v = dens(p, x > 26000.0 ? 1.0 : 0.0);
		if (v > 0.002) { float s = 0.0, l = 70.0; vec3 q = p; for (int j = 0; j < 5; j++) { q += L * l; s += dens(q, 1.0) * l; l *= 1.75; } float h = (p.y - CB) / (CT - CB); float be = exp(-s * 0.0085) * 0.80 + exp(-s * 0.0016) * 0.20; float pw = 1.0 - exp(-v * 7.0 - 0.35); vec3 EE = light_c * be * pw * ph * mix(10.5, 2.3, nightf) + amb_c * (0.30 + 0.80 * h) * (1.0 - dark * 0.55) * mix(1.0, 0.62, nightf); float e = exp(-v * st * 0.0088); c += T * (1.0 - e) * EE; T *= e; if (T < 0.012) { T = 0.0; break; } }
		x += st;
	}
	float f = smoothstep(9000.0, 60000.0, a0); return vec4(c * (1.0 - f), mix(T, 1.0, f));
}
vec2 voute_uv(vec3 d, vec2 dep) { d = normalize(vec3(d.x - dep.x * d.y, d.y, d.z - dep.y * d.y)); float r = sqrt(1.0 - pow(clamp(d.y, 0.0, 1.0), 0.7)); return 0.5 + normalize(d.xz + vec2(1e-6, 0.0)) * r * 0.49; } // finesse répartie : un peu plus vers l'horizon, sans flou au-dessus de la tête (l'inverse est dans voute.gdshader)
