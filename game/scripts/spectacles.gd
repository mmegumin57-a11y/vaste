class_name Spectacles extends Node3D
## Un moment à regarder par région : étoiles filantes, arc-en-ciel après la pluie, lanternes volantes du Val et des rizières, tourbillons de poussière du désert, gerbes de lave des volcans.
const CONES := [[4660, -3930, 214], [3620, -4600, 138], [4760, -2700, 118]] # volcans des Champs de Cendre : x, z, hauteur
var jeu: Node
var N := {} # nom → nœud ; la matière est dans N[nom].material_override
var F := {} # nom → force actuelle, qui monte et descend en douceur
var lan: MultiMesh; var la: Array = [] # lanternes : [position, vitesse, âge, durée, graine]
var tl := 0.0; var te := 6.0; var ae := 9.0; var pluie := 0.0; var arc := 0.0
var tb: GPUParticles3D; var tbp := Vector3.INF; var tbd := Vector3.ZERO; var tbt := 0.0; var pau := 6.0
var rng := RandomNumberGenerator.new()
func _n(nom: String, mesh: Mesh, genre: int) -> GeometryInstance3D:
	var i := MeshInstance3D.new(); i.mesh = mesh; return _pose(nom, i, genre)
func _pose(nom: String, i: GeometryInstance3D, genre: int) -> GeometryInstance3D:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/spectacle.gdshader"); m.set_shader_parameter("genre", genre); i.material_override = m; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.visible = false; add_child(i); N[nom] = i; F[nom] = 0.0; return i
static func _bande(n: int, f: Callable) -> ArrayMesh: ## ruban de n carreaux : f(u, v) donne le point
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n: for q: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]: var u := float(i + q[0]) / n; st.set_uv(Vector2(u, q[1])); st.set_normal(Vector3.UP); st.add_vertex(f.call(u, float(q[1])))
	return st.commit()
