shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#define HABITS
#include "res://shaders/perso.gdshaderinc"
#include "res://shaders/monts.gdshaderinc"
varying float ao_l; // ombre douce, pour light()
#define AOL ao_l
varying mat3 nm;
void vertex() { MONTS((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz); lp = CUSTOM3.xyz; ln = normalize(CUSTOM1.xyz * 2.0 - 1.0); mt = int(floor(CUSTOM2.a * 255.0 / 8.0 + 0.01)); ao_ = CUSTOM2.r; graine = 0.0; zo_ = CUSTOM2.b; cTop = teintes[1]; cPant = teintes[2]; cPeau = teintes[0]; cHair = teintes[5]; nm = mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX); }
void fragment() { if (lp.y < coupe && (mt == 2 || mt == 7 || (mt >= 16 && mt < 24)) || lp.y > ourlet && (mt == 3 || (mt >= 24 && mt < 28))) discard; vec3 n = NORMAL, al, em; float ro, sp, me, cc; matiere(n, VIEW, nm, al, ro, sp, me, cc, em); NORMAL = n; ALBEDO = cecr(al); ROUGHNESS = ro; SPECULAR = sp; METALLIC = me; CLEARCOAT = cc; CLEARCOAT_ROUGHNESS = 0.03; AO = ao_; ao_l = AO; EMISSION = cecr(em + al * cabine * (sky_amb + sun_col * max(sun_dir.y, 0.0) * 0.12)); }
#include "res://shaders/lumiere.gdshaderinc"
