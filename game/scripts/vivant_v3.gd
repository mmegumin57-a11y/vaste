extends Node3D ## Vie de la V3 : remontées mécaniques, skieurs, ver des sables, libellules d'Arkaïne, bateaux de la marina.
var bati: Bati
var lifts := [] # [MultiMesh, tracé, longueurs cumulées, écart, vitesse, côté]
var pistes := [] # [MultiMesh, tracé, longueurs, largeur, nombre]
var ver: Array[MeshInstance3D] = []
var vc := Vector3.ZERO
var vr := 190.0
var vl := 9.2
var sable: GPUParticles3D
var lib := [] # [nœud, centre, rayon, phase]
var man := []
var wag: Array[MeshInstance3D] = []
var ms := 0.0
var mt := 0.0
var bat := [] # [nœud, position, phase]
func _part(n: String, vis := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = Bati.part(n); m.material_override = bati.mat; m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; m.visibility_range_end = vis; add_child(m); return m
func _multi(n: String, nb: int, box: AABB, coul := false) -> MultiMesh:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = coul; mm.mesh = Bati.part(n); mm.instance_count = nb; mm.custom_aabb = box
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = bati.mat; mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if World.hq else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); return mm
static func _ligne(a: Array) -> Array: # [points, longueurs cumulées, boîte]
	var p := PackedVector3Array(); var l := PackedFloat32Array(); var b := AABB(Vector3(a[0][0], a[0][1], a[0][2]), Vector3.ZERO)
	for q: Array in a: var v := Vector3(q[0], q[1], q[2]); l.append(0.0 if p.is_empty() else l[-1] + v.distance_to(p[-1])); p.append(v); b = b.expand(v)
	return [p, l, b.grow(25.0)]
static func _sur(p: PackedVector3Array, l: PackedFloat32Array, d: float) -> Array: # [point, direction]
	var i := clampi(l.bsearch(d) - 1, 0, p.size() - 2); return [p[i].lerp(p[i + 1], clampf((d - l[i]) / maxf(l[i + 1] - l[i], 0.001), 0.0, 1.0)), (p[i + 1] - p[i]).normalized()]
func setup(b: Bati, J: Dictionary) -> void:
	bati = b; var r := RandomNumberGenerator.new(); r.seed = 41
	for k: Dictionary in J.get("remontees", []): var q := _ligne(k.p); var n := int(k.n) if World.hq else int(k.n * 0.6); lifts.append([_multi(k.m, n, q[2]), q[0], q[1], k.w, k.v, k.m == "cabine"])
	var P: Dictionary = J.get("pistes", {})
	for k: String in P:
		var q := _ligne(P[k].p); var n := 26 if World.hq else 10; var mm := _multi("skieur", n, q[2], true); pistes.append([mm, q[0], q[1], float(P[k].l), n])
		for i in n: mm.set_instance_color(i, [Color(0.9, 0.16, 0.12), Color(0.1, 0.36, 0.8), Color(0.98, 0.72, 0.1), Color(0.95, 0.95, 0.97), Color(0.1, 0.6, 0.42), Color(0.5, 0.18, 0.6), Color(1.0, 0.42, 0.1)][r.randi() % 7])
	if J.has("ver"):
		vc = Vector3(J.ver.c[0], 0, J.ver.c[2]); vr = J.ver.r; vl = J.ver.l
		for i in int(J.ver.n): ver.append(_part("ver0" if i == 0 else "ver1", 3000.0))
		sable = GPUParticles3D.new(); sable.amount = 90 if World.hq else 36; sable.lifetime = 3.2; sable.local_coords = false; sable.visibility_aabb = AABB(Vector3(-60, -30, -60), Vector3(120, 80, 120)); var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; pm.emission_sphere_radius = 11.0; pm.direction = Vector3.UP; pm.spread = 55.0; pm.initial_velocity_min = 5.0; pm.initial_velocity_max = 13.0; pm.gravity = Vector3(0, -5.0, 0); pm.scale_min = 7.0; pm.scale_max = 16.0
		var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, 0.0)); g.add_point(0.15, Color(1, 1, 1, 0.42)); g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0.0)); var gt := GradientTexture1D.new(); gt.gradient = g; pm.color_ramp = gt; sable.process_material = pm; var qm := QuadMesh.new(); var sm := StandardMaterial3D.new(); sm.albedo_color = Color(0.80, 0.62, 0.42); sm.albedo_texture = Vivant._bouffee(); sm.vertex_color_use_as_albedo = true; sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; sm.billboard_keep_scale = true; qm.material = sm; sable.draw_pass_1 = qm; sable.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(sable)
	if J.has("libellules"): for i in 3: lib.append([_part("orni", 2600.0), Vector3(J.libellules[0], J.libellules[1] + 26.0 * i, J.libellules[2]), 260.0 + 90.0 * i, i * 2.1])
	for p: Array in J.get("fumees", []): get_parent()._fumee(Vector3(p[0], p[1], p[2]), Color(0.95, 0.96, 0.98, 0.34), 6.0, 90.0, 26, 12.0)
	if J.has("manege"):
		man = _ligne(J.manege)
		for i in 6: wag.append(_part("wagon", 900.0))
	var g3 := {}
	for q: Array in J.get("tribunes", []): # spectateurs du grand prix, par travées de 28 m ; un sur deux sur téléphone
		if not World.hq and r.randf() < 0.5: continue
		var k := Vector2i(floori(q[0] / 28.0), floori(q[2] / 28.0))
		if not g3.has(k): g3[k] = []
		(g3[k] as Array).append([Transform3D(Basis(Vector3.UP, float(q[3]) + r.randf_range(-0.3, 0.3)).scaled(Vector3.ONE * r.randf_range(0.93, 1.05)), Vector3(q[0], q[1], q[2])), -1])
	var kk := 0
	for k: Vector2i in g3: kk += 1; add_child(Cartes.neuf(g3[k], kk + 90, 0.30))
	for q: Array in J.get("voiliers", []): var n := _part("voilier%d" % int(q[4]), 1800.0); n.position = Vector3(q[0], q[1], q[2]); bat.append([n, n.position, float(q[3])])