func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; rng.seed = 53; var hq: bool = World.hq
	var ar := _n("arc", _bande(56, func(u: float, v: float) -> Vector3: var a := u * TAU; var r := tan(deg_to_rad(lerpf(40.4, 42.6, v))); return Vector3(cos(a) * r, sin(a) * r, -1.0) * 2600.0), 1); ar.custom_aabb = AABB(Vector3(-3000, -3000, -3000), Vector3(6000, 6000, 6000))
	_n("etoile", _bande(1, func(u: float, v: float) -> Vector3: return Vector3((u - 1.0) * 1500.0, (v - 0.5) * 26.0, 0.0)), 2)
	var b := SurfaceTool.new(); b.begin(Mesh.PRIMITIVE_TRIANGLES) # lanterne de papier : fond étroit et vif, haut large et arrondi
	var R := [[0.17, 0.0, 1.0], [0.25, 0.22, 0.75], [0.27, 0.46, 0.42], [0.20, 0.62, 0.20], [0.0, 0.67, 0.12]]
	for i in 8: for j in 4: for q: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]: var w: Array = R[j + q[1]]; var a: float = (i + q[0]) * TAU / 8.0; b.set_uv(Vector2(0.0, w[2])); b.set_normal(Vector3(cos(a), 0, sin(a))); b.add_vertex(Vector3(cos(a) * w[0], w[1], sin(a) * w[0]))
	lan = MultiMesh.new(); lan.transform_format = MultiMesh.TRANSFORM_3D; lan.use_custom_data = true; lan.mesh = b.commit(); lan.instance_count = 90 if hq else 36; lan.visible_instance_count = 0
	var li := MultiMeshInstance3D.new(); li.multimesh = lan; li.custom_aabb = AABB(Vector3(-6700, -50, -6700), Vector3(13400, 900, 13400)); _pose("lanternes", li, 3); (li.material_override as ShaderMaterial).set_shader_parameter("k", 1.0 if hq else 0.38)
	var qm := QuadMesh.new(); qm.size = Vector2(2, 2)
	for i in CONES.size():
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = qm; mm.instance_count = 150 if hq else 56
		for k in mm.instance_count: mm.set_instance_transform(k, Transform3D()); mm.set_instance_custom_data(k, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
		var g := MultiMeshInstance3D.new(); g.multimesh = mm; g.custom_aabb = AABB(Vector3(-190, -120, -190), Vector3(380, 420, 380)); _pose("lave%d" % i, g, 4); g.position = Vector3(CONES[i][0], World.height(CONES[i][0], CONES[i][1]) + 4.0, CONES[i][1])
	tb = GPUParticles3D.new(); tb.amount = 240 if hq else 80; tb.lifetime = 4.2; tb.local_coords = true; tb.visibility_aabb = AABB(Vector3(-22, -2, -22), Vector3(44, 60, 44)); tb.emitting = false; tb.visible = false; var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING; pm.emission_ring_axis = Vector3.UP; pm.emission_ring_radius = 1.7; pm.emission_ring_inner_radius = 0.8; pm.emission_ring_height = 0.6; pm.direction = Vector3.UP; pm.spread = 7.0; pm.gravity = Vector3.ZERO; pm.initial_velocity_min = 5.0; pm.initial_velocity_max = 9.5; pm.orbit_velocity_min = 0.35; pm.orbit_velocity_max = 0.7; pm.radial_velocity_min = 0.15; pm.radial_velocity_max = 0.6; pm.angle_min = -180.0; pm.angle_max = 180.0; pm.scale_min = 0.6; pm.scale_max = 1.3
	var cv := Curve.new(); cv.max_value = 3.0; cv.add_point(Vector2(0, 0.55)); cv.add_point(Vector2(1, 2.6)); var ct := CurveTexture.new(); ct.curve = cv; pm.scale_curve = ct; var gr := Gradient.new(); var sa := Color(0.62, 0.43, 0.27); gr.set_color(0, Color(sa, 0.0)); gr.set_color(1, Color(sa, 0.0)); gr.add_point(0.10, Color(sa, 0.62)); gr.add_point(0.55, Color(sa, 0.34)); var gt := GradientTexture1D.new(); gt.gradient = gr; pm.color_ramp = gt; tb.process_material = pm
	var q2 := QuadMesh.new(); q2.size = Vector2(3.0, 3.0); var sm := StandardMaterial3D.new(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.vertex_color_use_as_albedo = true; sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; sm.albedo_texture = Vivant._bouffee(); sm.albedo_color = Color(0.92, 0.90, 0.88) if hq else Color(1.45, 1.40, 1.32, 0.7); q2.material = sm; tb.draw_pass_1 = q2; add_child(tb)
func _force(nom: String, but: float, dt: float, v := 0.35) -> bool: ## vrai si l'effet se voit
	F[nom] = move_toward(F[nom], but, dt * v); var i: GeometryInstance3D = N[nom]; i.visible = F[nom] > 0.004; if i.visible: (i.material_override as ShaderMaterial).set_shader_parameter("k", F[nom])
	return i.visible
func maj(dt: float) -> void:
	dt = minf(dt, 0.1); var a: Atmos = jeu.main.atmos; var c: Vector3 = jeu.cam.global_position
	if a.under > 0.5 or World.sous > 0.5 or jeu.foule.dedans: visible = false; return
	visible = true; var me: Meteo = jeu.main.meteo; var clair := clampf(1.3 - a.cover * 1.3, 0.0, 1.0) * (1.0 - a.rain)
	pluie = maxf(pluie - dt / 50.0, a.rain) if a.rain < pluie else a.rain; arc = smoothstep(0.12, 0.45, pluie) * smoothstep(0.02, 0.10, a.sd.y) * smoothstep(0.60, 0.42, a.sd.y) * (1.0 - smoothstep(0.35, 0.8, a.rain)) * (1.0 - a.storm)
	if _force("arc", arc, dt, 0.08): N.arc.global_transform = Transform3D(Basis.looking_at(-a.sd), c)
	_etoile(dt, a, c, clair); _lanternes(dt, a, c); _tourbillon(dt, a, c, me)
	for i in CONES.size(): var g: Node3D = N["lave%d" % i]; var d := g.position.distance_to(c); var ph := fmod(a.time + i * 11.0, 34.0); _force("lave%d" % i, (smoothstep(0.0, 2.0, ph) * smoothstep(17.0, 12.0, ph)) if d < 5200.0 else 0.0, dt, 0.7)
func _etoile(dt: float, a: Atmos, c: Vector3, clair: float) -> void:
	var n: Node3D = N.etoile; te -= dt; ae += dt
	if te < 0.0:
		te = rng.randf_range(7.0, 22.0); if a.nightf > 0.8 and clair > 0.3:
			ae = 0.0; var av: Vector3 = -jeu.cam.global_basis.z; var an := atan2(av.x, av.z) + rng.randf_range(-0.7, 0.7); var h := rng.randf_range(0.30, 0.75); var p := Vector3(sin(an) * cos(h), sin(h), cos(an) * cos(h)) * 9000.0; var t := (Vector3(cos(an), 0, -sin(an)) * (1.0 if rng.randf() < 0.5 else -1.0) + Vector3.DOWN * rng.randf_range(0.25, 0.7)).normalized()
			t = (t - p.normalized() * t.dot(p.normalized())).normalized(); n.set_meta("p", p); n.set_meta("t", t); n.basis = Basis(t, t.cross(p.normalized()).normalized() * -1.0, -p.normalized())
	n.visible = ae < 0.9; if n.visible: n.position = c + (n.get_meta("p") as Vector3) + (n.get_meta("t") as Vector3) * ae * 5200.0; ((n as GeometryInstance3D).material_override as ShaderMaterial).set_shader_parameter("k", clair * smoothstep(0.0, 0.15, ae) * smoothstep(0.9, 0.4, ae))
func _lanternes(dt: float, a: Atmos, c: Vector3) -> void:
	var riz := smoothstep(4000.0, 4300.0, c.z) * a.nightf; var f := maxf(a.val, riz) * (1.0 - a.rain); tl -= dt
	if f > 0.25 and tl < 0.0 and la.size() < lan.instance_count: # elles partent par petits groupes, du bord de l'eau
		tl = rng.randf_range(0.12, 0.45); var an := rng.randf() * TAU; var r := rng.randf_range(22.0, 170.0); var o := Vector3(c.x + cos(an) * r, 0, c.z + sin(an) * r); o.y = maxf(World.height(o.x, o.z), World.water_y(o.x, o.z))
		if absf(o.y - c.y) < 70.0:
			for i in rng.randi_range(1, 3): la.append([o + Vector3(rng.randf_range(-4, 4), 1.4 + i * 0.7, rng.randf_range(-4, 4)), rng.randf_range(0.7, 1.25), 0.0, rng.randf_range(60.0, 100.0), rng.randf()])
	var n := 0; var i := la.size() - 1
	while i >= 0:
		var q: Array = la[i]; q[2] += dt
		if q[2] > q[3] or (q[0] as Vector3).distance_to(c) > 620.0: la.remove_at(i); i -= 1; continue
		var v := Vector3(a.wdir.x, 0, a.wdir.y) * 0.45; v.y = float(q[1]) * smoothstep(0.0, 6.0, q[2]); q[0] += (v + Vector3(sin(q[2] * 0.5 + q[4] * 40.0), 0, cos(q[2] * 0.4 + q[4] * 50.0)) * 0.22) * dt
		if n < lan.instance_count: lan.set_instance_transform(n, Transform3D(Basis(Vector3(1, 0, 0), 0.07 * sin(q[2] * 0.9 + q[4] * 30.0)).rotated(Vector3.UP, q[4] * TAU).scaled(Vector3.ONE * 1.5), q[0])); lan.set_instance_custom_data(n, Color(smoothstep(0.0, 1.5, q[2]) * smoothstep(q[3], float(q[3]) - 8.0, q[2]), 0, 0, q[4])); n += 1
		i -= 1
	lan.visible_instance_count = n; N.lanternes.visible = n > 0
func _tourbillon(dt: float, a: Atmos, c: Vector3, me: Meteo) -> void:
	tbt -= dt
	if tbp == Vector3.INF:
		pau -= dt; tb.visible = tb.visible and tbt > -6.0; if pau > 0.0 or a.nightf > 0.4 or World.biome(c.x, c.z) != 2 or me._pl > 0.4: return
		pau = rng.randf_range(5.0, 14.0); var av: Vector3 = -jeu.cam.global_basis.z; var an := atan2(av.x, av.z) + rng.randf_range(-0.9, 0.9); var r := rng.randf_range(55.0, 170.0); var p := Vector3(c.x + sin(an) * r, 0, c.z + cos(an) * r); p.y = World.height(p.x, p.z)
		if p.y < World.water_y(p.x, p.z) + 0.5 or absf(p.y - c.y) > 40.0: return
		tbp = p; tbt = rng.randf_range(16.0, 30.0); tbd = Vector3(rng.randfn(), 0, rng.randfn()).normalized() * rng.randf_range(2.0, 4.5); tb.position = p; tb.visible = true; tb.emitting = true; tb.restart()
	tbd = tbd.rotated(Vector3.UP, sin(tbt * 0.7) * 0.5 * dt); tbp += tbd * dt; tbp.y = World.height(tbp.x, tbp.z); tb.position = tbp
	if tbt < 0.0 or tbp.distance_to(c) > 320.0: tb.emitting = false; tbp = Vector3.INF; tbt = 0.0
