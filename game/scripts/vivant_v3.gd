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
var lisses := [] # barrières du col : [nœud, angle]
var at: Atmos
var den := [] # chasse-neige : [corps, tracé, longueurs, neige projetée, gyrophare]
var ds := 0.0 # distance parcourue, aller puis retour
var dv := 0.0
var barre: Array[Vector3] = [] # milieu de chaque voie, sous les barrières
var ferme := 0.0 # 0 : col ouvert, 1 : barrières baissées
var glace := []; var bobs: MultiMesh # piste de bobsleigh
var elan := []; var recep := Vector3.ZERO; var saut: MultiMesh # tremplin : élan, bas de la réception
func _sauteur(i: int, u: float) -> void: ## élan sur la rampe, vol penché en avant, réception, freinage au bas de la pente
	var L: float = elan[1][-1]; var te := sqrt(2.0 * L / 6.5); var o := Transform3D(Basis.from_scale(Vector3.ONE * 0.001), elan[0][0]); var lip: Vector3 = elan[0][-1]; var h := Vector3(recep.x - lip.x, 0, recep.z - lip.z).normalized()
	if u < te: var s := _sur(elan[0], elan[1], 3.25 * u * u); o = Transform3D(Basis.looking_at(s[1], Vector3.UP), s[0])
	else:
		var v := 24.0; var k := u - te; var y := lip.y - 0.6 * k - 3.6 * k * k; var q := lip + h * v * k; var sol := World.height(q.x, q.z); var fin := Vector2(recep.x - lip.x, recep.z - lip.z).length() + 12.0
		if y > sol: var pi := clampf(k * 1.2, 0.0, 1.0) * 0.62 * smoothstep(0.0, 5.0, y - sol); o = Transform3D(Basis.looking_at(h, Vector3.UP).rotated(h.cross(Vector3.UP), -pi), Vector3(q.x, y, q.z)) # penché sur les skis
		elif v * k < fin + 40.0:
			var d := minf(v * k, fin + 0.0); var r := v * k - 80.0; if r > 0.0: d = 80.0 + (fin - 80.0) * (1.0 - exp(-r / (fin - 80.0)))
			q = lip + h * d; var a := World.height(q.x, q.z); var b := World.height(q.x + h.x * 2.0, q.z + h.z * 2.0); o = Transform3D(Basis.looking_at((h * 2.0 + Vector3.UP * (b - a)).normalized(), Vector3.UP), Vector3(q.x, a, q.z))
	saut.set_instance_transform(i, o)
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
	if J.has("bob"): glace = _ligne(J.bob); bobs = _multi("bob", 3, glace[2])
	if J.has("tremplin"): var T: Array = J.tremplin; elan = _ligne(T.slice(0, -1)); var f: Array = T[-1]; recep = Vector3(f[0], f[1], f[2]); saut = _multi("skieur", 2, (elan[2] as AABB).expand(recep).grow(30.0), true); for i in 2: saut.set_instance_color(i, [Color(0.95, 0.35, 0.05), Color(0.10, 0.45, 0.85)][i])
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
	for q: Array in J.get("barrieres", []): var n := _part("lisse", 900.0); n.position = Vector3(q[0], q[1], q[2]); n.scale = Vector3(1.0, 1.0, float(q[4]) / 5.0); lisses.append([n, float(q[3])]); barre.append(n.position + Basis(Vector3.UP, float(q[3]) + PI) * Vector3(0, 0, -2.9))
	for q: Array in J.get("cascades", []): _cascade(Vector3(q[0], q[1], q[2]), Vector3(q[3], 0, q[4]), q[5], q[6])
	if J.has("deneige"): # chasse-neige de la route du Grand Vent
		var q := _ligne(J.deneige); var co := AnimatableBody3D.new(); co.sync_to_physics = false; co.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(co)
		var fo := CollisionShape3D.new(); var bo := BoxShape3D.new(); bo.size = Vector3(2.7, 2.9, 7.6); fo.shape = bo; fo.position = Vector3(0, 1.75, 0); co.add_child(fo); var me := _part("deneige", 900.0); me.reparent(co, false)
		var ne := GPUParticles3D.new(); ne.amount = 60 if World.hq else 24; ne.lifetime = 1.3; ne.local_coords = false; ne.visibility_aabb = AABB(Vector3(-14, -4, -14), Vector3(28, 12, 28)); ne.position = Vector3(1.7, 0.5, -4.2); var pm := ParticleProcessMaterial.new(); pm.direction = Vector3(0.8, 0.7, -0.2); pm.spread = 16.0; pm.initial_velocity_min = 4.0; pm.initial_velocity_max = 7.5; pm.scale_min = 0.6; pm.scale_max = 1.7
		var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, 0.75)); g.set_color(1, Color(1, 1, 1, 0.0)); var gt := GradientTexture1D.new(); gt.gradient = g; pm.color_ramp = gt; ne.process_material = pm; var qm := QuadMesh.new(); qm.size = Vector2(0.8, 0.8); if not ver.is_empty(): qm.material = (sable.draw_pass_1 as QuadMesh).material.duplicate(); (qm.material as StandardMaterial3D).albedo_color = Color(0.93, 0.96, 1.0, 0.8)
		ne.draw_pass_1 = qm; co.add_child(ne); var gy := OmniLight3D.new(); gy.light_color = Color(1.0, 0.55, 0.12); gy.omni_range = 16.0; gy.position = Vector3(0, 3.7, -1.4); co.add_child(gy); den = [co, q[0], q[1], ne, gy]
	for q: Array in J.get("voiliers", []): var n := _part("voilier%d" % int(q[4]), 1800.0); n.position = Vector3(q[0], q[1], q[2]); bat.append([n, n.position, float(q[3])])
