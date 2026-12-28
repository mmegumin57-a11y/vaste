class_name Fond extends Node3D
## Monde sous-marin : voile d'eau et faisceaux de lumière, herbiers, laminaires, coraux, coquillages, raies et méduses. Rien n'est calculé loin de la mer.
var L: Array[Dictionary] = []
var voile: MeshInstance3D
var eau: ShaderMaterial
var betes: Array[Node3D] = []
var last := Vector3(1e9, 0, 0)
const Ab := preload("res://scripts/abysse.gd")

func _ready() -> void:
	var J := Lieux.mon(); var sites := [Vector2(J.epave[0], J.epave[2]), Vector2(J.cite[0], J.cite[2]), Vector2(2874, 3228)]; var hq := World.hq
	eau = ShaderMaterial.new(); eau.shader = load("res://shaders/sousleau.gdshader"); eau.render_priority = 100; voile = MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2.ONE; voile.mesh = q; voile.material_override = eau; voile.extra_cull_margin = 16384.0; voile.custom_aabb = AABB(Vector3.ONE * -20000.0, Vector3.ONE * 40000.0); voile.layers = 1 << 5; voile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; voile.visible = false; add_child(voile)
	# genre, maillage, tuile (m), nombre, portée (début et fin de fondu), tailles, ombres
	var E := [[0, Veg.blades(11, 3, 0.30, 0.016, 5), 12.0, 900 if hq else 361, Vector2(26, 38) if hq else Vector2(20, 29), Vector2(0.9, 2.1), hq], [1, _laminaire(), 24.0, 34 if hq else 12, Vector2(52, 66) if hq else Vector2(34, 44), Vector2(0.7, 1.7), hq], [3, _etoile(), 12.0, 26 if hq else 10, Vector2(16, 24), Vector2(0.09, 0.24), false]]
	for k in 6: E.append([2, _lods(Bati.part("corail%d" % k) if k < 2 else _gorgone() if k == 2 else [_tubes, _table, Vmsh.load_mesh.bind("rocka_1")][k - 3].call()), 16.0, [12, 16, 10, 9, 8, 6][k] if hq else [6, 7, 5, 5, 4, 3][k], Vector2(44, 58) if hq else Vector2(30, 40), [Vector2(0.45, 1.5), Vector2(0.28, 1.5), Vector2(0.5, 1.6), Vector2(0.4, 1.35), Vector2(0.6, 2.3), Vector2(0.5, 2.2)][k], hq, k])
	var g := 0
	for e: Array in E:
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/fond.gdshader"); m.set_shader_parameter("kind", e[0]); m.set_shader_parameter("range", Vector4(0, 0, e[4].x, e[4].y)); m.set_shader_parameter("size", e[5]); m.set_shader_parameter("graine", float(g)); m.set_shader_parameter("sites", sites); if e.size() > 7: m.set_shader_parameter("forme", e[7]); m.set_shader_parameter("g_alb", Donnees.tex("res://assets/textures/ground_albedo.png")); m.set_shader_parameter("g_nrm", Donnees.tex("res://assets/textures/ground_normal.png"))
		g += 1; if not hq: e[2] *= 2.0; e[3] = int(e[3]) * 4 # téléphone : tuiles plus grandes, quatre fois moins de dessins
		var n: int = e[3]; var T: float = e[2]; var c := ceili(sqrt(float(n))); n = c * c; m.set_shader_parameter("ecart", T / c * 1.4); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = e[1]; mm.instance_count = n; var r := RandomNumberGenerator.new(); r.seed = 40 + g
		for j in c: for i in c: mm.set_instance_transform(j * c + i, Transform3D(Basis(), Vector3((i + r.randf()) * T / c, 0, (j + r.randf()) * T / c)))
		L.append({mm = mm, mat = m, tile = T, far = e[4].y, live = {}, pool = [], sh = e[6]})
	_betes(J)

func _lods(m: ArrayMesh) -> ArrayMesh: ## ne garde que la forme et prépare des versions allégées pour le lointain
	var a := m.surface_get_arrays(0); var b := []; b.resize(Mesh.ARRAY_MAX); b[Mesh.ARRAY_VERTEX] = a[Mesh.ARRAY_VERTEX]; b[Mesh.ARRAY_NORMAL] = a[Mesh.ARRAY_NORMAL]; b[Mesh.ARRAY_INDEX] = a[Mesh.ARRAY_INDEX]
	if b[Mesh.ARRAY_INDEX] == null: var s := SurfaceTool.new(); s.create_from(m, 0); s.index(); b = s.commit_to_arrays()
	var i := ImporterMesh.new(); i.add_surface(Mesh.PRIMITIVE_TRIANGLES, b); i.generate_lods(25.0, 60.0, []); return i.get_mesh()
