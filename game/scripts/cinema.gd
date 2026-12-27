class_name Cinema extends CanvasLayer
## Dernière passe d'image : étalonnage selon l'heure et le temps, flou de vitesse, halo du soleil.
var main: Node3D
var m: ShaderMaterial
var force := 1.0 # réglage du flou de vitesse
var fl := 0.0
var so := 0.0
var ts := 0.0
var vu := 0.0
const T := {"jour": [Vector3(0.90, 0.97, 1.09), Vector3(1.04, 1.01, 0.95), 0.34, 0.30], "or": [Vector3(0.82, 0.93, 1.19), Vector3(1.10, 1.00, 0.84), 0.46, 0.40], "nuit": [Vector3(0.86, 0.95, 1.15), Vector3(1.05, 1.00, 0.92), 0.30, 0.34], "pluie": [Vector3(0.88, 0.98, 1.10), Vector3(1.00, 1.00, 1.01), 0.40, 0.16]}
func _ready() -> void:
	layer = -1; m = ShaderMaterial.new(); m.shader = load("res://shaders/cinema.gdshader"); var r := ColorRect.new(); r.material = m; r.mouse_filter = Control.MOUSE_FILTER_IGNORE; r.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(r)
func maj(dt: float) -> void:
	var a: Atmos = main.atmos; var c := get_viewport().get_camera_3d(); if c == null: return
	var sz := Vector2(get_viewport().get_visible_rect().size); var y := a.sd.y; var w := {"or": smoothstep(0.36, 0.10, y) * smoothstep(-0.13, -0.02, y), "nuit": smoothstep(0.0, -0.12, y)}; w["jour"] = maxf(1.0 - w["or"] - w["nuit"], 0.0); var o := Vector3.ZERO; var h := Vector3.ZERO; var k := 0.0; var v := 0.0; var s := 0.0
	for n: String in w: var q: Array = T[n]; o += q[0] * w[n]; h += q[1] * w[n]; k += q[2] * w[n]; v += q[3] * w[n]; s += w[n]
	var p := clampf(a.rain * 1.4, 0.0, 1.0) * 0.8; var P: Array = T["pluie"]; m.set_shader_parameter("ombre", (o / s).lerp(P[0], p)); m.set_shader_parameter("haute", (h / s).lerp(P[1], p)); m.set_shader_parameter("contraste", lerpf(k / s, P[2], p)); m.set_shader_parameter("vib", lerpf(v / s, P[3], p)); m.set_shader_parameter("asp", sz.x / maxf(sz.y, 1.0)); m.set_shader_parameter("img", float(Engine.get_frames_drawn() % 8))
	# soleil : visible à l'écran et non masqué
	ts -= dt; var sp := c.global_position + a.sd * 900.0; var dev := not c.is_position_behind(sp); var su := c.unproject_position(sp) / sz if dev else Vector2(9, 9)
	if ts < 0.0: ts = 0.12; vu = 0.0; if dev and y > -0.02: var r := PhysicsRayQueryParameters3D.create(c.global_position, c.global_position + a.sd * 1500.0, 1); vu = 1.0 if c.get_world_3d().direct_space_state.intersect_ray(r).is_empty() else 0.0
	so = move_toward(so, vu * smoothstep(1.25, 0.85, maxf(absf(su.x * 2.0 - 1.0), absf(su.y * 2.0 - 1.0))) * smoothstep(-0.02, 0.05, y) * smoothstep(0.92, 0.55, a.cover) * lerpf(0.45, 1.0, w["or"]), dt * 4.0); m.set_shader_parameter("soleil", Vector3(su.x, su.y, so)); m.set_shader_parameter("soleil_c", Vector3(1.0, lerpf(0.90, 0.62, w["or"]), lerpf(0.76, 0.30, w["or"])))
	# flou de vitesse
	var but := 0.0; var j: Node = main.jeu; if j and is_instance_valid(j.veh):
		var veh: Vehicule = j.veh; var vl := veh.linear_velocity; but = smoothstep(16.0, 88.0, vl.length()) * force * (0.45 if j.cam.mode == 2 else 1.0) + 0.25 * force * float(veh.turbo and vl.length() > 20.0); if veh.genre in ["avion", "helico"] or veh.en_vol: but *= clampf(45.0 / maxf(veh.global_position.y - World.height(veh.global_position.x, veh.global_position.z), 1.0), 0.28, 1.0)
		var av := c.global_position + vl.normalized() * 300.0
		if vl.length() > 3.0 and not c.is_position_behind(av): m.set_shader_parameter("fuite", (c.unproject_position(av) / sz).clamp(Vector2(0.15, 0.2), Vector2(0.85, 0.75)))
		if j.cam.mode != 2:
			var mi := Vector2(9, 9); var ma := Vector2(-9, -9); for i in 8: var q := veh.global_transform * Vector3((float(i & 1) - 0.5) * veh.d.la, float((i >> 1) & 1) * veh.d.h, (float((i >> 2) & 1) - 0.5) * veh.d.l); if not c.is_position_behind(q): var e := c.unproject_position(q) / sz; mi = mi.min(e); ma = ma.max(e)
			m.set_shader_parameter("masque", Vector4((mi.x + ma.x) * 0.5, (mi.y + ma.y) * 0.5, maxf((ma.x - mi.x) * 0.60, 0.01), maxf((ma.y - mi.y) * 0.62, 0.01)))
		else: m.set_shader_parameter("masque", Vector4(0.5, 0.95, 0.75, 0.50))
	fl = lerpf(fl, but, 1.0 - exp(-dt * 5.0)); m.set_shader_parameter("flou", fl if World.hq else 0.0)
