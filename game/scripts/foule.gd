class_name Foule extends Node3D
## Passants : marchent sur les trottoirs, traversent aux feux, discutent en groupe, s'écartent devant les voitures (jamais touchés).
const MOD := ["homme", "femme", "homme2", "femme2", "homme3"]
const AN := {"marche": [24, 1.0], "course": [20, 1.0], "attente": [40, 2.0], "parle": [40, 2.0], "telephone": [40, 2.0], "acclame": [24, 1.0], "applaudit": [16, 1.0], "banc": [8, 1.0], "saut": [4, 1.0]}
## Gestes des intérieurs, préparés à la première entrée dans une salle : images, tours, accélération (0.5 : deux fois plus vite)
const AN2 := {"garde": [16, 1.0, 0.0], "croupier": [32, 2.0, 0.0], "mise": [32, 2.0, 0.0], "boit": [32, 1.0, 0.0], "photo": [16, 1.0, 0.0], "sert": [32, 1.0, 0.5], "chante": [24, 1.0, 0.0], "joie": [16, 1.0, 0.5], "danse": [16, 1.0, 0.5], "accoude": [32, 2.0, 0.0], "joue": [32, 2.0, 0.0], "misea": [32, 2.0, 0.0], "joiea": [16, 1.0, 0.5], "boitassis": [32, 1.0, 0.0]}
static var ZONES: Array = [[100, 112.05, 436, 24, 16], [2590, 7.2, 2192, 22, 14], [812, 38.05, 1268, 26, 8], [955, 5.2, 3540, 12, 5], [2262, 98.5, 1206, 26, 9], [-2703, 104, -236, 16, 8], [760, 486, -2012, 22, 14], [2800, 677.4, -2822, 16, 6], [2450, 6.2, 2578, 9, 8], [2460, 7.0, 2320, 16, 9]]
enum { MARCHE, ATTEND, SAUTE, COURT, TRAVERSE, FLANE, STATIQUE, RONDE, PROMENE }
class Gens:
	var m := 0; var s := 0.0; var p := Vector3.ZERO; var cap := 0.0; var v := 1.35; var ph := 0.0; var et := 0; var a := -1; var b := -1; var o := Vector3.ZERO; var t := 0.0; var an := "marche"; var f := Vector3.ZERO; var h := 0.0; var cle := Vector2i.MAX; var z := -1; var lien: Array = []; var vis := 0.0
	var ch: Faune.Bete = null; var pl := 0.0 # promeneur : son chien, son écart au milieu du chemin
