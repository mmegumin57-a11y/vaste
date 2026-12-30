class_name Evenements extends Node3D
## Petits événements du monde : dauphins au large le jour, feu d'artifice le soir au-dessus de la jetée ou du port.
const TIRS := [Vector3(2520, 0, 2890), Vector3(420, 0, 3480)] # au large de la grande roue, puis devant Port-Solane
const COUL := [Color(1.0, 0.45, 0.10), Color(0.25, 0.55, 1.0), Color(1.0, 0.16, 0.20), Color(0.30, 1.0, 0.45), Color(1.0, 0.82, 0.38), Color(0.75, 0.32, 1.0)]
var jeu: Node
var fus: Array = [] # [nœud, matière, âge, éclaté]
var tf := 0.0; var soir := 0; var rng := RandomNumberGenerator.new()
var dau: MultiMesh; var nd: MultiMeshInstance3D; var dc := Vector3.INF; var dt_ := 0.0; var td := 0.0; var hors := PackedByteArray()
func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; rng.seed = 31; var sh: Shader = load("res://shaders/feu.gdshader"); var q := QuadMesh.new(); q.size = Vector2(2, 2)
	for i in 7 if World.hq else 4:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = q; mm.instance_count = 260 if World.hq else 110
		for k in mm.instance_count: var d := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized() * 0.5 + Vector3(0.5, 0.5, 0.5); mm.set_instance_transform(k, Transform3D()); mm.set_instance_custom_data(k, Color(d.x, d.y, d.z, rng.randf()))
		var m := ShaderMaterial.new(); m.shader = sh; var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.custom_aabb = AABB(Vector3(-90, -10, -90), Vector3(180, 330, 180)); n.visible = false; add_child(n); fus.append([n, m, 99.0, false])
	dau = MultiMesh.new(); dau.transform_format = MultiMesh.TRANSFORM_3D; dau.use_custom_data = true; dau.mesh = Vmsh.load_mesh("f_dauphin_0" if World.hq else "f_dauphin_1"); dau.instance_count = 5; dau.visible_instance_count = 0; var md := ShaderMaterial.new(); md.shader = load("res://shaders/faune.gdshader")
	for k: Array in [["poil_a", Vector3(0.085, 0.105, 0.125)], ["poil_b", Vector3(0.075, 0.092, 0.110)], ["clair", Vector3(0.42, 0.44, 0.45)], ["sombre", Vector3(0.05, 0.06, 0.07)]]: md.set_shader_parameter(k[0], k[1])
	nd = MultiMeshInstance3D.new(); nd.multimesh = dau; nd.material_override = md; nd.custom_aabb = AABB(Vector3(-6700, -20, -6700), Vector3(13400, 60, 13400)); nd.visible = false; add_child(nd); hors.resize(5)
var sal := Vector3.INF; var salt := 0.0 # tir demandé (arrivée d'un grand prix) : lieu, durée restante
func salve(p: Vector3, d: float) -> void: sal = p; salt = d; tf = 0.0
func maj(dt: float) -> void: _feu(dt); _dauphins(dt)
func _feu(dt: float) -> void:
	var a: Atmos = jeu.main.atmos; var cp: Vector3 = jeu.cam.global_position; var h := a.tod; var ouvert := h > 21.3 and h < 22.6 and a.rain < 0.3; var p: Vector3 = TIRS[0] if TIRS[0].distance_to(cp) < TIRS[1].distance_to(cp) else TIRS[1]; tf -= dt; salt -= dt; if salt > 0.0: ouvert = true; p = sal
	if ouvert and tf < 0.0 and p.distance_to(cp) < 3200.0:
		tf = rng.randf_range(0.25, 0.9) if salt > 0.0 else rng.randf_range(0.45, 1.5) if fmod(h, 0.25) < 0.17 else 3.0 # des bouquets, puis une pause
		for f: Array in fus:
			if f[2] < 5.6: continue
			f[2] = 0.0; f[3] = false; var n: Node3D = f[0]; n.position = p + Vector3(rng.randf_range(-110, 110), 0, rng.randf_range(-70, 70)); var m: ShaderMaterial = f[1]; var c: Color = COUL[rng.randi() % COUL.size()]; var d: Color = COUL[rng.randi() % COUL.size()]
			m.set_shader_parameter("col", Vector3(c.r, c.g, c.b)); m.set_shader_parameter("col2", Vector3(d.r, d.g, d.b)); m.set_shader_parameter("genre", float([0, 0, 1, 1, 2][rng.randi() % 5])); m.set_shader_parameter("haut", rng.randf_range(120.0, 215.0)); m.set_shader_parameter("force", rng.randf_range(38.0, 68.0)); break
	for f: Array in fus:
		var v: bool = f[2] < 5.6; (f[0] as Node3D).visible = v; if not v: continue
		f[2] += dt; (f[1] as ShaderMaterial).set_shader_parameter("age", f[2])
		var d := (f[0] as Node3D).position.distance_to(cp); if not f[3] and f[2] > 1.6 + minf(d / 340.0, 3.2): f[3] = true; if Sons.I and d < 2200.0: Sons.I.jouer("feu", 0.75 * pow(1.0 - d / 2200.0, 1.6), Vector3.INF, rng.randf_range(0.85, 1.15))
func _dauphins(dt: float) -> void:
	var a: Atmos = jeu.main.atmos; var cp: Vector3 = jeu.cam.global_position; td -= dt; dt_ += dt
	if td < 0.0:
		td = 2.0; if dc != Vector3.INF and dc.distance_to(cp) > 420.0: dc = Vector3.INF
		if dc == Vector3.INF and a.nightf < 0.4 and cp.y < 160.0:
			for i in 14:
				var an := rng.randf() * TAU; var r := rng.randf_range(65.0, 170.0); var q := Vector3(cp.x + cos(an) * r, 0, cp.z + sin(an) * r); if absf(q.x) > 6050.0 or absf(q.z) > 6050.0 or World.in_lake(q.x, q.z): continue
				var ok := true; for k in 8: var w := q + Vector3(cos(k * TAU / 8.0), 0, sin(k * TAU / 8.0)) * 46.0; if World.height(w.x, w.z) > -4.0: ok = false
				if ok: dc = q; break
	nd.visible = dc != Vector3.INF; if not nd.visible: return
	var n := 0
	for i in 5: # en rond, chacun saute à son tour ; sous l'eau entre deux sauts
		var P := 6.5 + i * 0.9; var u := fmod(dt_ + i * 1.7, P); var w := -(dt_ * 0.20 + i * 0.17); var R := 24.0 + 2.6 * (i % 3); var c := dc + Vector3(cos(w) * R, 0, sin(w) * R); var T := 1.55; var y := -1.6; var vy := 0.0
		if u < T: var x := u / T; y = -0.7 + 12.5 * x * (1.0 - x); vy = 12.5 * (1.0 - 2.0 * x) / T
		var y0 := World.vague(c.x, c.z); var s := u < T and y > -0.55
		if s != (hors[i] == 1): hors[i] = 1 if s else 0; jeu.effets.eclabousse(Vector3(c.x, y0 + 0.1, c.z), 1.5)
		if not s: continue
		var f := Vector3(sin(w), 0, -cos(w)) * 5.2 + Vector3.UP * vy; dau.set_instance_transform(n, Transform3D(Basis.looking_at(f.normalized(), Vector3.UP).scaled(Vector3.ONE * (1.25 - 0.07 * i)), Vector3(c.x, y0 + y, c.z))); dau.set_instance_custom_data(n, Color(0, 0, 0, i * 0.19)); n += 1
	dau.visible_instance_count = n
