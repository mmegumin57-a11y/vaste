extends Node3D ## Vie du Val des Pétales : le Grand Cerisier, les pétales au vent, les carpes géantes qui bondissent, les barques à lanterne.
const C := Vector3(-1250, 26, -4440) # centre de la vallée (même ellipse que val_rose dans world.gdshaderinc)
var vent: GPUParticles3D
var carpes := [] # [centre, rayons, vitesse, phase, gerbe]
var barques := [] # [nœud, centre, rayons, vitesse, phase]
var arbre: MeshInstance3D
static func air(p: Vector3) -> float: return smoothstep(1.42, 1.12, Vector2((p.x - C.x) / 1150.0, (p.z - C.z) / 640.0).length()) * smoothstep(760.0, 430.0, p.y) ## part de la lumière bleue de la vallée : 1 au bord du lac, 0 derrière les crêtes
static func rose(p: Vector3) -> float: return smoothstep(1.06, 0.92, Vector2((p.x - C.x) / 1150.0, (p.z - C.z) / 640.0).length())
func setup(J: Dictionary, vi: Vivant, poisson: Mesh, mp: Material) -> void:
	if not J.has("cerisier"): return
	_pleureurs(J.get("pleureurs", [])); _nappes(); _nenuphars(J.get("nenuphars", []))
	var q: Array = J.cerisier; var sh := Shader.new(); sh.code = "#define ROSE\n" + (load("res://shaders/soleil.gdshader") as Shader).code; var m := ShaderMaterial.new(); m.shader = sh; m.set_shader_parameter("leaf_a", Donnees.tex("res://assets/textures/soleil_a.png")); m.set_shader_parameter("bark_a", Donnees.tex("res://assets/textures/bark_a.png")); m.set_shader_parameter("bark_n", Donnees.tex("res://assets/textures/bark_n.png"))
	arbre = MeshInstance3D.new(); arbre.mesh = Vmsh.load_mesh("soleil"); arbre.material_override = m; arbre.transform = Transform3D(Basis(Vector3.UP, 0.7).scaled(Vector3(q[3] * 1.24, q[3] * 0.72, q[3] * 1.24)), Vector3(q[0], q[1], q[2])); arbre.visibility_range_end = 4200.0; add_child(arbre)
	_petales(Vector3(q[0], q[1] + 44.0, q[2]), Vector3(58, 10, 58), 700 if World.hq else 170, AABB(Vector3(-110, -60, -110), Vector3(220, 90, 220)), 900.0)
	vent = _petales(C, Vector3(46, 13, 46), 520 if World.hq else 130, AABB(Vector3(-80, -40, -80), Vector3(160, 80, 160)), 0.0); vent.emitting = false
	var i := 0
	for k: Array in [[Vector3(-1330, 21.6, -4440), Vector2(120, 96), 5.2, 0.0, 8.5], [Vector3(-1330, 21.2, -4450), Vector2(170, 130), 4.6, 160.0, 7.0], [Vector3(-880, 21.4, -4500), Vector2(110, 74), 4.8, 70.0, 7.5], [Vector3(-1180, 21.4, -4640), Vector2(130, 56), 5.0, 210.0, 7.0], [Vector3(-1780, 21.8, -4390), Vector2(120, 50), 4.4, 120.0, 6.5]]:
		var cm := ShaderMaterial.new(); cm.shader = load("res://shaders/carpe.gdshader"); cm.set_shader_parameter("zone", Vector4(k[0].x, k[0].y, k[0].z, k[1].x)); cm.set_shader_parameter("forme", Vector4(k[1].y, k[2], k[3], k[4])); cm.set_shader_parameter("tache", [Vector3(0.78, 0.16, 0.035), Vector3(0.70, 0.045, 0.030), Vector3(0.82, 0.36, 0.04), Vector3(0.78, 0.12, 0.04), Vector3(0.55, 0.05, 0.05)][i]); cm.set_shader_parameter("fond_c", [Vector3(0.80, 0.76, 0.68), Vector3(0.84, 0.82, 0.78), Vector3(0.74, 0.62, 0.40), Vector3(0.80, 0.78, 0.74), Vector3(0.62, 0.62, 0.62)][i])
		var mi := MeshInstance3D.new(); mi.mesh = Bati.part("carpe"); mi.material_override = cm; mi.custom_aabb = AABB(Vector3(k[0].x - k[1].x - 14.0, 8.0, k[0].z - k[1].y - 14.0), Vector3(k[1].x * 2.0 + 28.0, 34.0, k[1].y * 2.0 + 28.0)); mi.visibility_range_end = 1500.0; mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(mi); carpes.append([k[0], k[1], k[2], k[3], _gerbe()]); i += 1
	for b: Array in [[Vector3(-1150, 26, -4560), Vector2(120, 60), 0.9, 0.0], [Vector3(-760, 26, -4560), Vector2(90, 60), 0.7, 2.0], [Vector3(-1880, 26, -4330), Vector2(130, 50), 0.8, 4.0], [Vector3(-1460, 26, -4180 - 40), Vector2(90, 34), 0.7, 1.0]]:
		var n: MeshInstance3D = vi.v3._part("barque", 900.0); barques.append([n, b[0], b[1], b[2], b[3]])
	var r := RandomNumberGenerator.new(); r.seed = 77
	for p: Vector3 in [Vector3(-1330, 24.4, -4768), Vector3(-1290, 24.2, -4752), Vector3(-1385, 24.3, -4750), Vector3(-1010, 24.4, -4425), Vector3(-560, 24.6, -4425), Vector3(-1270, 24.4, -4080)]: vi._groupe(poisson, mp, [p, 26 if World.hq else 12, 7.0, 0.20, 0.95, [Color(0.95, 0.34, 0.06), Color(0.96, 0.92, 0.84), Color(0.92, 0.16, 0.06)][r.randi() % 3]], r, 140.0)