var mats: Array[ShaderMaterial] = [] # pour leur dire où sont les phares du joueur
var jeu: Node
var gens: Array[Gens] = []
var C := PackedVector3Array(); var L: Array = [] # coins de trottoir et liens [coin, passage piéton, direction, largeur, feu]
var cel := {} # cellule 64 m → [[a, b]]
var rg := {}
var mm: Array = [] # [proche, loin] par modèle
var rng := RandomNumberGenerator.new()
var n_max := 84; var rayon := 125.0; var pose_vue := {}
var der := Vector3.INF; var tn := 0.0; var Y := 6.28; var alarme := Vector3.INF; var ta := 0.0
func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; rng.seed = 11; Y = Reseau.V.y + 0.16
	if not World.hq: n_max = 26; rayon = 70.0
	if ZONES.size() < 11: ZONES.append_array(JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/gens.json"))) # décors de campagne (tools/world/poser_decors.py)
	var k := 0; for a: String in AN: rg[a] = [k, AN[a][0]]; k += AN[a][0]
	for i in MOD.size():
		var tx := _cuire(MOD[i], k, AN); var M: Array = []
		for l in (3 if World.hq else 2):
			var q: Dictionary = Perso.lire("%s_%d" % [MOD[i], (1 if l == 0 else 2) if World.hq else 2 + l]).surf[0]; var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_custom_data = true; m.mesh = Perso.maille(q, false); m.instance_count = 170 if World.hq else 90; m.visible_instance_count = 0; m.custom_aabb = AABB(Vector3(-6600, -300, -6600), Vector3(13200, 4600, 13200)); var mi := MultiMeshInstance3D.new(); mi.multimesh = m; mi.layers = 1 | (1 << 9)
			var s := ShaderMaterial.new(); s.shader = load("res://shaders/foule.gdshader"); mats.append(s); s.set_shader_parameter("poses", tx); s.set_shader_parameter("tete", Perso.lire(MOD[i] + "_2").J[4] + Vector3(0, 0.098, -0.004)); var v := PackedVector3Array(); for c in 16: var x: Color = Perso.BASE[c]; v.append(Vector3(x.r, x.g, x.b))
			s.set_shader_parameter("teintes", v); mi.material_override = s; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if l == 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visible = false; add_child(mi); M.append(m); m.set_meta("n", mi)
		mm.append(M)
	_graphe(); _chemins()
func _cuire(n: String, h: int, AN: Dictionary) -> ImageTexture: ## poses de toutes les animations dans une texture
	var d := Perso.lire(n + "_2"); var J: PackedVector3Array = d.J; var par: PackedInt32Array = d.par; var nb := J.size(); var D := PackedFloat32Array(); D.resize(nb * 3 * 4 * h); var o := 0
	for a: String in AN:
		var N: int = AN[a][0]; var P: float = AN[a][1] * TAU
		for i in N:
			var p := P * i / N; var q := Pose.calc(J, a, p); var R: Array[Quaternion] = q[0]; var T: Vector3 = q[1]
			if AN[a][1] > 1.0: # boucle sans à-coup
				var w := smoothstep(0.65, 1.0, float(i) / N); if w > 0.0: var q2 := Pose.calc(J, a, p - P); for j in nb: R[j] = R[j].slerp(q2[0][j], w)
				if w > 0.0: T = T.lerp(Pose.calc(J, a, p - P)[1], w)
			var G := Pose.globales(J, par, R, T)
			for j in nb:
				var X := G[j] * Transform3D(Basis.IDENTITY, -J[j]); var B := X.basis; var O := X.origin
				D[o] = B.x.x; D[o + 1] = B.y.x; D[o + 2] = B.z.x; D[o + 3] = O.x; D[o + 4] = B.x.y; D[o + 5] = B.y.y; D[o + 6] = B.z.y; D[o + 7] = O.y; D[o + 8] = B.x.z; D[o + 9] = B.y.z; D[o + 10] = B.z.z; D[o + 11] = O.z; o += 12
	return ImageTexture.create_from_image(Image.create_from_data(nb * 3, h, false, Image.FORMAT_RGBAF, D.to_byte_array()))

# --- trottoirs ---
func _graphe() -> void:
	var N := Reseau.N; var nn: int = Reseau.V.nodes.size(); var E: Array = []; for i in nn: E.append([])
	for e: Array in Reseau.V.edges:
		var a := int(e[0]); var b := int(e[1]); var d := Vector2(N[b].x - N[a].x, N[b].z - N[a].z).normalized(); E[a].append([d.angle(), b, float(e[2]), d]); E[b].append([(-d).angle(), a, float(e[2]), -d])
	var base := PackedInt32Array(); base.resize(nn)
	for i in nn:
		(E[i] as Array).sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0]); base[i] = C.size(); var k: int = E[i].size()
		for j in k: C.append(_coin(N[i], E[i][j], E[i][(j + 1) % k], k)); L.append([])
	for i in nn:
		var k: int = E[i].size()
		for j in k:
			var e: Array = E[i][j]; var m: int = e[1]; var km: int = E[m].size(); var jm := 0; for z in km: if E[m][z][1] == i: jm = z
			var dirz := 0 if absf(e[3].x) > absf(e[3].y) else 1
			if i < m: _relie(base[i] + j, base[m] + (jm - 1 + km) % km, false, dirz, e[2], false); _relie(base[i] + (j - 1 + k) % k, base[m] + jm, false, dirz, e[2], false)
			if k > 2: _relie(base[i] + (j - 1 + k) % k, base[i] + j, true, dirz, e[2], k > 3 and e[2] >= 16.0 and Vector2(N[i].x - 430.0, N[i].z - 2330.0).length() > 60.0)
func _coin(n: Vector3, u: Array, w: Array, k: int) -> Vector3:
	var a: Vector2 = u[3]; var b: Vector2 = w[3]; var oa: float = u[2] * 0.5 + 2.3; var ob: float = w[2] * 0.5 + 2.3; n.y = Y
	if k == 1: return n - Vector3(a.x, 0, a.y) * oa
	var pa := Vector2(-a.y, a.x) * oa; var pb := Vector2(b.y, -b.x) * ob; var det := a.y * b.x - a.x * b.y; var q := (pa + pb) * 0.5
	if absf(det) > 0.2: var r := pb - pa; q = a * clampf((b.x * r.y - r.x * b.y) / det, -30.0, 40.0) + pa
	return n + Vector3(q.x, 0, q.y)
func _relie(a: int, b: int, passage: bool, dz: int, w: float, feu: bool) -> void:
	if a == b: return
	if not passage: # trottoir qui recouvre une autre chaussée : ignoré
		for i in 5:
			var q := C[a].lerp(C[b], 0.12 + 0.19 * i)
			for e: Array in Reseau.V.edges: var P := Reseau.N[int(e[0])]; var Q := Reseau.N[int(e[1])]; var c := Geometry3D.get_closest_point_to_segment(Vector3(q.x, P.y, q.z), P, Q); if Vector2(c.x - q.x, c.z - q.z).length() < float(e[2]) * 0.5 - 0.3: return
	L[a].append([b, passage, dz, w, feu]); L[b].append([a, passage, dz, w, feu])
	if passage: return
	var l := C[a].distance_to(C[b]); var n := maxi(1, int(l / 30.0))
	for i in n + 1: var q := C[a].lerp(C[b], float(i) / n); var g := Vector2i(floori(q.x / 64.0), floori(q.z / 64.0)); if not cel.has(g): cel[g] = []
	for i in n + 1: var q := C[a].lerp(C[b], float(i) / n); var g := Vector2i(floori(q.x / 64.0), floori(q.z / 64.0)); if not [a, b] in cel[g]: cel[g].append([a, b])

