shader_type spatial;
render_mode cull_disabled, world_vertex_coords, depth_draw_never;
#include "res://shaders/world.gdshaderinc"
#include "res://shaders/monts.gdshaderinc"
// Grande cascade : filets qui se séparent en tombant, paquets d'eau accélérés par la pesanteur, voile d'embruns sur les bords.
uniform sampler2D wtex : filter_linear_mipmap, repeat_enable;
varying vec3 wp; varying float ts;
float filets(float x, float y) { return texture(w_noise, vec2(x * 0.021, y * 0.0021 + 0.13)).r * 0.62 + texture(w_noise, vec2(x * 0.083 + 0.4, y * 0.0050)).g * 0.38; }
void vertex() { MONTS(VERTEX); wp = VERTEX; ts = sqrt(max(UV.y, 0.0) * 2.0 / 9.81); VERTEX += NORMAL * (texture(w_noise, vec2(UV.x * 0.03, ts * 0.32 - wtime * 0.30)).r - 0.5) * 7.0 * UV2.y; }
void fragment() { // UV : mètres en travers, mètres de chute ; UV2 : bord (0 centre, 1 bord), avancement
	float x = UV.x + (texture(w_noise, vec2(UV.x * 0.012, ts * 0.21 - wtime * 0.12)).g - 0.5) * 5.0 * UV2.y, y = UV.y, u = ts - wtime * 0.92;
	float s = filets(x, y), sg = filets(x + 0.7, y) - filets(x - 0.7, y); float a = texture(wtex, vec2(x * 0.110, u * 0.55)).b, b = texture(wtex, vec2(x * 0.31 + 0.31, u * 1.05)).b, c = texture(w_noise, vec2(x * 0.034, u * 0.24)).r; float d = s * 1.10 + a * 0.36 + b * 0.24 + c * 0.42;
	float bord = smoothstep(0.35, 1.0, UV2.x + (c - 0.5) * 0.45), seuil = mix(0.66, 0.98, UV2.y * 0.55 + 0.1) + bord * 0.62; float dens = smoothstep(seuil - 0.20, seuil + 0.42, d), voile = (1.0 - smoothstep(0.55, 1.0, UV2.x)) * smoothstep(0.05, 0.6, UV2.y) * 0.34 * (0.5 + c);
	ALPHA = clamp(max(dens, voile), 0.0, 0.97) * smoothstep(1.0, 0.95, UV2.y); vec3 T = normalize(cross(vec3(0.0, 1.0, 0.0), NORMAL)); NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(normalize(cross(vec3(0.0, 1.0, 0.0), (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz)), 0.0)).xyz * -sg * 6.5);
	ALBEDO = cecr(mix(vec3(0.30, 0.42, 0.48), vec3(0.93, 0.95, 0.96), smoothstep(0.10, 0.95, dens * (0.55 + 0.75 * a)))); ROUGHNESS = 0.62; SPECULAR = 0.25; BACKLIGHT = vec3(0.30);
}
#include "res://shaders/lumiere.gdshaderinc"