func _cascade(o: Vector3, t: Vector3, w: float, h: float) -> void: ## petite chute d'eau : deux nappes qui tombent de o vers t, et des embruns au pied (même matière que la grande cascade de water.gd)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var N := 36; var M := 8; var s := t.cross(Vector3.UP)
	for layer in 2:
		for j in N + 1:
			var f := pow(float(j) / N, 0.75); var drop := h * f; var fwd := 2.3 * sqrt(2.0 * drop / 9.81) * (0.85 + 0.25 * layer) - 0.3
			for i in M + 1: var e := float(i) / M * 2.0 - 1.0; var la := w * 0.5 * lerpf(1.0, 2.0, smoothstep(0.0, 0.6, f)); st.set_uv(Vector2(e * la * 2.0 + layer * 37.0 + o.x, drop)); st.set_uv2(Vector2(absf(e) * 0.8, f * 0.8)); st.set_normal(t); st.add_vertex(o + s * e * la + t * (fwd + 0.4 * sin(e * 5.0 + layer * 2.0) * f) + Vector3(0, 0.1 - drop, 0))
	for layer in 2: for j in N: for i in M: var q := (layer * (N + 1) + j) * (M + 1) + i; for x: int in [q, q + 1, q + M + 2, q, q + M + 2, q + M + 1]: st.add_index(x)
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/fall.gdshader"); m.set_shader_parameter("wtex", Donnees.tex("res://assets/world/water.png")); var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visibility_range_end = 2200.0; add_child(mi)
	var em := MultiMesh.new(); em.transform_format = MultiMesh.TRANSFORM_3D; em.mesh = QuadMesh.new(); var ne := 6 if World.hq else 3; em.instance_count = ne; var rg := RandomNumberGenerator.new(); rg.seed = 9; var pied := o + t * 7.0 + Vector3.DOWN * h
	for i in ne: var g := rg.randf_range(9.0, 17.0); em.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * g), pied + Vector3(rg.randf_range(-4.0, 4.0), g * 0.25, rg.randf_range(-4.0, 4.0))))
	var me := ShaderMaterial.new(); me.shader = load("res://shaders/embruns.gdshader"); me.render_priority = 20; if not World.hq: me.set_shader_parameter("force", 0.6)
	var ei := MultiMeshInstance3D.new(); ei.multimesh = em; ei.material_override = me; ei.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ei.layers = 1 << 5; ei.custom_aabb = AABB(pied - Vector3(25, 10, 25), Vector3(50, 40, 50)); ei.visibility_range_end = 900.0; add_child(ei)