var PL: Array[Transform3D] = [] # cerisiers pleureurs
var PK := PackedInt32Array()
var PM: Array[MultiMesh] = [] # a, b, c : de près puis de loin
var PN: Array[MultiMeshInstance3D] = []
var _pc := Vector3(1e9, 0, 0); var _pd := Vector3.ZERO
func _pleureurs(L: Array) -> void:
	if L.is_empty(): return
	for q: Array in L: PL.append(Transform3D(Basis(Vector3.UP, q[4]).scaled(Vector3.ONE * float(q[3])), Vector3(q[0], q[1], q[2]))); PK.append(int(q[5]))
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/pleureur.gdshader"); for t: String in ["bark_a", "bark_n"]: m.set_shader_parameter(t, Donnees.tex("res://assets/textures/%s.png" % t))
	m.set_shader_parameter("leaf_a", Donnees.tex("res://assets/textures/pleureur_a.png")); m.set_shader_parameter("leaf_n", Donnees.tex("res://assets/textures/pleureur_n.png"))
	for k in 6:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = Vmsh.surface("pleureur", "abc"[k / 2] + str(k % 2)); mm.instance_count = L.size(); mm.visible_instance_count = 0; PM.append(mm)
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = m; mi.custom_aabb = AABB(Vector3(C.x - 1300, 0, C.z - 900), Vector3(2600, 420, 1800)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if World.hq or k % 2 == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); PN.append(mi)
func _trier(c: Vector3, d: Vector3) -> void: ## chaque arbre va dans le modèle détaillé ou dans le modèle léger, selon la distance ; sur téléphone, ceux de derrière ne sont pas dessinés
	_pc = c; _pd = d; var n := [0, 0, 0, 0, 0, 0]; var pres := 210.0 if World.hq else 85.0
	for i in PL.size():
		var v := PL[i].origin + Vector3.UP * 12.0 - c; var l := v.length(); if not World.hq and l > 60.0 and v.dot(d) < l * 0.25: continue
		var k := PK[i] * 2 + (0 if l < pres else 1); PM[k].set_instance_transform(n[k], PL[i]); n[k] += 1
	for k in 6: PM[k].visible_instance_count = n[k]; PN[k].visible = n[k] > 0