func update(t: float, c: Vector3) -> void:
	for l: Array in lifts:
		var p: PackedVector3Array = l[1]; if c.distance_to(p[p.size() >> 1]) > 2600.0: continue
		var mm: MultiMesh = l[0]; var L: float = l[2][-1]; var n := mm.instance_count
		for i in n: var d := fmod(t * l[4] + 2.0 * L * i / n, 2.0 * L); var va := d < L; var s := _sur(p, l[2], d if va else 2.0 * L - d); var x: Vector3 = Vector3(s[1].x, 0, s[1].z).normalized() * (1.0 if va else -1.0); var z := Vector3(-x.z, 0, x.x); mm.set_instance_transform(i, Transform3D(Basis(-z, Vector3.UP, x) if not l[5] else Basis(x, Vector3.UP, z), s[0] + z * float(l[3])))
	for l: Array in pistes:
		var p: PackedVector3Array = l[1]; if c.distance_to(p[p.size() >> 1]) > 1100.0: continue
		var mm: MultiMesh = l[0]; var L: float = l[2][-1]
		for i in int(l[4]):
			var v := 8.0 + 5.0 * fposmod(i * 0.618, 1.0); var d := fmod(t * v + L * fposmod(i * 0.377, 1.0), L); var s := _sur(p, l[2], d); var x: Vector3 = Vector3(s[1].x, 0, s[1].z).normalized(); var z := Vector3(-x.z, 0, x.x); var w: float = l[3] * 0.5 - 4.0; var ph := d * (0.10 + 0.05 * fposmod(i * 0.21, 1.0)) + i; var o := w * (fposmod(i * 0.733, 1.0) - 0.5) + 0.42 * w * sin(ph); var q: Vector3 = s[0] + z * o; q.y = World.height(q.x, q.z)
			var cap := (x + z * 0.62 * cos(ph)).normalized(); var h := World.height(q.x + cap.x * 2.0, q.z + cap.z * 2.0); var f := (cap + Vector3(0, (h - q.y) * 0.5, 0)).normalized(); var dr := f.cross(Vector3.UP).normalized(); mm.set_instance_transform(i, Transform3D(Basis(dr, dr.cross(f), -f).rotated(f, -0.34 * sin(ph)), q))
	if not ver.is_empty() and c.distance_to(vc) < 3200.0:
		var tour := TAU * vr; var s0 := t * 11.0; var pr := _pver(s0 + 2.0, tour)
		for i in ver.size(): var q := _pver(s0 - i * vl, tour); var y := (pr - q).normalized(); var x := y.cross(Vector3.UP).normalized(); var e := 1.0 if i < ver.size() - 9 else (ver.size() - i) / 10.0; ver[i].transform = Transform3D(Basis(x, y, x.cross(y)).scaled_local(Vector3(e, 1.04, e)), q); pr = q
		var qs := _pver(s0 + 5.0, tour); sable.position = Vector3(qs.x, World.height(qs.x, qs.z), qs.z); sable.emitting = absf(qs.y - sable.position.y) < 13.0
	if not man.is_empty() and c.distance_to(man[0][0]) < 1200.0:
		var L: float = man[1][-1]; var hh: float = _sur(man[0], man[1], fposmod(ms, L))[0].y; ms += clampf(t - mt, 0.0, 0.1) * clampf(sqrt(maxf(2.0 * 9.8 * (62.0 - hh), 1.0)) * 0.8, 5.0, 28.0)
		for i in wag.size(): var s := _sur(man[0], man[1], fposmod(ms - i * 2.6, L)); wag[i].transform = Transform3D(Basis.looking_at(s[1], Vector3.UP), s[0] + Vector3(0, 0.15, 0))
	mt = t
	for l: Array in lib: var a: float = t * 0.075 + l[3]; l[0].position = l[1] + Vector3(cos(a) * l[2], 14.0 * sin(t * 0.21 + l[3]), sin(a) * l[2]); l[0].rotation = Vector3(-0.06, PI - a, -0.22)
	for l: Array in bat: l[0].position.y = l[1].y + 0.12 * sin(t * 0.8 + l[2] * 7.0); l[0].rotation = Vector3(0.02 * sin(t * 0.7 + l[2]), l[2], 0.03 * sin(t * 0.55 + l[2] * 3.0))
func _pver(s: float, tour: float) -> Vector3:
	var a := s / tour * TAU; var r := vr * (1.0 + 0.16 * sin(a * 2.0)); var p := vc + Vector3(cos(a) * r, 0, sin(a) * r); p.y = World.height(p.x, p.z) - 9.0 + 30.0 * sin(a * 4.0); return p