func _laminaire() -> ArrayMesh: ## grande algue souple : tige et lames
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var r := RandomNumberGenerator.new(); r.seed = 3
	var bande := func(a: Vector3, b: Vector3, la: Vector3, w0: float, w1: float) -> void:
		for v: Array in [[a - la * w0, 0], [a + la * w0, 0], [b + la * w1, 1], [a - la * w0, 0], [b + la * w1, 1], [b - la * w1, 1]]: s.set_normal(Vector3(la.z, 0.3, -la.x).normalized()); s.add_vertex(v[0])
	for i in 6: var y0 := i * 0.85; for d: Vector3 in [Vector3.RIGHT, Vector3.BACK]: bande.call(Vector3(0, y0, 0), Vector3(0, y0 + 0.85, 0), d, 0.035, 0.030)
	for i in 17:
		var y := 0.5 + i * 0.27; var a := r.randf() * TAU; var d := Vector3(cos(a), 0, sin(a)); var la := Vector3(-d.z, 0, d.x); var lg := r.randf_range(0.55, 1.05) * (1.0 - 0.35 * y / 5.0); var p0 := Vector3(0, y, 0); var p1 := p0 + d * lg * 0.5 + Vector3(0, 0.22, 0); var p2 := p0 + d * lg + Vector3(0, 0.10, 0); bande.call(p0, p1, la, 0.02, 0.095); bande.call(p1, p2, la, 0.095, 0.012)
	return s.commit()
func _etoile() -> ArrayMesh:
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 10:
		var a0 := i * TAU / 10.0; var a1 := (i + 1) * TAU / 10.0; var r0 := 1.0 if i % 2 == 0 else 0.38; var r1 := 0.38 if i % 2 == 0 else 1.0
		for v: Vector3 in [Vector3(0, 0.30, 0), Vector3(cos(a1) * r1, 0.03, sin(a1) * r1), Vector3(cos(a0) * r0, 0.03, sin(a0) * r0)]: s.set_normal((Vector3(v.x * 0.5, 0.8, v.z * 0.5)).normalized()); s.add_vertex(v)
	return s.commit()
func _tour(s: SurfaceTool, p: Vector3, ax: Vector3, prof: Array, k: int, on := 0.35) -> void: ## surface de révolution : [rayon, hauteur]
	var x := ax.cross(Vector3(0.3, 0.1, 1.0)).normalized(); var z := x.cross(ax)
	for i in prof.size() - 1:
		var n0 := Vector2(prof[i + 1][1] - prof[i][1], prof[i][0] - prof[i + 1][0]).normalized()
		for j in k:
			var P := []; for q: Array in [[i, j], [i, j + 1], [i + 1, j + 1], [i + 1, j]]: var a: float = fmod(float(q[1]), float(k)) * TAU / k; var d := x * cos(a) + z * sin(a); var ph := p.x * 9.0 + p.z * 5.0; var ond := 1.0 + on * (0.13 * sin(a * 3.0 + ph) + 0.07 * sin(a * 7.0 + ph * 2.0 + prof[q[0]][1] * 5.0) + 0.02 * sin(a * 11.0)); P.append([p + d * prof[q[0]][0] * ond + ax * (prof[q[0]][1] + on * 0.05 * prof[q[0]][0] * sin(a * 4.0 + ph)), (d * n0.x + ax * n0.y).normalized()])
			for t: int in [0, 2, 1, 0, 3, 2]: s.set_normal(P[t][1]); s.add_vertex(P[t][0])
func _tubes() -> ArrayMesh: ## éponges tubulaires
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var r := RandomNumberGenerator.new(); r.seed = 8
	for i in 11: var a := r.randf() * TAU; var h := r.randf_range(0.35, 1.55); var w := r.randf_range(0.07, 0.135); var ax := Vector3(cos(a) * 0.34, 1.0, sin(a) * 0.34).normalized(); _tour(s, Vector3(cos(a), 0, sin(a)) * r.randf_range(0.04, 0.34), ax, [[w * 0.70, 0.0], [w * 1.05, h * 0.22], [w * 0.86, h * 0.45], [w * 1.12, h * 0.70], [w * 1.04, h * 0.88], [w * 1.22, h * 0.98], [w * 1.08, h], [w * 0.74, h * 0.95], [w * 0.55, h * 0.55]], 10)
	return s.commit()
