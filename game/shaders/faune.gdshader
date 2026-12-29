shader_type spatial;
render_mode cull_back, diffuse_burley;
#include "res://shaders/world.gdshaderinc"
#include "res://shaders/monts.gdshaderinc"
// Animaux : pattes, cou et tête animés au sommet. INSTANCE_CUSTOM : phase du pas, allure (0 arrêt, 0,5 pas, 1 course), tête baissée, graine.
// Couleur de sommet : r patte, g tête et cou, b poil clair, a partie sombre ; uv : ombre douce, course de la patte (tools/blender/faune.py)
uniform vec3 pivots = vec3(1.0, -0.5, 0.5); // hauteur des hanches, avancée des pattes avant et arrière
uniform vec2 cou = vec2(1.0, -0.4);
uniform float bas = 1.0; // angle du cou pour brouter
uniform vec3 poil_a = vec3(0.3); uniform vec3 poil_b = vec3(0.2); uniform vec3 clair = vec3(0.6); uniform vec3 sombre = vec3(0.05);
uniform float vol = 0.0; // 1 : oiseau en vol, les ailes battent
varying float ao_l; // ombre douce, pour light()
#define AOL ao_l
varying vec3 lp; varying vec3 teint; varying vec2 zone; varying float oc;
void tourne(inout vec3 v, inout vec3 n, vec2 c, float a) { float s = sin(a), k = cos(a); vec2 p = v.yz - c; v.yz = c + vec2(k * p.x + s * p.y, -s * p.x + k * p.y); n.yz = vec2(k * n.y + s * n.z, -s * n.y + k * n.z); }
void vertex() { MONTS((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
	vec4 q = INSTANCE_CUSTOM; vec3 v = VERTEX, n = NORMAL; lp = v; float al = q.y;
	if (vol > 0.5) { float b = sin(wtime * 15.0 + q.w * 50.0), x = abs(v.x); v.y += x * (0.15 + 0.75 * b) - 0.18 * max(x - 0.6, 0.0) * b; n = vec3(-sign(v.x) * 0.5 * b * step(0.06, x), 1.0, 0.0); }
	else {
		int p = int(COLOR.r * 4.0 + 0.5); float w = UV.y;
		if (p > 0 && w > 0.0) {
			float dp = p == 1 ? 0.0 : p == 2 ? mix(0.5, 0.12, step(0.75, al)) : p == 3 ? mix(0.75, 0.50, step(0.75, al)) : mix(0.25, 0.62, step(0.75, al)), t = (q.x + dp) * TAU, leve = max(cos(t), 0.0) * al, k = max(w - 0.45, 0.0);
			tourne(v, n, vec2(pivots.x, p < 3 ? pivots.y : pivots.z), sin(t) * al * mix(0.62, 0.80, al) * smoothstep(0.0, 0.30, w)); v.z += leve * k * pivots.x * 0.75; v.y += leve * k * pivots.x * 0.42;
		}
		float h = COLOR.g; if (h > 0.0) tourne(v, n, cou, h * (q.z * bas + 0.05 * sin(wtime * (1.1 + q.w) + q.w * 40.0) - 0.10 * al * sin(q.x * TAU * 2.0)));
		v.y += al * al * 0.05 * pivots.x * sin(q.x * TAU * 2.0);
	}
	VERTEX = v; NORMAL = normalize(n); teint = mix(poil_a, poil_b, fract(q.w * 7.3)) * (0.86 + 0.28 * fract(q.w * 31.7)); zone = COLOR.ba; oc = UV.x;
}
void fragment() {
	float g = texture(w_noise, lp.zy * vec2(0.9, 2.3)).r * 0.6 + texture(w_noise, lp.xz * 3.1 + lp.y).g * 0.4; vec2 z = vol > 0.5 ? vec2(1.0, smoothstep(0.55, 1.1, abs(lp.x))) : zone; float o = vol > 0.5 ? 1.0 : oc;
	vec3 al = mix(mix(teint, clair, smoothstep(0.25, 0.75, z.x + (g - 0.5) * 0.3)), sombre, smoothstep(0.30, 0.70, z.y + (g - 0.5) * 0.25)) * (0.62 + 0.76 * g);
	ALBEDO = cecr(al * mix(1.0, 0.72, wet)); ROUGHNESS = 0.86; SPECULAR = 0.18; AO = o; ao_l = o; vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz; EMISSION = cecr(al * lamp_light(w, 0.7) * o);
}
#include "res://shaders/lumiere.gdshaderinc"