# --- vie ---
func _neuf(p: Vector3) -> Gens: var g := Gens.new(); g.m = rng.randi() % MOD.size(); g.s = rng.randf(); g.p = p; g.v = rng.randf_range(1.15, 1.6); g.ph = rng.randf(); g.o = Vector3(rng.randf_range(-1.0, 1.0), 0, rng.randf_range(-1.0, 1.0)); gens.append(g); return g
func _naitre(p: Vector3, partout: bool) -> void:
	var an := rng.randf() * TAU; var r := rng.randf_range(6.0 if partout else 60.0, rayon); var g := Vector2i(floori((p.x + cos(an) * r) / 64.0), floori((p.z + sin(an) * r) / 64.0)); var K: Array = cel.get(g, []); if K.is_empty(): return
	var l: Array = K[rng.randi() % K.size()]; var q := C[l[0]].lerp(C[l[1]], rng.randf()); var d := q.distance_to(p); if d > rayon or (not partout and (d < 40.0 or (d < 90.0 and jeu.cam.is_position_in_frustum(q)))): return
	var h := _neuf(q); var s := rng.randi() % 2; h.a = l[s]; h.b = l[1 - s]; var w := C[h.b] - q; h.p += Vector3(h.o.x, 0, h.o.z); h.cap = atan2(-w.x, -w.z)
func _taux() -> float: var a: Atmos = jeu.main.atmos; return lerpf(1.0, 0.32, a.nightf) * (1.0 - 0.55 * clampf(a.rain * 1.5, 0.0, 1.0)) ## moins de monde dehors la nuit et sous la pluie
func _figurants(p: Vector3) -> void: ## groupes immobiles, toujours aux mêmes endroits
	var R := ceili(rayon / 64.0); var g0 := Vector2i(floori(p.x / 64.0), floori(p.z / 64.0)); var vu := {}
	for j in range(-R, R + 1):
		for i in range(-R, R + 1):
			var g := g0 + Vector2i(i, j); if not cel.has(g): continue
			vu[g] = true; if pose_vue.has(g): continue
			pose_vue[g] = true; var rd := RandomNumberGenerator.new(); rd.seed = hash(g)
			for l: Array in cel[g]:
				if rd.randf() > (0.62 if World.hq else 0.3): continue
				var a := C[l[0]]; var b := C[l[1]]; var d := (b - a).normalized(); var q := a.lerp(b, rd.randf_range(0.12, 0.88)); if Vector2i(floori(q.x / 64.0), floori(q.z / 64.0)) != g: continue
				_groupe(q, d, rd, g, -1)
	for g: Vector2i in pose_vue.keys(): if g.x < 90000 and not vu.has(g): pose_vue.erase(g) # (les places, au-delà de 90000, sont gérées juste après)
	for i in ZONES.size():
		var z: Array = ZONES[i]; var c := Vector3(z[0], z[1], z[2]); var k := Vector2i(100000 + i, 0); var d := c.distance_to(p)
		if d > rayon + 20.0: pose_vue.erase(k); continue
		if pose_vue.has(k) or not _pret_zone(c, z[3]): continue
		pose_vue[k] = true; var rd := RandomNumberGenerator.new(); rd.seed = i + 5; var n := roundi(z[4] * (2.4 if World.hq else 0.9) * _taux()) if z.size() < 6 else roundi(z[4] * (1.0 if World.hq else 0.6) * lerpf(1.0, z[5], jeu.main.atmos.nightf) * (1.0 - 0.7 * jeu.main.atmos.rain))
		while n > 0:
			var an := rd.randf() * TAU; var r: float = sqrt(rd.randf()) * z[3] * 1.25; var q := _place(c + Vector3(cos(an) * r, 0, sin(an) * r)); n -= 1; if q == Vector3.INF: continue
			if rd.randf() < 0.45: var h := _neuf(q); h.et = FLANE; h.z = i; h.cle = k; h.f = q; h.t = 0.0
			else: n -= _groupe(q, Vector3(cos(an + 1.0), 0, sin(an + 1.0)), rd, k, i) - 1