func _gorgone() -> ArrayMesh: ## éventail de mer : simple voile courbé, découpé par le shader
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var pt := func(i: int, j: int) -> Vector3: var a := -1.12 + i * 0.224; var q := 0.03 + j * 0.245; return Vector3(sin(a) * q, cos(a) * q, 0.16 * sin(sin(a) * q * 2.2) + 0.07 * q * q)
	for i in 10: for j in 7:
		var P := [pt.call(i, j), pt.call(i + 1, j), pt.call(i + 1, j + 1), pt.call(i, j + 1)]; var n: Vector3 = (P[1] - P[0]).cross(P[3] - P[0]).normalized()
		for t: int in [0, 1, 2, 0, 2, 3]: s.set_normal(n); s.add_vertex(P[t])
	return s.commit()
func _table() -> ArrayMesh: ## corail en plateaux étagés
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for e: Array in [[Vector3(0, 0, 0), 1.0, 0.62], [Vector3(0.42, 0, 0.22), 0.62, 0.98], [Vector3(-0.36, 0, 0.38), 0.52, 0.34]]: _tour(s, e[0], Vector3(0.05, 1.0, -0.04).normalized(), [[0.16, 0.0], [0.10, e[2] * 0.72], [e[1] * 0.55, e[2] * 0.93], [e[1], e[2] * 1.04], [e[1] * 0.985, e[2] * 1.07], [e[1] * 0.80, e[2] * 1.055], [e[1] * 0.45, e[2] * 1.02], [0.02, e[2] * 0.99]], 34, 0.95)
	return s.commit()
