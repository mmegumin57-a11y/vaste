shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Décor de course : portiques, panneaux, barrières, bouées, drapeaux. UV : atlas ; COLOR : teinte ; UV2.x : lumière propre ; UV2.y : souplesse au vent.
#include "res://shaders/world.gdshaderinc"
#include "res://shaders/monts.gdshaderinc"
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float allume = 1.0;
varying float em;
void vertex() { MONTS((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
	em = UV2.x; vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (UV2.y > 0.001) { float ph = wtime * 5.2 + w.x * 0.7 + w.z * 0.9 - UV2.y * 3.0; vec3 d = vec3(wind.x, 0.0, wind.y) * (0.10 * sin(ph) + 0.05 * sin(ph * 2.3 + 1.0)) * UV2.y * (0.6 + wind.z); VERTEX += (inverse(MODEL_MATRIX) * vec4(d, 0.0)).xyz; }
}
void fragment() {
	vec4 t = clin4(texture(atlas, UV)); vec3 al = t.rgb * COLOR.rgb; ALBEDO = cecr(al * mix(1.0, 0.8, wet)); ROUGHNESS = mix(0.52, 0.22, wet); SPECULAR = 0.45; METALLIC = COLOR.a < 0.5 ? 0.75 : 0.0; if (!FRONT_FACING) NORMAL = -NORMAL;
	vec3 p = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz; float ni = dusk(); EMISSION = cecr((em > 1.5 ? COLOR.rgb * em * mix(0.55, 1.0, ni) : al * em * mix(0.35, 1.0, ni)) * allume + al * lamp_light(p, 0.6));
}
#include "res://shaders/lumiere.gdshaderinc"
