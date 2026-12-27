class_name Voute extends Node
## Ciel et nuages volumétriques calculés par petits carrés dans une carte, puis fondus d'une carte à l'autre : le ciel ne coûte presque rien par image.
## Chaque carte garde la position des nuages à sa création ; le ciel la décale ensuite avec le vent, le mouvement reste donc continu.
const HN := 2300.0 # altitude moyenne des nuages
var N := 1024; var TX := 128; var TY := 64
var at: Atmos; var vp: Array[SubViewport] = []; var r: Array[ColorRect] = []; var m: ShaderMaterial
var act := 0; var k := 0; var fondu := -1.0; var tout := 2; var der := -99.0; var attente := 0.0; var nua: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
static var eaux: Array[ShaderMaterial] = [] # sur téléphone, les eaux reflètent la voûte
var relies := 0
func _ready() -> void:
	if World.hq: N = 2560; TX = 320; TY = 256
	m = ShaderMaterial.new(); m.shader = load("res://shaders/voute.gdshader"); m.set_shader_parameter("noise3", at.mat.get_shader_parameter("noise3")); m.set_shader_parameter("cote", float(N)); m.set_shader_parameter("pas", 60 if World.hq else 44)
	for i in 2:
		var v := SubViewport.new(); v.size = Vector2i(N, N); v.disable_3d = true; v.transparent_bg = true; v.use_hdr_2d = World.hq; v.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER; v.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(v); vp.append(v)
		var c := ColorRect.new(); c.material = m; v.add_child(c); r.append(c); at.mat.set_shader_parameter("voute_a" if i == 0 else "voute_b", v.get_texture())
func _params(i: int) -> void:
	for p in ["sd", "md", "haze", "light_c", "amb_c", "nightf", "cam_h", "dark", "t"]: m.set_shader_parameter(p, at.ciel[p])
	m.set_shader_parameter("nu", at.nuage); nua[i] = at.wofs
func _regler(p: String, v: Variant) -> void:
	at.ciel[p] = v
	for e in eaux: e.set_shader_parameter(p, v)
func maj(dt: float) -> void:
	_carte(dt); _regler("dep_a", (at.wofs - nua[0]) / HN); _regler("dep_b", (at.wofs - nua[1]) / HN)
	if relies != eaux.size():
		relies = eaux.size()
		for e in eaux: e.set_shader_parameter("voute_a", vp[0].get_texture()); e.set_shader_parameter("voute_b", vp[1].get_texture())
func _carte(dt: float) -> void:
	if absf(at.tod - der) > 0.12: tout = 2
	if tout > 0: # saut d'heure : les deux cartes d'un coup
		tout -= 1; der = at.tod; _params(tout); r[tout].position = Vector2.ZERO; r[tout].size = Vector2(N, N); vp[tout].render_target_update_mode = SubViewport.UPDATE_ONCE
		k = 0; fondu = -1.0; attente = 0.3; act = 1; _regler("voute_k", float(tout)); at.presse = true; return
	if fondu >= 0.0: # passage de l'ancienne carte à la nouvelle
		fondu = minf(fondu + dt / 1.6, 1.0); _regler("voute_k", fondu if act == 1 else 1.0 - fondu)
		if fondu >= 1.0: fondu = -1.0; act = 1 - act; k = 0; attente = 0.4
		return
	attente -= dt
	if attente > 0.0: return
	if k == 0: _params(act); der = at.tod
	var nx := N / TX; r[act].position = Vector2((k % nx) * TX, (k / nx) * TY); r[act].size = Vector2(TX, TY); vp[act].render_target_update_mode = SubViewport.UPDATE_ONCE; k += 1
	if k >= nx * (N / TY): fondu = 0.0
