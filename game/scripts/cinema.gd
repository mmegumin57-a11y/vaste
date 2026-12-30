class_name Cinema extends CanvasLayer
## Dernière passe d'image : étalonnage selon l'heure et le temps, flou de vitesse, halo du soleil.
var main: Node3D
var m: ShaderMaterial
var force := 1.0 # réglage du flou de vitesse
var fl := 0.0
var so := 0.0
var ts := 0.0
var vu := 0.0
var vo := 0.0
const T := {"jour": [Vector3(0.90, 0.97, 1.09), Vector3(1.04, 1.01, 0.95), 0.34, 0.30], "or": [Vector3(0.82, 0.93, 1.19), Vector3(1.10, 1.00, 0.84), 0.46, 0.40], "nuit": [Vector3(0.86, 0.95, 1.15), Vector3(1.05, 1.00, 0.92), 0.30, 0.34], "pluie": [Vector3(0.88, 0.98, 1.10), Vector3(1.00, 1.00, 1.01), 0.40, 0.16], "val": [Vector3(0.80, 0.98, 1.17), Vector3(0.99, 0.99, 1.04), 0.40, 0.34]}
func _ready() -> void:
	layer = -1; m = ShaderMaterial.new(); m.shader = load("res://shaders/cinema.gdshader" if World.hq else "res://shaders/cinema_tel.gdshader"); var r := ColorRect.new(); r.material = m; r.mouse_filter = Control.MOUSE_FILTER_IGNORE; r.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(r)
func maj(dt: float) -> void:
	var a: Atmos = main.atmos; var c := get_viewport().get_camera_3d(); if c == null: return
	var sz := Vector2(get_viewport().get_visible_rect().size); var y := a.sd.y; var w := {"or": smoothstep(0.36, 0.10, y) * smoothstep(-0.13, -0.02, y), "nuit": smoothstep(0.0, -0.12, y)}; w["jour"] = maxf(1.0 - w["or"] - w["nuit"], 0.0); var o := Vector3.ZERO; var h := Vector3.ZERO; var k := 0.0; var v := 0.0; var s := 0.0
	for n: String in w: var q: Array = T[n]; o += q[0] * w[n]; h += q[1] * w[n]; k += q[2] * w[n]; v += q[3] * w[n]; s += w[n]
	var p := clampf(a.rain * 1.4, 0.0, 1.0) * 0.8; var P: Array = T["pluie"]; m.set_shader_parameter("asp", sz.x / maxf(sz.y, 1.0)); o = (o / s).lerp(P[0], p); h = (h / s).lerp(P[1], p); k = lerpf(k / s, P[2], p); v = lerpf(v / s, P[3], p)
	if a.val > 0.0: P = T["val"]; o = o.lerp(P[0], a.val); h = h.lerp(P[1], a.val); k = lerpf(k, P[2], a.val); v = lerpf(v, P[3], a.val)
	if World.hq: m.set_shader_parameter("ombre", o); m.set_shader_parameter("haute", h); m.set_shader_parameter("contraste", k); m.set_shader_parameter("vib", v); m.set_shader_parameter("img", float(Engine.get_frames_drawn() % 8))
	else: _table(o, h, k, v)
	# soleil : visible à l'écran et non masqué
	ts -= dt; var sp := c.global_position + a.sd * 900.0; var dev := not c.is_position_behind(sp); var su := c.unproject_position(sp) / sz if dev else Vector2(9, 9)
	if ts < 0.0: ts = 0.12; vu = 0.0; if dev and y > -0.02: var r := PhysicsRayQueryParameters3D.create(c.global_position, c.global_position + a.sd * 1500.0, 1); vu = 1.0 if c.get_world_3d().direct_space_state.intersect_ray(r).is_empty() else 0.0
	so = move_toward(so, vu * smoothstep(1.25, 0.85, maxf(absf(su.x * 2.0 - 1.0), absf(su.y * 2.0 - 1.0))) * smoothstep(-0.02, 0.05, y) * smoothstep(0.92, 0.55, a.cover) * lerpf(0.45, 1.0, w["or"]), dt * 4.0); m.set_shader_parameter("soleil", Vector3(su.x, su.y, so)); m.set_shader_parameter("soleil_c", Vector3(1.0, lerpf(0.90, 0.62, w["or"]), lerpf(0.76, 0.30, w["or"])))
	if not World.hq: # brume dorée : remplace le brouillard en volume du PC
		var face := -c.global_basis.z.dot(a.sd); vo = lerpf(vo, 0.80 * smoothstep(0.42, 0.06, y) * smoothstep(-0.09, 0.0, y) * smoothstep(-0.10, 0.75, face) * smoothstep(0.95, 0.50, a.cover) * (1.0 - clampf(a.rain * 2.0, 0.0, 1.0)) * (0.45 if main.jeu and main.jeu.cam.mode == 2 else 1.0), 1.0 - exp(-dt * 3.0))
		if su.x > 8.0: vo = 0.0
		m.set_shader_parameter("voile", vo); return
	# flou de vitesse
	var but := 0.0; var j: Node = main.jeu; if j and is_instance_valid(j.veh):
		var veh: Vehicule = j.veh; var vl := veh.linear_velocity; but = smoothstep(16.0, 88.0, vl.length()) * force * (0.45 if j.cam.mode == 2 else 1.0) + 0.25 * force * float(veh.turbo and vl.length() > 20.0); if veh.genre in ["avion", "helico", "jetpack", "soucoupe"] or veh.en_vol: but *= clampf(45.0 / maxf(veh.global_position.y - World.height(veh.global_position.x, veh.global_position.z), 1.0), 0.28, 1.0)
		var av := c.global_position + vl.normalized() * 300.0
		if vl.length() > 3.0 and not c.is_position_behind(av): m.set_shader_parameter("fuite", (c.unproject_position(av) / sz).clamp(Vector2(0.15, 0.2), Vector2(0.85, 0.75)))
		if j.cam.mode != 2:
			var mi := Vector2(9, 9); var ma := Vector2(-9, -9); for i in 8: var q := veh.global_transform * Vector3((float(i & 1) - 0.5) * veh.d.la, float((i >> 1) & 1) * veh.d.h, (float((i >> 2) & 1) - 0.5) * veh.d.l); if not c.is_position_behind(q): var e := c.unproject_position(q) / sz; mi = mi.min(e); ma = ma.max(e)
			m.set_shader_parameter("masque", Vector4((mi.x + ma.x) * 0.5, (mi.y + ma.y) * 0.5, maxf((ma.x - mi.x) * 0.60, 0.01), maxf((ma.y - mi.y) * 0.62, 0.01)))
		else: m.set_shader_parameter("masque", Vector4(0.5, 0.95, 0.75, 0.50))
	fl = lerpf(fl, but, 1.0 - exp(-dt * 5.0)); m.set_shader_parameter("flou", fl if World.hq else 0.0)

