class_name Vivant extends Node3D
## Tout ce qui bouge dans le décor : éoliennes, manège, ballons, dirigeable, avions, téléphérique, phare, volcan, oiseaux, poissons, feuilles d'or.
var J: Dictionary
var bati: Bati
var rot := [] # [nœud, base, axe, vitesse]
var nac: Array[Node3D] = []
var tele: Array[Node3D] = []
var tp: PackedVector3Array
var ballons := []
var dir: Node3D
var avions: Array[Node3D] = []
var beam: Node3D
var hub := Vector3.ZERO
var roue: Node3D
var soleil: MeshInstance3D
var lave: OmniLight3D
var v3: Node3D
var ab: Node3D
var val: Node3D
var terres: Node3D
var stade: Node3D

func _v(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
func _part(n: String, pos: Vector3, vis := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = Bati.part(n); m.material_override = bati.mat; m.position = pos; m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if vis > 0.0: m.visibility_range_end = vis
	add_child(m); return m
func setup(b: Bati) -> void:
	bati = b; J = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/monuments.json"))
	for t: Array in J.turbines: rot.append([_part("rotor", _v(t), 9000.0), Basis(Vector3.UP, t[3]), Vector3.BACK, -0.95])
	for t: Array in J.moulins: rot.append([_part("ailes", _v(t), 2500.0), Basis(Vector3.UP, t[3]), Vector3.BACK, 0.45])
	for t: Array in J.get("tournants", []): rot.append([_part(t[0], _v(t.slice(1)), 700.0), Basis(Vector3.UP, t[4]).scaled(Vector3.ONE * float(t[6])), Vector3.BACK, t[5]]) # roues à aubes
	for t: Array in J.get("grues", []): rot.append([_part("grue", _v(t), 1600.0), Basis(Vector3.UP, t[3]), Vector3.UP, t[4]]) # grues de chantier
	if J.has("astro"): var a := _v(J.astro); rot.append([_part("astro0", a), Basis(Vector3.RIGHT, 0.42), Vector3.UP, 0.16]); rot.append([_part("astro1", a), Basis(Vector3.BACK, 1.05), Vector3.UP, -0.27])
	hub = _v(J.roue); roue = _part("roue", hub)
	for i in 20: nac.append(_part("nacelle", hub, 2600.0))
	for p: Array in J.tele.p: tp.append(_v(p))
	for i in 14: tele.append(_part("cabine", tp[0], 2600.0))
	var r := RandomNumberGenerator.new(); r.seed = 5
	for i in 11: var c: Vector3 = [Vector3(-420, 265, 150), Vector3(380, 300, 60), Vector3(-60, 330, 1240), Vector3(-900, 240, 620), Vector3(1500, 300, 480), Vector3(2350, 290, 760), Vector3(2700, 320, 300), Vector3(300, 640, -1500), Vector3(1250, 620, -1650), Vector3(-1500, 200, -250), Vector3(1700, 230, 2650)][i]; ballons.append([_part("ballon%d" % (i % 4), c), c, r.randf() * 6.28])
	dir = _part("dirigeable", Vector3(430, 400, 2350)); dir.scale = Vector3.ONE * 1.15
	for i in 3: avions.append(_part("avion", Vector3(0, 900, 0)))
	var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/soleil.gdshader"); sm.set_shader_parameter("leaf_a", Donnees.tex("res://assets/textures/soleil_a.png")); sm.set_shader_parameter("bark_a", Donnees.tex("res://assets/textures/bark_a.png")); sm.set_shader_parameter("bark_n", Donnees.tex("res://assets/textures/bark_n.png")); soleil = MeshInstance3D.new(); soleil.mesh = Vmsh.load_mesh("soleil"); soleil.material_override = sm; soleil.position = _v(J.soleil); soleil.extra_cull_margin = 20.0; add_child(soleil)
	v3 = preload("res://scripts/vivant_v3.gd").new(); add_child(v3); v3.setup(b, J); ab = preload("res://scripts/abysse.gd").new(); add_child(ab); val = preload("res://scripts/val.gd").new(); add_child(val); terres = preload("res://scripts/terres.gd").new(); add_child(terres); stade = preload("res://scripts/stade.gd").new(); add_child(stade)
	_tribune(); _phare(); _volcan(); _faune(); _feuilles()
func _tribune() -> void: ## spectateurs du circuit, par travées de 22 m
	var A: Array = J.get("tribune", []); var g := {}; var rd := RandomNumberGenerator.new(); rd.seed = 9
	for i in range(0, A.size(), 3):
		var p := Vector3(A[i], A[i + 1], A[i + 2]) * 0.01; var k := floori(p.x / 22.0); if not g.has(k): g[k] = []
		(g[k] as Array).append([Transform3D(Basis(Vector3.UP, PI + rd.randf_range(-0.3, 0.3)).scaled(Vector3.ONE * rd.randf_range(0.93, 1.05)), p), -1])
	for k: int in g: add_child(Cartes.neuf(g[k], k + 40, 0.30))
func _phare() -> void:
	beam = Node3D.new(); beam.position = _v(J.phare); add_child(beam); var m := ShaderMaterial.new(); m.shader = load("res://shaders/faisceau.gdshader")
	for s in 2:
		var c := CylinderMesh.new(); c.top_radius = 26.0; c.bottom_radius = 0.6; c.height = 520.0; c.radial_segments = 24; c.rings = 1; c.cap_top = false; c.cap_bottom = false; var st := SurfaceTool.new(); st.create_from(c, 0); var mi := MeshInstance3D.new(); mi.mesh = c; mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.transform = Transform3D(Basis(Vector3.BACK, PI * 0.5 if s == 0 else -PI * 0.5), Vector3(-260 if s == 0 else 260, 0, 0)); beam.add_child(mi)
var vap: Array = [] # téléphone : matières des fumées, sans éclairage, donc assombries la nuit
func _fumee(p: Vector3, col: Color, sz: float, h: float, n: int, life: float) -> GPUParticles3D:
	var g := GPUParticles3D.new(); g.amount = n if World.hq else n / 2; g.lifetime = life; g.preprocess = life; g.position = p; g.visibility_aabb = AABB(Vector3(-h, -20, -h), Vector3(h * 2.0, h * 1.6, h * 2.0)); g.fixed_fps = 20
	var pm := ParticleProcessMaterial.new(); pm.direction = Vector3(0.25, 1, 0.1); pm.spread = 14.0; pm.gravity = Vector3(1.2, 0.0, 0.5); pm.initial_velocity_min = h / life * 0.8; pm.initial_velocity_max = h / life * 1.25; pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; pm.emission_sphere_radius = sz * 0.6; pm.scale_min = 0.7; pm.scale_max = 1.3; pm.angle_min = -180; pm.angle_max = 180; pm.angular_velocity_min = -5; pm.angular_velocity_max = 5
	var cv := Curve.new(); cv.add_point(Vector2(0, 0.35)); cv.add_point(Vector2(1, 1)); var ct := CurveTexture.new(); ct.curve = cv; pm.scale_curve = ct; var gr := Gradient.new(); gr.set_color(0, Color(col, 0.0)); gr.set_color(1, Color(col, 0.0)); gr.add_point(0.12, Color(col, col.a)); gr.add_point(0.6, Color(col, col.a * 0.55)); var gt := GradientTexture1D.new(); gt.gradient = gr; pm.color_ramp = gt; g.process_material = pm
	var q := QuadMesh.new(); q.size = Vector2.ONE * sz * 3.2; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX if World.hq else BaseMaterial3D.SHADING_MODE_UNSHADED; m.vertex_color_use_as_albedo = true; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.albedo_texture = _bouffee(); m.disable_receive_shadows = true; q.material = m; g.draw_pass_1 = q; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(g); if not World.hq: vap.append([m])
	return g
static var _bf: ImageTexture
static func _bouffee() -> ImageTexture:
	if _bf: return _bf
	var N := 128; var im := Image.create_empty(N, N, true, Image.FORMAT_RGBA8); var n := FastNoiseLite.new(); n.frequency = 0.022; n.fractal_octaves = 5
	for j in N: for i in N: var d := Vector2(i - 63.5, j - 63.5).length() / 64.0; var v := clampf(1.15 - d * 1.35 + n.get_noise_2d(i, j) * 0.95, 0.0, 1.0); im.set_pixel(i, j, Color(1, 1, 1, v * v * (3.0 - 2.0 * v) * clampf((1.0 - d) * 4.0, 0.0, 1.0)))
	im.generate_mipmaps(); _bf = ImageTexture.create_from_image(im); return _bf
func _volcan() -> void:
	var p := Vector3(J.lave[0], J.lave[1], J.lave[2]); lave = OmniLight3D.new(); lave.position = p + Vector3(0, 46, 0); lave.omni_range = 330.0; lave.light_color = Color(1.0, 0.30, 0.06); lave.light_energy = 30.0; lave.omni_attenuation = 1.1; lave.shadow_enabled = false; add_child(lave)
	_fumee(p + Vector3(0, 60, 0), Color(0.20, 0.17, 0.17, 0.42), 70.0, 700.0, 70, 46.0)
	for v: Array in J.vapeur: _fumee(Vector3(v[0], maxf(v[1], 0.5), v[2]), Color(0.92, 0.94, 0.97, 0.36), 13.0, 95.0, 34, 13.0)
func _faune() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 11
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES) # oiseau : corps + ailes
	for t: Array in [[Vector3(0, 0, 0.55), Vector3(-0.09, 0.03, 0), Vector3(0.09, 0.03, 0)], [Vector3(-0.09, 0.03, 0), Vector3(0, 0, -0.55), Vector3(0.09, 0.03, 0)], [Vector3(-0.05, 0.03, 0.16), Vector3(-0.62, 0.03, 0.10), Vector3(-0.05, 0.03, -0.16)], [Vector3(-0.62, 0.03, 0.10), Vector3(-1.15, 0.03, -0.14), Vector3(-0.05, 0.03, -0.16)], [Vector3(0.05, 0.03, 0.16), Vector3(0.05, 0.03, -0.16), Vector3(0.62, 0.03, 0.10)], [Vector3(0.62, 0.03, 0.10), Vector3(0.05, 0.03, -0.16), Vector3(1.15, 0.03, -0.14)]]:
		for v: Vector3 in t: st.set_normal(Vector3.UP); st.add_vertex(v)
	var bm := st.commit(); var B := [] # [centre, nombre, rayon, vitesse, taille, couleur]
	for i in 20: B.append([[Vector3(-250, 34, 2900), Vector3(700, 40, 3300), Vector3(1100, 30, 3500), Vector3(2450, 36, 2720), Vector3(2900, 45, 2500), Vector3(3300, 60, 2850), Vector3(1700, 30, 2500), Vector3(-1900, 60, -500), Vector3(-1400, 55, -250), Vector3(-500, 90, 300), Vector3(200, 160, 100), Vector3(700, 90, 700), Vector3(-1900, 150, 2100), Vector3(-2300, 130, 2500), Vector3(400, 520, -1700), Vector3(900, 700, -2050), Vector3(1200, 520, -1300), Vector3(-900, 780, -2300), Vector3(2600, 160, 400), Vector3(430, 260, 2350)][i], 16 if i != 15 else 40, 34.0 if i != 15 else 90.0, 0.16, 1.0 if i != 18 else 2.2, Color(0.93, 0.93, 0.92) if i < 7 else Color(0.16, 0.15, 0.15) if i < 18 else Color(0.10, 0.07, 0.05)])
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/vol.gdshader")
	for b: Array in B: _groupe(bm, m, b, r)
	var sf := SurfaceTool.new(); sf.begin(Mesh.PRIMITIVE_TRIANGLES); var rr := [0.02, 0.13, 0.17, 0.12, 0.03]; var zz := [0.5, 0.28, 0.05, -0.22, -0.42] # poisson
	for k in 4:
		for s in 6:
			var a0 := s * TAU / 6.0; var a1 := (s + 1) * TAU / 6.0
			for w: Array in [[k, a0], [k, a1], [k + 1, a1], [k, a0], [k + 1, a1], [k + 1, a0]]: var v := Vector3(cos(w[1]) * rr[w[0]] * 0.45, sin(w[1]) * rr[w[0]], zz[w[0]]); sf.set_normal(Vector3(v.x, v.y, 0).normalized()); sf.add_vertex(v)
	for v: Vector3 in [Vector3(0, 0, -0.40), Vector3(0, 0.20, -0.66), Vector3(0, 0, -0.56), Vector3(0, 0, -0.40), Vector3(0, 0, -0.56), Vector3(0, -0.20, -0.66)]: sf.set_normal(Vector3.RIGHT); sf.add_vertex(v)
	var fm := sf.commit(); var mf := ShaderMaterial.new(); mf.shader = load("res://shaders/vol.gdshader"); mf.set_shader_parameter("poisson", 1.0); var fc := [Color(0.95, 0.62, 0.10), Color(0.20, 0.45, 0.85), Color(0.90, 0.88, 0.80), Color(0.85, 0.20, 0.22), Color(0.95, 0.85, 0.20)]
	for i in (150 if World.hq else 56):
		var sx: Array = [J.epave, J.cite, [2874, 0, 3228]][i % 3]; var pres := i < 45; var x := r.randf_range(2380, 3380) if not pres else float(sx[0]) + r.randf_range(-70, 70); var z := r.randf_range(2620, 3450) if not pres else float(sx[2]) + r.randf_range(-70, 70); var h := World.height(x, z)
		if h > -3.0 or h < -16.0: continue
		var gros := i % 13 == 5; _groupe(fm, mf, [Vector3(x, lerpf(h + 0.9, -1.4, r.randf()), z), 3 if gros else (44 if i % 4 == 0 else 22), r.randf_range(9.0, 15.0) if gros else r.randf_range(2.0, 6.5), 0.12 if gros else r.randf_range(0.22, 0.5), r.randf_range(2.0, 3.1) if gros else r.randf_range(0.22, 0.75), Color(0.13, 0.17, 0.20) if gros else fc[i % 5]], r, 95.0)
	ab.setup(J, self, fm, mf); val.setup(J, self, fm, mf); terres.setup(J, self); stade.setup(J)
func _groupe(mesh: Mesh, m: Material, b: Array, r: RandomNumberGenerator, vis := 1300.0) -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.use_colors = true; mm.mesh = mesh; mm.instance_count = b[1]; var sg := 1.0 if r.randf() < 0.5 else -1.0
	for i: int in b[1]: mm.set_instance_transform(i, Transform3D(Basis(), Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1)) * Vector3(b[2] * 0.35, b[2] * 0.22, b[2] * 0.35))); mm.set_instance_custom_data(i, Color(b[2] * r.randf_range(0.55, 1.2), r.randf(), b[3] * r.randf_range(0.8, 1.2) * sg, b[4] * r.randf_range(0.8, 1.2))); mm.set_instance_color(i, b[5])
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = m; mi.position = b[0]; mi.custom_aabb = AABB(Vector3.ONE * -b[2] * 1.8, Vector3.ONE * b[2] * 3.6); mi.visibility_range_end = vis; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
func _feuilles() -> void: # pluie de feuilles d'or autour de l'arbre
	var g := GPUParticles3D.new(); g.amount = 1600 if World.hq else 320; g.lifetime = 30.0; g.preprocess = 30.0; g.fixed_fps = 30; g.position = _v(J.soleil) + Vector3(0, 175, 0); g.visibility_aabb = AABB(Vector3(-420, -210, -420), Vector3(840, 260, 840)); var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = Vector3(330, 6, 330); pm.direction = Vector3(0.3, -1, 0.1); pm.spread = 20.0; pm.gravity = Vector3(0.05, -0.12, 0.0); pm.initial_velocity_min = 3.0; pm.initial_velocity_max = 5.0; pm.turbulence_enabled = World.hq; pm.turbulence_noise_strength = 1.4; pm.turbulence_noise_scale = 6.0; pm.angle_min = -180; pm.angle_max = 180; pm.angular_velocity_min = -90; pm.angular_velocity_max = 90; pm.scale_min = 0.7; pm.scale_max = 1.6; g.process_material = pm
	var q := QuadMesh.new(); q.size = Vector2(0.55, 0.55); var m := StandardMaterial3D.new(); m.albedo_color = Color(1.0, 0.72, 0.22); m.emission_enabled = true; m.emission = Color(1.0, 0.55, 0.12); m.emission_energy_multiplier = 0.55; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; var im := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	for j in 32: for i in 32: var u := (i - 15.5) / 15.5; var v := (j - 15.5) / 15.5; im.set_pixel(i, j, Color(1, 1, 1, 1.0 if absf(u) < 0.62 * sqrt(maxf(0.0, 1.0 - v * v)) * (1.0 - 0.35 * v) else 0.0))
	im.generate_mipmaps(); m.albedo_texture = ImageTexture.create_from_image(im); q.material = m; g.draw_pass_1 = q; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(g)