# --- promeneurs de campagne : ils suivent les chemins et le bord des petites routes, seuls, à deux, en courant, parfois avec un chien
const PRO := Vector2i(99999, 0)
var che := {} # case de 64 m → [[tracé, point]]
var pmax := 7
func _chemins() -> void:
	if not World.hq: pmax = 3
	for r: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/roads.json")):
		if r.has("dc") or r.has("br") or r.has("rond") or float(r.w) > 9.6 or r.id in ["circuit", "record", "val_tunnel"]: continue
		var P := PackedVector3Array(); var libre := PackedByteArray(); for q: Array in r.p: P.append(Vector3(q[0], q[1], q[2])); libre.append(1 if q.size() < 4 or str(q[3]) in ["", "0", "<null>"] else 0)
		var e: float = 0.45 if r.has("sent") else float(r.w) * 0.5 + (-0.5 if r.t == "dirt" else 0.55); var t := [P, libre, e]
		for i in P.size() - 1: 
			if not libre[i]: continue
			var k := Vector2i(floori(P[i].x / 64.0), floori(P[i].z / 64.0)); if not che.has(k): che[k] = []
			(che[k] as Array).append([t, i])
func _promeneurs(p: Vector3, partout: bool) -> void:
	pose_vue[PRO] = true; var n := 0; for g in gens: if g.cle == PRO: n += 1
	var but := roundi(pmax * _taux() * (0.35 if World.biome(p.x, p.z) == 1 else 1.0)); for essai in (30 if partout else 4):
		if n >= but: return
		var an := rng.randf() * TAU; var r := rng.randf_range(14.0 if partout else 55.0, rayon); var K: Array = che.get(Vector2i(floori((p.x + cos(an) * r) / 64.0), floori((p.z + sin(an) * r) / 64.0)), []); if K.is_empty(): continue
		var c: Array = K[rng.randi() % K.size()]; var P: PackedVector3Array = c[0][0]; var q := P[c[1]]; var d := q.distance_to(p); if d > rayon or d < 12.0 or (not partout and (d < 45.0 or (d < 100.0 and jeu.cam.is_position_in_frustum(q)))): continue
		var x := rng.randf(); var sens := 1 if rng.randf() < 0.5 else -1; var cote := 1.0 if rng.randf() < 0.5 else -1.0; var v := rng.randf_range(1.1, 1.5); var court := x > 0.80
		for i in (2 if x < 0.42 else 1):
			var file: bool = float(c[0][2]) > 3.2; var pl := cote * (float(c[0][2]) - (0.75 if i == 1 and not file else 0.0)); var de := (P[clampi(int(c[1]) + sens, 0, P.size() - 1)] - q).normalized() * (-1.15 if i == 1 and file else 0.0); var s := _sol(q + de + _travers(P, c[1]) * pl); if s == Vector3.INF or s.y < World.water_y(s.x, s.z) + 0.1: break
			var g := _neuf(s); g.cle = PRO; g.et = PROMENE; g.lien = c[0]; g.a = c[1]; g.b = sens; g.pl = pl; g.v = (2.9 if court else v); g.an = "course" if court else "marche"; g.o = Vector3.ZERO; n += 1; var w := P[clampi(g.a + sens, 0, P.size() - 1)] - q; g.cap = atan2(-w.x, -w.z)
			if i == 0 and x > 0.30 and rng.randf() < 0.45 and jeu.faune: g.ch = Faune.chiot(s, rng.randf())
func _travers(P: PackedVector3Array, i: int) -> Vector3: var d := P[mini(i + 1, P.size() - 1)] - P[maxi(i - 1, 0)]; d.y = 0.0; return d.normalized().cross(Vector3.UP)
func _suit(g: Gens, dt: float) -> void:
	var P: PackedVector3Array = g.lien[0]; var j := g.a + g.b
	if j < 0 or j >= P.size() or not g.lien[1][clampi(j, 0, P.size() - 1)]: g.b = -g.b; return # au bout du chemin ou devant un pont : demi-tour
	var w := P[j] + _travers(P, j) * g.pl - g.p; w.y = 0.0; if w.length() < 1.2: g.a = j; return
	if w.dot(P[j] - P[g.a]) < 0.0 and w.length() < 6.0: g.a = j; return
	g.cap = lerp_angle(g.cap, atan2(-w.x, -w.z), 1.0 - exp(-dt * 3.0)); g.an = "course" if g.v > 2.4 else "marche"; g.p += Vector3(-sin(g.cap), 0, -cos(g.cap)) * g.v * dt; g.ph = fposmod(g.ph + g.v * dt / (1.45 if g.v < 2.4 else 2.7), 1.0); g.vis -= dt
	if g.vis < 0.0: g.vis = 0.12; var s := _sol(g.p); g.f.y = s.y if s != Vector3.INF and absf(s.y - g.p.y) < 1.2 else g.p.y
	g.p.y = lerpf(g.p.y, g.f.y, 1.0 - exp(-dt * 12.0))