# --- téléphone : même courbe AgX et même étalonnage que sur PC, dans une table de couleurs NL³ appliquée par le moteur avec le halo (aucune copie de l'écran) ---
const NL := 24
var lut: ImageTexture3D; var li: Array[Image] = []; var lz := 0; var lp: Array = []; var brut := PackedVector3Array()
static func _courbe(x: float) -> float: # AgX de Godot, contraste 1,2 et blanc 14
	if x < 0.1842: var t := pow(maxf(x, 0.0), 1.2); return t / (t + 0.5816)
	var d := x - 0.1842; return minf(0.1842 + 0.979 * d * (1.0 + d / 229.06) / (1.0 + 1.2 * d), 1.0)
static func _enc(y: float) -> float: return 12.92 * maxf(y, 0.0) if y < 0.0031308 else 1.055 * pow(minf(y, 1.0), 1.0 / 2.4) - 0.055
func _brut() -> void: # couleur affichée pour chaque case, avant étalonnage. Le moteur lit la case i pour la valeur (i + 0,5) / NL.
	var A := Basis(Vector3(0.544814746, 0.140416948, 0.088810420), Vector3(0.373787398, 0.754137555, 0.178871756), Vector3(0.081397855, 0.105445497, 0.732317824)); var B := Basis(Vector3(1.964887412, -0.299313365, -0.164352743), Vector3(-0.855988496, 1.326397965, -0.238183969), Vector3(-0.108898916, -0.027084600, 1.402536712))
	var v := PackedFloat32Array(); for i in NL: var x := (i + 0.5) / NL if i > 0 else 0.35 / NL; v.append((x / 12.92 if x < 0.04045 else pow((x + 0.055) / 1.055, 2.4)) * Atmos.PLAGE)
	brut.resize(NL * NL * NL); var n := 0
	for b in NL: for g in NL: for r in NL: var c := A * Vector3(v[r], v[g], v[b]); c = B * Vector3(_courbe(c.x), _courbe(c.y), _courbe(c.z)); brut[n] = Vector3(_enc(c.x), _enc(c.y), _enc(c.z)); n += 1
func _table(o: Vector3, h: Vector3, k: float, v: float) -> void:
	if lz < 0: # à jour : ne refaire la table que si la lumière a changé
		if (o - lp[0]).length() + (h - lp[1]).length() + (absf(k - lp[2]) + absf(v - lp[3])) * 0.5 < 0.010: return
		lz = 0
	if brut.is_empty(): _brut()
	if lz == 0: lp = [o, h, k, v]
	while lz < NL:
		var D := PackedByteArray(); D.resize(NL * NL * 4); var n := 0; o = lp[0]; h = lp[1]; k = lp[2]; v = lp[3]; var q := lz * NL * NL
		for i in NL * NL:
			var c := brut[q + i]; var l := c.x * 0.2126 + c.y * 0.7152 + c.z * 0.0722; c = c.lerp(c * c * (Vector3(3, 3, 3) - 2.0 * c), k) * o.lerp(Vector3.ONE, smoothstep(0.0, 0.42, l)) * Vector3.ONE.lerp(h, smoothstep(0.38, 0.95, l))
			var sa := maxf(c.x, maxf(c.y, c.z)) - minf(c.x, minf(c.y, c.z)); l = c.x * 0.2126 + c.y * 0.7152 + c.z * 0.0722; c = Vector3(l, l, l).lerp(c, 1.0 + v * (1.0 - sa)).clampf(0.0, 1.0) * 255.0; D[n] = roundi(c.x); D[n + 1] = roundi(c.y); D[n + 2] = roundi(c.z); D[n + 3] = 255; n += 4
		if li.size() < NL: li.append(Image.create_from_data(NL, NL, false, Image.FORMAT_RGBA8, D))
		else: li[lz] = Image.create_from_data(NL, NL, false, Image.FORMAT_RGBA8, D)
		lz += 1; if lut: break # une tranche par image, sauf la première fois
	if lz < NL: return
	lz = -1; if lut: lut.update(li); return
	lut = ImageTexture3D.new(); lut.create(Image.FORMAT_RGBA8, NL, NL, NL, false, li); var e: Environment = main.atmos.env; e.adjustment_enabled = true; e.adjustment_brightness = 1.0; e.adjustment_contrast = 1.0; e.adjustment_saturation = 1.0; e.adjustment_color_correction = lut