func _betes(J: Dictionary) -> void: ## raies mantas et méduses
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pr := func(u: float, w: float, side: float) -> Vector3: # aile en flèche : bord d'attaque arrondi, bord de fuite creusé, corps épais au centre
		var a := absf(u); var av := -0.86 + 1.02 * pow(a, 1.55); var ar := 0.62 - 0.52 * pow(a, 0.75) + 0.34 * pow(a, 3.0); var ep := (0.25 * pow(maxf(1.0 - a, 0.0), 1.7) + 0.022 * (1.0 - a * a)) * pow(maxf(1.0 - w * w, 0.0), 0.55); return Vector3(u * 1.85, ep * (1.0 if side > 0.0 else -0.72), -lerpf(av, ar, (w + 1.0) * 0.5)) # l'avant est vers +Z
	for side: float in [1.0, -1.0]:
		for i in 22: for k in 8:
			var u0 := -1.0 + i / 11.0; var u1 := u0 + 1.0 / 11.0; var w0 := -1.0 + k * 0.25; var w1 := w0 + 0.25
			var Q := []; for q: Array in [[u0, w0], [u1, w0], [u1, w1], [u0, w1]]:
				var p0: Vector3 = pr.call(q[0], q[1], side); var nx: Vector3 = pr.call(minf(q[0] + 0.03, 1.0), q[1], side) - pr.call(maxf(q[0] - 0.03, -1.0), q[1], side); var nz: Vector3 = pr.call(q[0], minf(q[1] + 0.05, 1.0), side) - pr.call(q[0], maxf(q[1] - 0.05, -1.0), side); var nn := nz.cross(nx).normalized(); Q.append([p0, nn if nn.y * side > 0.0 else -nn, Vector2(0.5 + side * 0.5, absf(q[0]))])
			for t: int in ([0, 2, 1, 0, 3, 2] if side > 0 else [0, 1, 2, 0, 2, 3]): st.set_normal(Q[t][1]); st.set_uv(Q[t][2]); st.add_vertex(Q[t][0])
	for sg: float in [-1.0, 1.0]: # cornes céphaliques
		var b := Vector3(0.20 * sg, -0.02, 0.80); var bo := Vector3(0.17 * sg, -0.10, 1.14)
		for t: Array in [[b + Vector3(0.07, 0, 0), b + Vector3(-0.07, 0, 0), bo], [b + Vector3(0, 0.05, -0.02), b + Vector3(0, -0.07, -0.02), bo]]: for v: Vector3 in t: st.set_normal(Vector3(sg * 0.5, 0.8, 0).normalized()); st.set_uv(Vector2(1, 0)); st.add_vertex(v)
	for d: Vector3 in [Vector3.RIGHT, Vector3.UP]: for v: Vector3 in [Vector3(0, 0.02, -0.55) - d * 0.03, Vector3(0, 0.02, -0.55) + d * 0.03, Vector3(0, 0.05, -2.5)]: st.set_normal(Vector3.UP); st.set_uv(Vector2(1, 0)); st.add_vertex(v)
	var mt := ShaderMaterial.new(); mt.shader = load("res://shaders/vol.gdshader"); mt.set_shader_parameter("poisson", 2.0); var r := RandomNumberGenerator.new(); r.seed = 5; var raie := st.commit()
	for p: Array in [[J.cite, 3, 26.0], [[2874, 0, 3228], 4, 34.0], [J.epave, 2, 30.0], [[3240, 0, 3150], 3, 30.0], [[2620, 0, 3300], 3, 30.0]]: _vol(raie, mt, Vector3(p[0][0], maxf(World.height(p[0][0], p[0][2]) * 0.55, -6.0), p[0][2]), p[1], p[2], 0.10, 1.25, Color(0.10, 0.115, 0.14), r)
	var sm := SurfaceTool.new(); sm.begin(Mesh.PRIMITIVE_TRIANGLES); _tour(sm, Vector3.ZERO, Vector3.UP, [[0.42, -0.05], [0.50, 0.06], [0.44, 0.24], [0.27, 0.37], [0.02, 0.42]], 12); _tour(sm, Vector3(0, -0.04, 0), Vector3.UP, [[0.02, 0.10], [0.36, 0.06], [0.42, -0.01]], 12)
	for i in 8:
		var a := i * TAU / 8.0; var d := Vector3(cos(a), 0, sin(a)); var la := Vector3(-d.z, 0, d.x)
		for k in 4:
			var y0 := -k * 0.34; var y1 := y0 - 0.34; var w0 := 0.045 * (1.0 - k * 0.22); var w1 := 0.045 * (1.0 - (k + 1) * 0.22); var c := d * 0.30
			for v: Vector3 in [c + la * w0 + Vector3(0, y0, 0), c - la * w0 + Vector3(0, y0, 0), c - la * w1 + Vector3(0, y1, 0), c + la * w0 + Vector3(0, y0, 0), c - la * w1 + Vector3(0, y1, 0), c + la * w1 + Vector3(0, y1, 0)]: sm.set_normal(d); sm.add_vertex(v)
	var mm := ShaderMaterial.new(); mm.shader = load("res://shaders/vol.gdshader"); mm.set_shader_parameter("poisson", 3.0); var med := sm.commit()
	for i in (22 if World.hq else 9):
		var x := r.randf_range(2440, 3380); var z := r.randf_range(2660, 3440); var h := World.height(x, z); if h > -5.0: continue
		_vol(med, mm, Vector3(x, h * 0.5, z), 7, 9.0, 0.035, r.randf_range(0.45, 1.0), [Color(0.72, 0.42, 0.78), Color(0.40, 0.66, 0.90), Color(0.92, 0.56, 0.50)][i % 3], r)
	for i in (34 if World.hq else 14): # méduses lumineuses de la fosse et du tombant
		var x := r.randf_range(1500, 3950); var z := r.randf_range(3560, 4060); var h := World.height(x, z); if h > -100.0: continue
		_vol(med, mm, Vector3(x, lerpf(h + 12.0, -60.0, r.randf() * 0.7), z), 9, 24.0, 0.022, r.randf_range(0.9, 2.6), [Color(0.35, 0.95, 0.90), Color(0.62, 0.42, 1.0), Color(0.40, 0.62, 1.0)][i % 3], r, 260.0)
	for p: Vector3 in [Vector3(2060, -30, 3560), Vector3(2560, -40, 3760), Vector3(3240, -36, 3520), Vector3(3700, -60, 3660)]: _vol(raie, mt, p, 4, 40.0, 0.08, 1.9, Color(0.10, 0.115, 0.14), r, 220.0)