func _laisses() -> void:
	if jeu.faune == null: return
	var T: Array = jeu.faune.laisse; T.clear(); for g in gens: if g.ch: T.append([g.ch, g.p, g.cap, g.v if g.et == PROMENE else 0.0])
func _pret(c: Vector3) -> bool: return jeu.pos().distance_to(c) < 170.0 and _sol(c) != Vector3.INF
func _sol(q: Vector3) -> Vector3:
	var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 2.6, q + Vector3.DOWN * 5.0, 1)); return r.position if not r.is_empty() and r.normal.y > 0.8 else Vector3.INF
func _pret_zone(c: Vector3, r: float) -> bool: ## le centre d'un groupe peut être une fontaine ou un feu : un point de sol autour suffit
	if jeu.pos().distance_to(c) >= 170.0: return false
	for k in 5:
		if _sol(c + (Vector3.ZERO if k == 0 else Vector3(cos(k * 1.571), 0, sin(k * 1.571)) * r * 0.6)) != Vector3.INF: return true
	return false
static var corps: CapsuleShape3D
func _libre(p: Vector3) -> bool: ## la place d'un corps debout, sans mur ni meuble
	if corps == null: corps = CapsuleShape3D.new(); corps.radius = 0.27; corps.height = 1.35
	var q := PhysicsShapeQueryParameters3D.new(); q.shape = corps; q.transform = Transform3D(Basis.IDENTITY, p + Vector3.UP * 1.08); q.collision_mask = 1; return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()
func _place(q: Vector3) -> Vector3: ## point du sol où quelqu'un peut se tenir : ni dans un mur, ni debout sur une table ou un banc
	var s := _sol(q)
	if s == Vector3.INF or not _libre(s): return Vector3.INF
	var bas := 0
	for k in 4:
		var v := _sol(s + Vector3(cos(k * 1.571), 0, sin(k * 1.571)) * 0.9)
		if v == Vector3.INF or v.y < s.y - 0.38: bas += 1
	return s if bas < 3 else Vector3.INF
func _devant(a: Vector3, b: Vector3) -> Vector3: ## but d'une promenade, raccourci avant le premier obstacle
	var d := b - a; d.y = 0.0; var l := d.length()
	if l < 0.6: return a
	var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a + Vector3.UP * 0.8, a + Vector3.UP * 0.8 + d, 1))
	if r.is_empty(): return b
	return a + d / l * maxf(Vector2(r.position.x - a.x, r.position.z - a.z).length() - 0.6, 0.0)
func _groupe(q: Vector3, d: Vector3, rd: RandomNumberGenerator, cle: Vector2i, z: int) -> int:
	var x := rd.randf(); var n := 1 if x < 0.34 else (2 if x < 0.78 else 3); var a0 := rd.randf() * TAU; var cote := Vector3(-d.z, 0, d.x) * rd.randf_range(-0.6, 0.9)
	for i in n:
		var an := a0 + TAU * i / n; var ou := q + cote + (Vector3(sin(an), 0, cos(an)) * 0.52 if n > 1 else Vector3.ZERO)
		if z >= 0:
			ou = _place(ou)
			if ou == Vector3.INF: continue
		var g := _neuf(ou); g.et = STATIQUE; g.cle = cle; g.z = z; g.cap = an if n > 1 else rd.randf() * TAU; g.an = ("parle" if rd.randf() < 0.6 else "attente") if n > 1 else ("telephone" if rd.randf() < 0.65 else "attente"); g.s = rd.randf(); g.m = rd.randi() % MOD.size(); g.ph = rd.randf()
	return n
func ajouter(p: Vector3, vers: Vector3) -> void: ## conducteur descendu de sa voiture
	var g := _neuf(p); g.et = COURT; g.t = 1.2; g.f = (p - vers).normalized(); g.f.y = 0.0; g.an = "course"
func alerte(p: Vector3, t := 3.0) -> void: alarme = p; ta = t
func _coin_proche(p: Vector3) -> int:
	var b := -1; var bd := 1e9; var g := Vector2i(floori(p.x / 64.0), floori(p.z / 64.0))
	for j in 9: for l: Array in cel.get(g + Vector2i(j % 3 - 1, floori(j / 3.0) - 1), []): for i: int in l: var d := C[i].distance_squared_to(p); if d < bd: bd = d; b = i
	return b