func _sur(d: float) -> Vector3: # point du câble à la fraction d
	var f := clampf(d, 0.0, 0.9999) * (tp.size() - 1); var i := int(f); return tp[i].lerp(tp[i + 1], f - i)
func update(t: float, night: float) -> void:
	for v: Array in vap: var k := lerpf(1.0, 0.09, night); (v[0] as StandardMaterial3D).albedo_color = Color(k, k, k * 1.08)
	var cam := get_viewport().get_camera_3d()
	if cam: v3.update(t, cam.global_position); ab.update(cam.global_position); val.update(t, cam.global_position); terres.update(t, cam.global_position)
	for r: Array in rot: r[0].basis = r[1] * Basis(r[2], fmod(t * r[3], TAU))
	var a := t * 0.045; roue.basis = Basis(Vector3.RIGHT, a)
	for i in nac.size(): var q := a + i * TAU / 20.0; nac[i].position = hub + Vector3(0, cos(q) * 35.0, sin(q) * 35.0)
	var n := tele.size(); var ax := (tp[tp.size() - 1] - tp[0]); ax.y = 0.0; ax = ax.normalized(); var side := Vector3(-ax.z, 0, ax.x) * float(J.tele.w)
	for i in n: var u := fmod(t * 0.0045 + float(i) / n, 1.0) * 2.0; var s := 1.0 if u < 1.0 else -1.0; tele[i].position = _sur(u if u < 1.0 else 2.0 - u) + side * s; tele[i].basis = Basis(Vector3.UP, atan2(-ax.z, ax.x)) * Basis(Vector3.RIGHT, 0.03 * sin(t * 0.8 + i))
	for b: Array in ballons: var w: float = t * 0.012 + b[2]; b[0].position = b[1] + Vector3(cos(w) * 130.0, sin(t * 0.09 + b[2]) * 14.0, sin(w * 1.3) * 110.0); b[0].rotation.y = w * 2.0
	var c := t * 0.0125 + 2.2; dir.position = Vector3(430, 395 + 6.0 * sin(t * 0.1), 2350) + Vector3(cos(c), 0, sin(c)) * 520.0; dir.rotation = Vector3(0, -c - PI * 0.5, 0.0)
	for i in avions.size(): var p := fmod(t * 0.0062 + i * 0.37, 1.0); var an := 0.6 + i * 1.9; var d := Vector3(cos(an), 0, sin(an)); var o := Vector3(-d.z, 0, d.x) * (700.0 * (i - 1)); avions[i].position = d * lerpf(-7200, 7200, p) + o + Vector3(0, 980.0 + 170.0 * i, 0); avions[i].rotation = Vector3(0, -an, 0)
	beam.rotation.y = t * 0.55; beam.visible = night > 0.2; lave.light_energy = (16.0 + 22.0 * night) * (0.92 + 0.08 * sin(t * 2.1) * sin(t * 3.7))