func _vol(mesh: Mesh, m: Material, p: Vector3, n: int, ray: float, vit: float, t: float, c: Color, r: RandomNumberGenerator, vis := 95.0) -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.use_colors = true; mm.mesh = mesh; mm.instance_count = n
	for i in n: mm.set_instance_transform(i, Transform3D(Basis(), Vector3(r.randf_range(-1, 1) * ray * 0.6, r.randf_range(-1, 1) * minf(absf(p.y) * 0.30, 7.0), r.randf_range(-1, 1) * ray * 0.6))); mm.set_instance_custom_data(i, Color(ray * r.randf_range(0.5, 1.1), r.randf(), vit * r.randf_range(0.8, 1.2) * (1.0 if r.randf() < 0.5 else -1.0), t * r.randf_range(0.7, 1.25))); mm.set_instance_color(i, c)
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = m; mi.position = p; mi.custom_aabb = AABB(Vector3(-ray * 2.2, -9, -ray * 2.2), Vector3(ray * 4.4, 18, ray * 4.4)); mi.visibility_range_end = vis; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visible = false; add_child(mi); betes.append(mi)

func maj(p: Vector3, at: Atmos) -> void:
	var ny := World.water_y(p.x, p.z); var sous := p.y < ny + 3.0 and World.height(p.x, p.z) < ny - 0.15 and p.y < World.vague(p.x, p.z) - 0.02; at.under = 1.0 if sous else 0.0; var cam := get_viewport().get_camera_3d(); if cam is CamJeu: cam.far = 1400.0 if sous else 24000.0 # sous l’eau, on ne voit pas à plus de quelques centaines de mètres
	at.niveau = ny; voile.visible = sous
	if sous: var lac := ny > 1.0; eau.set_shader_parameter("niveau", ny); at.large = 0.0 if lac else Ab.large(p); eau.set_shader_parameter("clarte", 0.085 if lac else lerpf(0.034, 0.0125, at.large)); eau.set_shader_parameter("chute", lerpf(0.085, 0.017, at.large)); eau.set_shader_parameter("haut", Vector3(0.036, 0.150, 0.140) if lac else Vector3(0.016, 0.205, 0.300)); eau.set_shader_parameter("bas", Vector3(0.008, 0.040, 0.050) if lac else Vector3(0.002, 0.040, 0.100))
	if p.distance_squared_to(last) < 9.0: return
	last = p; var actif := p.y < (24.0 if World.hq else 2.6) and World.height(p.x, p.z) < 6.0
	for b in betes: b.visible = actif and p.y < 6.0
	for l in L:
		var T: float = l.tile; var R: float = l.far; var want := {}; var n := ceili(R / T); var ci := floori(p.x / T); var cj := floori(p.z / T); if not actif: n = -1
		for j in range(cj - n, cj + n + 1): for i in range(ci - n, ci + n + 1):
			var dx := maxf(maxf(i * T - p.x, p.x - (i + 1) * T), 0.0); var dz := maxf(maxf(j * T - p.z, p.z - (j + 1) * T), 0.0); if dx * dx + dz * dz > R * R or absf(i * T) > 4060.0 or absf(j * T) > 4060.0: continue
			var a := clampi(int((i * T + T * 0.5 + 4096.0) / 64.0), 0, 127); var b := clampi(int((j * T + T * 0.5 + 4096.0) / 64.0), 0, 127); if World.minmax[(b * 128 + a) * 2] < -0.8 and not World.in_lake(i * T, j * T): want[Vector2i(i, j)] = [World.minmax[(b * 128 + a) * 2], World.minmax[(b * 128 + a) * 2 + 1], dx * dx + dz * dz]
		for k: Vector2i in l.live.keys():
			if not want.has(k): var m0: MultiMeshInstance3D = l.live[k]; m0.visible = false; l.pool.append(m0); l.live.erase(k)
		for k: Vector2i in want:
			var om := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if l.sh and want[k][2] < 260.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if l.live.has(k): l.live[k].cast_shadow = om; continue
			var m: MultiMeshInstance3D
			if l.pool.is_empty(): m = MultiMeshInstance3D.new(); m.multimesh = l.mm; m.material_override = l.mat; m.layers = 4; m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(m)
			else: m = l.pool.pop_back(); m.visible = true
			m.cast_shadow = om
			m.position = Vector3(k.x * T, 0, k.y * T); m.custom_aabb = AABB(Vector3(-3, want[k][0] - 1.0, -3), Vector3(T + 6, minf(want[k][1], 0.0) - want[k][0] + 8.0, T + 6)); l.live[k] = m