# --- salles (interieur.gd) ---
var dedans := false; var plein := false; var gardes: Array[Gens] = []; var tables: Array = []
func salle(G: Array, F: Array, o: Vector3) -> void: ## remplace les passants de la rue par les habitués d'une salle ; listes vides : retour à la rue
	gens.clear(); pose_vue.clear(); der = Vector3.INF; dedans = not (G.is_empty() and F.is_empty()); jeu.traversent.clear()
	if not dedans: return
	if not plein:
		plein = true; var k := 0; for a: String in AN: k += AN[a][0]
		var T := AN.duplicate(); for a: String in AN2: T[a] = AN2[a]; rg[a] = [k, AN2[a][0] + AN2[a][2]]; k += AN2[a][0]
		for i in MOD.size(): var tx := _cuire(MOD[i], k, T); for m: MultiMesh in mm[i]: ((m.get_meta("n") as GeometryInstance3D).material_override as ShaderMaterial).set_shader_parameter("poses", tx)
	var rd := RandomNumberGenerator.new(); rd.seed = 7 + G.size()
	for i in G.size():
		if not World.hq and i % 3 == 2 and int(G[i][5]) == 0: continue # un peu moins de monde sur téléphone
		var q: Array = G[i]; var g := _neuf(o + Vector3(q[0], q[1], q[2])); g.cap = q[3]; g.an = q[4]; g.et = STATIQUE; g.cle = Vector2i.ZERO; g.m = rd.randi() % MOD.size(); g.s = float(q[5]) + rd.randf() * 0.96; g.ph = rd.randf()
	for i in F.size():
		for j in (3 if World.hq else 1):
			var C2: Array = F[i]; var l := []; for q: Array in C2: l.append(o + Vector3(q[0], 0, q[1]))
			var k := rd.randi() % l.size(); var g := _neuf((l[k] as Vector3).lerp(l[(k + 1) % l.size()], rd.randf())); g.et = RONDE; g.lien = l; g.a = (k + 1) % l.size(); g.b = 1; g.o = Vector3(rd.randf_range(-0.7, 0.7), 0, rd.randf_range(-0.7, 0.7)); g.s = (3.0 if j == 2 else (4.0 if rd.randf() < 0.55 else 0.0)) + rd.randf() * 0.96; g.v = rd.randf_range(0.85, 1.25); g.t = 0.0
func proches(p: Vector3, n: int) -> Array: ## les pieds des n personnes debout les plus proches (ombres au sol)
	var B := []; for g in gens: var d := g.p.distance_squared_to(p); if d < 200.0: B.append([d, g.p])
	B.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0]); return B.slice(0, n).map(func(x: Array) -> Vector3: return x[1])
func _ronde(g: Gens, dt: float) -> void: ## tour de la salle, avec des arrêts, en contournant le joueur
	if g.t > 0.0: g.t -= dt; g.an = "attente"; g.ph = fposmod(g.ph + dt / 8.0, 1.0); return
	var w: Vector3 = g.lien[g.a] + g.o - g.p; w.y = 0.0; if w.length() < 0.5: g.a = (g.a + 1) % g.lien.size(); g.t = rng.randf_range(1.5, 6.0) if rng.randf() < 0.35 else 0.0; return
	var j: Vector3 = g.p - jeu.joueur.global_position; j.y = 0.0; var d := j.length(); if d < 1.3: w = w.normalized() + j / maxf(d, 0.1) * (1.6 - d) * 1.4 + Vector3(j.z, 0, -j.x) / maxf(d, 0.1) * 0.7
	g.cap = lerp_angle(g.cap, atan2(-w.x, -w.z), 1.0 - exp(-dt * 4.0)); g.an = "marche"; g.p += Vector3(-sin(g.cap), 0, -cos(g.cap)) * g.v * dt; g.ph = fposmod(g.ph + g.v * dt / 1.45, 1.0)
func maj(dt: float) -> void:
	if dedans:
		dt = minf(dt, 0.1); for g in gens: if g.et == RONDE: _ronde(g, dt)
		_dessine(); return
	var p: Vector3 = jeu.pos(); dt = minf(dt, 0.1); var tp := der == Vector3.INF or der.distance_to(p) > 150.0; der = p; tn -= dt; var i := 0; var nm := 0
	if tp: gens.clear(); pose_vue.clear(); for k in 260: _naitre(p, true); if gens.size() >= n_max * _taux(): break
	if tn < 0.0 or tp:
		tn = 0.25; i = gens.size() - 1
		while i >= 0:
			var g := gens[i]; if g.p.distance_to(p) > rayon + 25.0 or (g.cle != Vector2i.MAX and g.et >= FLANE and not pose_vue.has(g.cle)): gens.remove_at(i)
			elif g.cle == Vector2i.MAX: nm += 1
			i -= 1
		if nm < n_max * _taux(): for k in 6: _naitre(p, false)
		_figurants(p); _promeneurs(p, tp)
	var D: Array = []; if jeu.veh: var v: Vehicule = jeu.veh; D.append([v.global_position, v.linear_velocity, v.global_basis, v.d.l * 0.5, v.d.la * 0.5])
	if jeu.trafic: for a: Trafic.Auto in jeu.trafic.pres_: if a.veh and (a.phys or a.v > 3.0): D.append([a.pos, a.veh.linear_velocity if a.phys else a.dir * a.v, a.X.basis, a.L * 0.5, a.veh.d.la * 0.5])
	ta -= dt; jeu.traversent.clear()
	for g in gens: _danger(g, D); _pas(g, dt); if g.et == TRAVERSE: jeu.traversent.append([g.p, Vector3(-sin(g.cap), 0, -cos(g.cap)) * g.v])
	_laisses(); _dessine()