func _nappes() -> void: ## bancs de nuages bas : autour des aiguilles, devant les falaises, au ras du lac
	var L := [[-1330, 268, -5120, 760, 58, .95], [-1180, 300, -5230, 620, 44, .8], [-1500, 246, -5080, 520, 40, .75], [-2080, 178, -4700, 900, 90, .9], [-2200, 262, -4380, 760, 70, .7], [-420, 190, -4900, 900, 84, .85], [-300, 270, -4600, 700, 60, .6], [-1750, 120, -4960, 640, 54, .7], [-880, 128, -5010, 620, 50, .7], [-1330, 40, -4690, 620, 17, .55], [-900, 38, -4640, 560, 15, .5], [-1780, 38, -4560, 640, 16, .55], [-1330, 36, -4240, 700, 13, .45], [-620, 37, -4560, 460, 13, .45], [-1330, 190, -5160, 420, 30, .5], [-1000, 214, -3900, 700, 60, .5]]
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; var q := QuadMesh.new(); q.size = Vector2.ONE; mm.mesh = q; mm.instance_count = L.size()
	for i in L.size(): var a: Array = L[i]; mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(a[3], a[4], 1)), Vector3(a[0], a[1], a[2]))); mm.set_instance_custom_data(i, Color(fmod(i * 0.377, 1.0), a[5], fmod(i * 0.619, 1.0)))
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/nappe.gdshader"); m.render_priority = 60; nap = MultiMeshInstance3D.new(); nap.multimesh = mm; nap.material_override = m; nap.custom_aabb = AABB(Vector3(C.x - 1700, 0, C.z - 1200), Vector3(3400, 420, 2400)); nap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(nap)
var nap: MultiMeshInstance3D
func _nenuphars(L: Array) -> void: ## feuilles de nénuphar et fleurs, en tapis près des rives : [x, z, rayon, nombre]
	if L.is_empty(): return
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_normal(Vector3.UP)
	for k in 9: # disque entaillé, un peu relevé au bord
		var a := 0.25 + k * (TAU - 0.5) / 9.0; var b := a + (TAU - 0.5) / 9.0; for p: Vector3 in [Vector3.ZERO, Vector3(cos(b), 0.05, sin(b)), Vector3(cos(a), 0.05, sin(a))]: st.set_color(Color(0.55, 0.62, 0.40) if p == Vector3.ZERO else Color.WHITE); st.set_normal((Vector3.UP - p * 0.12).normalized()); st.add_vertex(p)
	var r := RandomNumberGenerator.new(); r.seed = 31; var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.albedo_color = Color(0.20, 0.36, 0.15); m.roughness = 0.42; m.cull_mode = BaseMaterial3D.CULL_DISABLED; var me := st.commit()
	for q: Array in L:
		var n := int(q[3] * (1.0 if World.hq else 0.45)); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = me; mm.instance_count = n
		for i in n: var a := r.randf() * TAU; var d: float = q[2] * pow(r.randf(), 0.62); var s := r.randf_range(0.22, 0.62); mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(s, s, s)), Vector3(q[0] + cos(a) * d, 26.035 + r.randf() * 0.012, q[1] + sin(a) * d * 0.7))); mm.set_instance_color(i, Color(r.randf_range(0.75, 1.25), r.randf_range(0.85, 1.15), r.randf_range(0.7, 1.1)))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = m; mi.visibility_range_end = 620.0; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
func _petales(o: Vector3, e: Vector3, n: int, b: AABB, vis: float) -> GPUParticles3D:
	var g := GPUParticles3D.new(); g.amount = n; g.lifetime = 16.0; g.preprocess = 14.0 if vis > 0.0 else 6.0; g.fixed_fps = 30; g.local_coords = false; g.position = o; g.visibility_aabb = b; g.visibility_range_end = vis; var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = e; pm.direction = Vector3(0.9, -0.5, 0.35); pm.spread = 28.0; pm.gravity = Vector3(0.05, -0.16, 0.02); pm.initial_velocity_min = 0.7; pm.initial_velocity_max = 1.9; pm.angle_min = 0.0; pm.angle_max = 360.0; pm.angular_velocity_min = -160.0; pm.angular_velocity_max = 160.0; pm.scale_min = 0.6; pm.scale_max = 1.25
	pm.turbulence_enabled = World.hq; pm.turbulence_noise_strength = 0.7; pm.turbulence_noise_scale = 3.0; g.process_material = pm; var q := QuadMesh.new(); q.size = Vector2(0.085, 0.085) if vis <= 0.0 else Vector2(0.20, 0.20); var m := StandardMaterial3D.new(); m.albedo_color = Color(1.0, 0.80, 0.86); m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.billboard_keep_scale = true; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.roughness = 0.9
	var im := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	for j in 32: for i in 32: var u := (i - 15.5) / 15.5; var v := (j - 15.5) / 15.5; var l := 0.62 * sqrt(maxf(0.0, 1.0 - v * v)) * (1.0 - 0.35 * v) - (0.22 if v > 0.72 and absf(u) < 0.12 else 0.0); im.set_pixel(i, j, Color(1, 1.0 - 0.10 * absf(u), 1.0 - 0.06 * absf(u), 1.0 if absf(u) < l else 0.0))
	im.generate_mipmaps(); m.albedo_texture = ImageTexture.create_from_image(im); q.material = m; g.draw_pass_1 = q; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(g); return g