func update(t: float, c: Vector3) -> void:
	for l: Array in lifts:
		var p: PackedVector3Array = l[1]; if c.distance_to(p[p.size() >> 1]) > 2600.0: continue
		var mm: MultiMesh = l[0]; var L: float = l[2][-1]; var n := mm.instance_count
		var w: float = l[3]; var tour := 2.0 * (L + PI * w) # aller, demi-tour autour de la grande poulie, retour, demi-tour
		for i in n:
			var d := fmod(t * l[4] + tour * i / n, tour); var va := d < L + PI * w; var e := d if va else d - L - PI * w; var s := _sur(p, l[2], minf(e, L) if va else L - minf(e, L)); var x: Vector3 = Vector3(s[1].x, 0, s[1].z).normalized() * (1.0 if va else -1.0); var a := maxf(e - L, 0.0) / w
			if a > 0.0: x = x.rotated(Vector3.UP, a)
			var z := Vector3(-x.z, 0, x.x); mm.set_instance_transform(i, Transform3D(Basis(-z, Vector3.UP, x) if not l[5] else Basis(x, Vector3.UP, z), s[0] + z * w))
	if bobs and c.distance_to(glace[0][glace[0].size() >> 1]) < 1100.0:
		var L: float = glace[1][-1]
		for i in 3: # accélération au départ, trois bobs espacés
			var u := fmod(t + i * 17.0, 51.0); var d := u * u * 0.9 if u < 10.5 else 99.2 + (u - 10.5) * 19.0; var s := _sur(glace[0], glace[1], clampf(d, 2.0, L - 2.0)); var a := _sur(glace[0], glace[1], clampf(d + 5.0, 2.5, L - 1.0)); var f: Vector3 = (s[1] + a[1]).normalized(); var x := f.cross(Vector3.UP).normalized(); var vi: Vector3 = a[1]; var pe := clampf(-vi.dot(x) * 1.6, -0.75, 0.75) # penché dans le virage
			var B := Basis.looking_at(f, Vector3.UP).rotated(f, -pe); bobs.set_instance_transform(i, Transform3D(B.scaled(Vector3.ONE * (1.0 if d < L - 3.0 else 0.001)), s[0] - x * sin(pe) * 0.9 + Vector3.UP * (0.02 + 0.55 * pe * pe)))
	if saut and c.distance_to(elan[0][-1]) < 900.0:
		for i in 2: _sauteur(i, fmod(t + i * 13.0, 26.0))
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
	if not lisses.is_empty() and at != null: # le col ferme dans la tempête et rouvre après
		ferme = move_toward(ferme, 1.0 if at.rain > 0.45 or at.storm > 0.5 else 0.0, clampf(t - mt, 0.0, 0.1) * 0.22); for l: Array in lisses: l[0].basis = Basis(Vector3.UP, l[1] + PI) * Basis(Vector3.RIGHT, deg_to_rad(84.0) * (1.0 - smoothstep(0.0, 1.0, ferme))) * Basis.from_scale(Vector3(1, 1, l[0].scale.z))
	if not den.is_empty():
		var L: float = den[2][-1] - 60.0; var pt: Vector3 = den[1][den[1].size() >> 1]; den[0].visible = c.distance_to(pt) < 1700.0
		if den[0].visible:
			var va := fmod(ds, 2.0 * L) < L; var d := fmod(ds, 2.0 * L); d = 30.0 + (d if va else 2.0 * L - d); var s := _sur(den[1], den[2], d); var f: Vector3 = s[1] if va else -s[1]; var co: Vector3 = (s[0] as Vector3) + f.cross(Vector3.UP).normalized() * 1.9
			var de := c - co; var gene := de.length() < 15.0 and de.dot(f) > 0.0; dv = move_toward(dv, 0.0 if gene else 6.0, clampf(t - mt, 0.0, 0.1) * 3.0); ds += dv * clampf(t - mt, 0.0, 0.1) # il laisse passer le joueur
			var b := Basis.looking_at(f, Vector3.UP); den[0].transform = Transform3D((den[0].basis as Basis).orthonormalized().slerp(b, clampf((t - mt) * 2.2, 0.0, 1.0)), co); den[3].emitting = dv > 1.0; den[4].light_energy = 2.2 * pow(maxf(sin(t * 7.0), 0.0), 3.0)
	mt = t
	for l: Array in lib: var a: float = t * 0.075 + l[3]; l[0].position = l[1] + Vector3(cos(a) * l[2], 14.0 * sin(t * 0.21 + l[3]), sin(a) * l[2]); l[0].rotation = Vector3(-0.06, PI - a, -0.22)
	for l: Array in bat: l[0].position.y = l[1].y + 0.12 * sin(t * 0.8 + l[2] * 7.0); l[0].rotation = Vector3(0.02 * sin(t * 0.7 + l[2]), l[2], 0.03 * sin(t * 0.55 + l[2] * 3.0))
func _pver(s: float, tour: float) -> Vector3:
	var a := s / tour * TAU; var r := vr * (1.0 + 0.16 * sin(a * 2.0)); var p := vc + Vector3(cos(a) * r, 0, sin(a) * r); p.y = World.height(p.x, p.z) - 9.0 + 30.0 * sin(a * 4.0); return p