func _dessine() -> void:
	var cp: Vector3 = jeu.cam.global_position; var av: Vector3 = -jeu.cam.global_basis.z; var nb: Array = []; var mx := (170 if World.hq else 70) if dedans else 60; var loin := 110.0 if World.hq else 42.0; var pres := 12.0 if World.hq or not dedans else 7.0; for k in MOD.size(): nb.append([0, 0, 0])
	for g in gens:
		var d := g.p.distance_to(cp); if d < 0.55: continue
		if dedans and (d > loin or d > 4.0 and av.dot(g.p + Vector3.UP - cp) < d * 0.35): continue # hors champ
		var l := 0 if d < pres else 1; var N: Array = nb[g.m]; if N[l] >= mx: continue
		var m: MultiMesh = mm[g.m][l]; var e := 0.94 + 0.11 * fposmod(g.s * 17.3, 1.0); m.set_instance_transform(N[l], Transform3D(Basis(Vector3.UP, g.cap).scaled(Vector3.ONE * e), g.p + Vector3.UP * g.h)); var a: Array = rg[g.an]; m.set_instance_custom_data(N[l], Color(a[0], -a[1] if g.et == STATIQUE or g.et == ATTEND else a[1], g.ph, g.s))
		if d < 38.0 and World.hq and N[2] < 60 and not dedans: var o: MultiMesh = mm[g.m][2]; o.set_instance_transform(N[2], m.get_instance_transform(N[l])); o.set_instance_custom_data(N[2], m.get_instance_custom_data(N[l])); N[2] += 1
		N[l] += 1
	for k in MOD.size():
		for l: int in mm[k].size(): mm[k][l].visible_instance_count = nb[k][l]; (mm[k][l].get_meta("n") as Node3D).visible = nb[k][l] > 0
func _danger(g: Gens, D: Array) -> void:
	for q: Array in D:
		var r: Vector3 = g.p - q[0]; var v: Vector3 = q[1]; var sp := v.length(); var R := maxf(12.0, sp * 1.15); if r.length_squared() > R * R: continue
		var l: Vector3 = r * q[2]; var hw: float = q[4] + 0.36; var hl: float = q[3] + 0.36
		if absf(l.x) < hw and absf(l.z) < hl and l.y > -1.6 and l.y < 2.6: l.x = hw * (1.0 if l.x > 0.0 else -1.0); var y := g.p.y; g.p = q[0] + q[2] * l; g.p.y = y; if g.et != SAUTE and sp > 2.0: _saute(g, q[2].x * signf(l.x))
		if g.et == SAUTE or sp < 3.0: continue
		var tc := r.dot(v) / (sp * sp); if tc < 0.0 or tc > 1.15: continue
		var mi := r - v * tc; mi.y = 0.0; if mi.length() < hw + 0.75: _saute(g, mi.normalized() if mi.length() > 0.15 else (q[2].x as Vector3))
	if ta > 0.0 and g.et != SAUTE and g.et != COURT and g.p.distance_to(alarme) < 22.0: g.et = COURT; g.t = rng.randf_range(2.0, 4.0); g.f = (g.p - alarme).normalized(); g.f.y = 0.0; g.an = "course"
func _saute(g: Gens, d: Vector3) -> void:
	d.y = 0.0; d = d.normalized(); var r := PhysicsRayQueryParameters3D.create(g.p + Vector3.UP, g.p + Vector3.UP + d * 3.2, 1); if not get_world_3d().direct_space_state.intersect_ray(r).is_empty(): d = -d * 0.4
	g.et = SAUTE; g.t = 0.5; g.f = d; g.an = "saut"; g.cap = atan2(-d.x, -d.z)
var ferme := false
func _vert(l: Array) -> bool: ## le passage est-il ouvert aux piétons
	if ferme: return false
	var t: float = jeu.main.atmos.time; if l[4]: var c := fmod(t + (15.0 if l[2] == 1 else 0.0), 30.0); return c > 15.6 and c < 21.0
	return true