func _gerbe() -> GPUParticles3D: # l'eau que soulève une carpe
	var g := GPUParticles3D.new(); g.amount = 70 if World.hq else 26; g.lifetime = 1.5; g.local_coords = false; g.emitting = false; g.visibility_aabb = AABB(Vector3(-14, -4, -14), Vector3(28, 20, 28)); var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; pm.emission_sphere_radius = 1.9; pm.direction = Vector3.UP; pm.spread = 38.0; pm.initial_velocity_min = 4.0; pm.initial_velocity_max = 10.0; pm.gravity = Vector3(0, -9.8, 0); pm.scale_min = 0.7; pm.scale_max = 2.0
	var gr := Gradient.new(); gr.set_color(0, Color(1, 1, 1, 0.75)); gr.set_color(1, Color(1, 1, 1, 0.0)); var gt := GradientTexture1D.new(); gt.gradient = gr; pm.color_ramp = gt; g.process_material = pm; var q := QuadMesh.new(); q.size = Vector2(1.5, 1.5); var m := StandardMaterial3D.new(); m.albedo_color = Color(0.92, 0.97, 0.98, 0.7); m.albedo_texture = Vivant._bouffee(); m.vertex_color_use_as_albedo = true; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.billboard_keep_scale = true; q.material = m; g.draw_pass_1 = q; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(g); return g
static func _chem(c: Array, s: float) -> Vector3: # même tracé que carpe.gdshader
	var a: float = s / (c[1].x * 0.5 + c[1].y * 0.5); return c[0] + Vector3(cos(a) * c[1].x, 0, sin(a) * c[1].y)
func update(t: float, c: Vector3) -> void:
	if vent == null: return
	var r := rose(c); vent.emitting = r > 0.3 and c.y > 20.0; if vent.emitting: vent.global_position = c + Vector3(-6, 7, -3)
	var loin := c.distance_to(C) > 3600.0; if nap: nap.visible = not loin
	if not PM.is_empty():
		var cam := get_viewport().get_camera_3d(); var d := -cam.global_basis.z if cam else Vector3.FORWARD
		if loin: _pc = Vector3(1e9, 0, 0); for q: MultiMeshInstance3D in PN: q.visible = false
		elif c.distance_to(_pc) > 6.0 or d.dot(_pd) < 0.97: _trier(c, d)
	if c.distance_to(C) > 1700.0: return
	for k: Array in carpes: # gerbes d'eau à la sortie et au retour du bond
		var s: float = t * k[2] + k[3]; var d := (fposmod(s / 230.0, 1.0) - 0.5) * 230.0; var g: GPUParticles3D = k[4]; var on := absf(absf(d) - 11.0) < 3.2; if on: var p := _chem(k, s); g.global_position = Vector3(p.x, 26.2, p.z)
		if g.emitting != on: g.emitting = on
	for b: Array in barques:
		var l: float = (b[2].x + b[2].y) * 0.5; var a: float = t * b[3] / l + b[4]; var n: Node3D = b[0]; n.position = b[1] + Vector3(cos(a) * b[2].x, 0.04 * sin(t * 0.9 + b[4]), sin(a) * b[2].y); n.rotation = Vector3(0.015 * sin(t * 0.7), atan2(sin(a) * b[2].x, -cos(a) * b[2].y), 0.02 * sin(t * 0.6 + b[4]))
