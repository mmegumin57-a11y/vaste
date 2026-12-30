shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Une personne réaliste à squelette (conducteurs, pilotes). Voir gens_reels.gdshaderinc ; la foule utilise foule.gdshader.
#include "res://shaders/gens_reels.gdshaderinc"
#include "res://shaders/monts.gdshaderinc"
uniform vec3 teintes[16] : source_color; uniform float teinter = 0.0; uniform float cabine = 0.0;
varying float ao_l;
#define AOL ao_l
varying float ht;
void vertex() { MONTS((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz); mt = int(floor(CUSTOM2.a * 255.0 / 8.0 + 0.01)); graine = 0.0; teint = teinter; cTop = teintes[1]; ht = (MODEL_MATRIX * vec4(NORMAL, 0.0)).y; }
void fragment() { if (vide(UV)) discard; vec3 n = NORMAL, al; float ro, sp; reel(UV, VERTEX, ht, n, al, ro, sp); NORMAL = n; ALBEDO = cecr(al); ROUGHNESS = ro; SPECULAR = sp; AO = 1.0; ao_l = 1.0; EMISSION = cecr(al * cabine * (sky_amb + sun_col * max(sun_dir.y, 0.0) * 0.12)); }
#include "res://shaders/lumiere.gdshaderinc"