func _pas(g: Gens, dt: float) -> void:
	match g.et:
		MARCHE, TRAVERSE:
			var c := C[g.b] + g.o; var w := c - g.p; w.y = 0.0; var l := w.length(); if l < 0.6: _arrive(g); return
			g.cap = lerp_angle(g.cap, atan2(-w.x, -w.z), 1.0 - exp(-dt * 5.0)); var v := g.v; g.an = "marche"
			if g.et == TRAVERSE: g.t -= dt; v = 2.9 if g.t < l / 1.5 else g.v * 1.1; g.an = "course" if v > 2.5 else "marche"; var m := minf(l, (C[g.a] + g.o).distance_to(g.p)); g.p.y = Y - 0.14 * smoothstep(1.6, 2.6, m)
			else: g.p.y = move_toward(g.p.y, Y, dt)
			g.p += Vector3(-sin(g.cap), 0, -cos(g.cap)) * v * dt * clampf(cos(g.cap - atan2(-w.x, -w.z)), 0.2, 1.0); g.ph = fposmod(g.ph + v * dt / (1.45 if g.an == "marche" else 2.7), 1.0)
		ATTEND:
			g.t -= dt; var w := C[g.b] - g.p; g.cap = lerp_angle(g.cap, atan2(-w.x, -w.z), 1.0 - exp(-dt * 4.0)); g.an = "attente"
			if g.t < 0.0 and _vert(g.lien) and _degage(g): g.et = TRAVERSE; g.t = 13.0
		SAUTE:
			g.t -= dt; g.p += g.f * 5.6 * dt; g.h = 0.42 * sin(PI * clampf(g.t / 0.5, 0.0, 1.0)); if g.t <= 0.0: g.h = 0.0; g.et = COURT; g.t = rng.randf_range(0.7, 1.8); g.an = "course"
		COURT:
			g.t -= dt; g.cap = lerp_angle(g.cap, atan2(-g.f.x, -g.f.z), 1.0 - exp(-dt * 8.0)); g.an = "course"; g.ph = fposmod(g.ph + 4.2 * dt / 2.7, 1.0); var q := g.p + Vector3(-sin(g.cap), 0, -cos(g.cap)) * 4.2 * dt
			g.vis -= dt; if g.vis < 0.0: g.vis = 0.2; if not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(g.p + Vector3.UP, g.p + Vector3.UP + g.f * 1.6, 1)).is_empty(): g.f = g.f.rotated(Vector3.UP, 1.2)
			g.p = q; if g.z >= 0 or g.cle == PRO: var s := _sol(g.p); if s != Vector3.INF: g.p.y = s.y
			if g.t < 0.0:
				if g.cle == PRO: g.et = PROMENE; g.vis = 0.0; return
				if g.z >= 0: g.et = FLANE; g.f = g.p; g.t = 0.0
				else: var c := _coin_proche(g.p); if c >= 0: g.a = c; g.b = c; g.et = MARCHE; g.cle = Vector2i.MAX
				if g.z < 0 and g.et != MARCHE: g.p.y = -900.0
		PROMENE: _suit(g, dt)
		FLANE: # se promène dans une zone, avec des pauses
			var w := g.f - g.p; w.y = 0.0; if w.length() < 0.5:
				g.t -= dt; g.an = "attente"; g.ph = fposmod(g.ph + dt / 8.0, 1.0)
				if g.t < 0.0: var z: Array = ZONES[g.z]; var an := rng.randf() * TAU; var r: float = sqrt(rng.randf()) * z[3]; g.f = _devant(g.p, Vector3(z[0] + cos(an) * r, g.p.y, z[2] + sin(an) * r)); g.t = rng.randf_range(1.0, 6.0)
				return
			g.cap = lerp_angle(g.cap, atan2(-w.x, -w.z), 1.0 - exp(-dt * 4.0)); g.an = "marche"; g.p += Vector3(-sin(g.cap), 0, -cos(g.cap)) * g.v * dt; g.ph = fposmod(g.ph + g.v * dt / 1.45, 1.0); g.vis -= dt
			if g.vis < 0.0: g.vis = 0.15; var s := _sol(g.p); if s != Vector3.INF and absf(s.y - g.p.y) < 0.6: g.h = 0.0; g.p.y = s.y
			else: g.f = g.p # voulu : suite du second if
func _degage(g: Gens) -> bool:
	if jeu.trafic == null: return true
	var c := (C[g.a] + C[g.b]) * 0.5
	for a: Trafic.Auto in jeu.trafic.autos: var r := c - a.pos; if r.length_squared() < 700.0 and a.v > 2.0 and r.dot(a.dir) > 0.0 and r.dot(a.dir) < a.v * 2.2 + 3.0 and (r - a.dir * r.dot(a.dir)).length() < 8.0: return false
	return true
func _arrive(g: Gens) -> void:
	var de := g.a; var o := g.b; var K: Array = []
	for l: Array in L[o]: if l[0] != de and C[o].distance_to(C[l[0]]) > 2.5: K.append(l)
	if K.is_empty(): K = L[o]
	if K.is_empty(): g.p.y = -900.0; return
	var l: Array = K[rng.randi() % K.size()]; g.a = o; g.b = l[0]; g.lien = l; g.et = ATTEND if l[1] else MARCHE; g.t = rng.randf_range(0.0, 0.8); if l[1]: g.ph = rng.randf()
