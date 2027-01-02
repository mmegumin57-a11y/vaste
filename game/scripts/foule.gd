class_name Foule extends Node3D
## Passants : marchent sur les trottoirs, traversent aux feux, discutent en groupe, s'écartent devant les voitures (jamais touchés).
static var MOD: Array[String] = _modeles()
static func _modeles() -> Array[String]: ## personnes réalistes (tools/persos/gens_reels.py) ; une sur deux au téléphone
	var L: Array[String] = ["gf01", "gm12", "gf07", "gm01", "gf21", "gm08", "gf14", "gm04", "gf06", "gm03"]; if RenderingServer.get_current_rendering_method() != "gl_compatibility": L.append_array(["gf03", "gm17", "gf09", "gm06", "gf17", "gm14", "gf13", "gm22", "gf05", "gm16"])
	return L
const AN := {"marche": [24, 1.0], "course": [20, 1.0], "attente": [40, 2.0], "parle": [40, 2.0], "telephone": [40, 2.0], "acclame": [24, 1.0], "applaudit": [16, 1.0], "banc": [8, 1.0], "saut": [4, 1.0]}
## Gestes des intérieurs, préparés à la première entrée dans une salle : images, tours, accélération (0.5 : deux fois plus vite)
const AN2 := {"garde": [16, 1.0, 0.0], "croupier": [32, 2.0, 0.0], "mise": [32, 2.0, 0.0], "boit": [32, 1.0, 0.0], "photo": [16, 1.0, 0.0], "sert": [32, 1.0, 0.5], "chante": [24, 1.0, 0.0], "joie": [16, 1.0, 0.5], "danse": [16, 1.0, 0.5], "accoude": [32, 2.0, 0.0], "joue": [32, 2.0, 0.0], "misea": [32, 2.0, 0.0], "joiea": [16, 1.0, 0.5], "boitassis": [32, 1.0, 0.0]}
static var ZONES: Array = [[100, 112.05, 436, 24, 16], [2590, 7.2, 2192, 22, 14], [812, 38.05, 1268, 26, 8], [955, 5.2, 3540, 12, 5], [2262, 98.5, 1206, 26, 9], [-2703, 104, -236, 16, 8], [760, 486, -2012, 22, 14], [2800, 677.4, -2822, 16, 6], [2450, 6.2, 2578, 9, 8], [2460, 7.0, 2320, 16, 9]]
enum { MARCHE, ATTEND, SAUTE, COURT, TRAVERSE, FLANE, STATIQUE, RONDE, PROMENE }
class Gens:
	var re: Humains.Etat = null; var sy := 0.0; var duo: Gens = null; var sd := 0.0; var tv := 0.0 # réaction en cours (humains.gd) ; sol sous les pieds ; la personne qu'il accompagne ; pas de côté
	var an_ := ""; var q0 := Color(0, 1, 0, 0); var q1 := Color(0, 1, 0, 0); var fo := 0.0 # geste d'avant, fondu avec le nouveau
	var m := 0; var s := 0.0; var p := Vector3.ZERO; var cap := 0.0; var v := 1.35; var ph := 0.0; var et := 0; var a := -1; var b := -1; var o := Vector3.ZERO; var t := 0.0; var an := "marche"; var f := Vector3.ZERO; var h := 0.0; var cle := Vector2i.MAX; var z := -1; var lien: Array = []; var vis := 0.0
	var acte: Rue.Acte = null; var te := 0.0; var vv := 0.0; var dev := 0.0; var cote := 1.0; var tm := 0.0; var blo := 0.0; var ver := false; var lum := 1.0; var tl := 0.0; var rep := Vector3.ZERO # occupation (rue.gd) ; prochaine envie ; vitesse réelle ; détour autour d'un obstacle ; temps bloqué ; place vérifiée ; au soleil ; écart entre voisins
	var ch: Faune.Bete = null; var pl := 0.0 # promeneur : son chien, son écart au milieu du chemin
var mats: Array[ShaderMaterial] = [] # pour leur dire où sont les phares du joueur
var jeu: Node
var hum: Humains
var rue: Rue
var hY := {} # hauteur de hanche par squelette
var ombres: MultiMesh
var gens: Array[Gens] = []
var C := PackedVector3Array(); var L: Array = [] # coins de trottoir et liens [coin, passage piéton, direction, largeur, feu]
var cel := {} # cellule 64 m → [[a, b]]
var rg := {}
var mm: Array = [] # [proche, loin] par modèle
var rng := RandomNumberGenerator.new()
var n_max := 84; var rayon := 125.0; var pose_vue := {}
var der := Vector3.INF; var tn := 0.0; var Y := 6.28; var alarme := Vector3.INF; var ta := 0.0
func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; rng.seed = 11; hum = Humains.new(self); rue = Rue.new(self); Y = Reseau.V.y + 0.16
	if not World.hq: n_max = 26; rayon = 70.0
	if ZONES.size() < 11: ZONES.append_array(JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/gens.json"))) # décors de campagne (tools/world/poser_decors.py)
	var k := 0; for a: String in AN: rg[a] = [k, AN[a][0]]; k += AN[a][0]
	for a: String in Humains.GESTES: rg[a] = [k, Humains.GESTES[a][0]]; k += Humains.GESTES[a][0]
	var cuit := {}; var base := AN.duplicate(); base.merge(Humains.GESTES)
	for i in MOD.size():
		var sq := MOD[i][1]; if not cuit.has(sq): cuit[sq] = _cuire(MOD[i], k, base)
		var tx: ImageTexture = cuit[sq]; var M: Array = [] # toutes les femmes ont le même squelette, tous les hommes aussi
		for l in (3 if World.hq else 2):
			var q: Dictionary = Perso.lire("%s_%d" % [MOD[i], (1 if l == 0 else 2) if World.hq else 2 + l]).surf[0]; var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_custom_data = true; m.use_colors = true; m.mesh = Perso.maille(q, false); m.instance_count = 170 if World.hq else 90; m.visible_instance_count = 0; m.custom_aabb = AABB(Vector3(-6600, -300, -6600), Vector3(13200, 4600, 13200)); var mi := MultiMeshInstance3D.new(); mi.multimesh = m; mi.layers = 1 | (1 << 9)
			var s := ShaderMaterial.new(); s.shader = load("res://shaders/foule.gdshader"); mats.append(s); s.set_shader_parameter("poses", tx); Perso.habiller(s, MOD[i], 0.9 if World.hq and l == 0 else 0.0)
			mi.material_override = s; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if l == 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visible = false; add_child(mi); M.append(m); m.set_meta("n", mi)
		mm.append(M)
	ombres = MultiMesh.new(); ombres.transform_format = MultiMesh.TRANSFORM_3D; ombres.use_custom_data = true; ombres.use_colors = true; var pl := PlaneMesh.new(); pl.size = Vector2.ONE; var so := ShaderMaterial.new(); so.shader = load("res://shaders/ombre_gens.gdshader"); so.render_priority = -2; pl.material = so; ombres.mesh = pl; ombres.instance_count = 160; ombres.visible_instance_count = 0; ombres.custom_aabb = AABB(Vector3(-6600, -300, -6600), Vector3(13200, 4600, 13200))
	var mo := MultiMeshInstance3D.new(); mo.multimesh = ombres; mo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mo); _graphe(); _chemins()
func hanche(g: Gens) -> float: return hY.get(MOD[g.m][1], 0.92) * taille(g)
static func taille(g: Gens) -> float: return 0.94 + 0.11 * fposmod(g.s * 17.3, 1.0)
func _cuire(n: String, h: int, T_: Dictionary) -> ImageTexture: ## poses de toutes les animations dans une texture
	var d := Perso.lire(n + "_2"); var J: PackedVector3Array = d.J; hY[n[1]] = J[Pose.CG].y; var par: PackedInt32Array = d.par; var nb := J.size(); var D := PackedFloat32Array(); D.resize(nb * 3 * 4 * h); var o := 0
	for a: String in T_:
		var N: int = T_[a][0]; var P: float = T_[a][1] * TAU
		for i in N:
			var p := P * i / N; var q := Humains.pose(J, par, a, p); var R: Array[Quaternion] = q[0]; var T: Vector3 = q[1]
			if T_[a][1] > 1.0: # boucle sans à-coup
				var w := smoothstep(0.65, 1.0, float(i) / N); if w > 0.0: var q2 := Humains.pose(J, par, a, p - P); for j in nb: R[j] = R[j].slerp(q2[0][j], w)
				if w > 0.0: T = T.lerp(Humains.pose(J, par, a, p - P)[1], w)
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
func _neuf(p: Vector3) -> Gens: var g := Gens.new(); g.m = rng.randi() % MOD.size(); g.s = rng.randf(); g.p = p; g.v = rng.randf_range(1.15, 1.6); g.te = rng.randf_range(2.0, 25.0); g.cote = 1.0 if rng.randf() < 0.5 else -1.0; g.tm = rng.randf() * 0.25; g.tl = rng.randf() * 0.5; g.ph = rng.randf(); g.o = Vector3(rng.randf_range(-1.0, 1.0), 0, rng.randf_range(-1.0, 1.0)); gens.append(g); return g
func _naitre(p: Vector3, partout: bool) -> void:
	var an := rng.randf() * TAU; var r := rng.randf_range(6.0 if partout else 60.0, rayon); var g := Vector2i(floori((p.x + cos(an) * r) / 64.0), floori((p.z + sin(an) * r) / 64.0)); var K: Array = cel.get(g, []); if K.is_empty(): return
	var l: Array = K[rng.randi() % K.size()]; var q := C[l[0]].lerp(C[l[1]], rng.randf()); var d := q.distance_to(p); if d > rayon or (not partout and (d < 40.0 or (d < 90.0 and jeu.cam.is_position_in_frustum(q)))): return
	var h := _neuf(q); var s := rng.randi() % 2; h.a = l[s]; h.b = l[1 - s]; var w := C[h.b] - q; h.p += Vector3(h.o.x, 0, h.o.z); h.cap = atan2(-w.x, -w.z)
	if rng.randf() < 0.05 and jeu.main.atmos.nightf < 0.6: h.v = rng.randf_range(2.6, 3.1); return # joggeur
	if rng.randf() < 0.3: var c := _neuf(h.p - w.normalized().cross(Vector3.UP) * 0.72); c.a = h.a; c.b = h.b; c.o = h.o; c.cap = h.cap; c.v = h.v; c.duo = h # deux personnes qui marchent ensemble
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
			var an := rd.randf() * TAU; var r: float = sqrt(rd.randf()) * z[3] * 1.25; var q := _sol(c + Vector3(cos(an) * r, 0, sin(an) * r)); n -= 1; if q == Vector3.INF: continue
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
	var cw := voie(g, atan2(-w.x, -w.z), 1.7, dt); if g.blo > 3.0: g.blo = 0.0; g.b = -g.b; g.tm = 0.0; return # glissière, muret : il les longe, ou revient sur ses pas
	g.cap = lerp_angle(g.cap, cw, 1.0 - exp(-dt * (3.0 if g.dev == 0.0 else 6.0))); g.an = "course" if g.v > 2.4 else "marche"; g.vv = move_toward(g.vv, g.v * clampf(cos(g.cap - cw), 0.3, 1.0), dt * 3.0) * frein(g); g.p += Vector3(-sin(g.cap), 0, -cos(g.cap)) * g.vv * dt; g.ph = fposmod(g.ph + g.vv * dt / (1.45 if g.v < 2.4 else 2.7), 1.0); g.vis -= dt
	if g.vis < 0.0: g.vis = 0.12; var s := _sol(g.p); g.f.y = s.y if s != Vector3.INF and absf(s.y - g.p.y) < 1.2 else g.p.y
	g.p.y = lerpf(g.p.y, g.f.y, 1.0 - exp(-dt * 12.0))
func _laisses() -> void:
	if jeu.faune == null: return
	var T: Array = jeu.faune.laisse; T.clear(); for g in gens: if g.ch: T.append([g.ch, g.p, g.cap, g.vv if g.et == PROMENE else 0.0])
func _pret(c: Vector3) -> bool: return jeu.pos().distance_to(c) < 170.0 and _sol(c) != Vector3.INF
func _pret_zone(c: Vector3, r: float) -> bool: ## le centre d'un groupe peut être une fontaine ou un feu : un point de sol autour suffit
	if jeu.pos().distance_to(c) >= 170.0: return false
	for k in 5:
		if _sol(c + (Vector3.ZERO if k == 0 else Vector3(cos(k * 1.571), 0, sin(k * 1.571)) * r * 0.6)) != Vector3.INF: return true
	return false
func _sol(q: Vector3) -> Vector3:
	var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 2.6, q + Vector3.DOWN * 5.0, 1)); return r.position if not r.is_empty() and r.normal.y > 0.8 else Vector3.INF
func _groupe(q: Vector3, d: Vector3, rd: RandomNumberGenerator, cle: Vector2i, z: int) -> int:
	if rd.randf() < 0.10 and jeu.main.atmos.nightf < 0.5:
		for i in 2: var g := _neuf(q + d * (1.3 if i else -1.3)); g.et = Rue.VIT; g.cle = cle; g.z = z; g.m = rd.randi() % MOD.size(); g.cap = atan2(-d.x, -d.z) + (0.0 if i == 0 else PI); g.acte = Rue.Acte.new(); g.acte.k = Rue.PHOTO; g.acte.ph = i
		return 2
	var x := rd.randf(); var n := 1 if x < 0.34 else (2 if x < 0.78 else 3); var a0 := rd.randf() * TAU; var cote := Vector3(-d.z, 0, d.x) * rd.randf_range(-0.6, 0.9)
	for h in gens: if h.et >= FLANE and h.p.distance_squared_to(q + cote) < 2.9: return n # la place est prise
	for i in n:
		var an := a0 + TAU * i / n; var g := _neuf(q + cote + (Vector3(sin(an), 0, cos(an)) * 0.52 if n > 1 else Vector3.ZERO)); g.et = STATIQUE; g.cle = cle; g.z = z; g.cap = an if n > 1 else rd.randf() * TAU; g.an = ("parle" if rd.randf() < 0.6 else "attente") if n > 1 else ("telephone" if rd.randf() < 0.65 else "attente"); g.s = rd.randf(); g.m = rd.randi() % MOD.size(); g.ph = rd.randf()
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
		plein = true; var k := 0; var T := AN.duplicate(); T.merge(Humains.GESTES); for a: String in T: k += T[a][0]
		for a: String in AN2: T[a] = AN2[a]; rg[a] = [k, AN2[a][0] + AN2[a][2]]; k += AN2[a][0]
		var cuit := {}; for i in MOD.size():
			var sq := MOD[i][1]; if not cuit.has(sq): cuit[sq] = _cuire(MOD[i], k, T)
			var tx: ImageTexture = cuit[sq]; for m: MultiMesh in mm[i]: ((m.get_meta("n") as GeometryInstance3D).material_override as ShaderMaterial).set_shader_parameter("poses", tx)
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
func _dessine_salle() -> void: ## les habitués d'une salle, sans ce qui est hors champ
	var cp: Vector3 = jeu.cam.global_position; var av: Vector3 = -jeu.cam.global_basis.z; var nb: Array = []; var mx := 170 if World.hq else 70; var loin := 110.0 if World.hq else 42.0; var pres := 12.0 if World.hq else 7.0; for k in MOD.size(): nb.append([0, 0, 0])
	for g in gens:
		var d := g.p.distance_to(cp); if d < 0.55 or d > loin or d > 4.0 and av.dot(g.p + Vector3.UP - cp) < d * 0.35: continue
		var l := 0 if d < pres else 1; var N: Array = nb[g.m]; if N[l] >= mx: continue
		var m: MultiMesh = mm[g.m][l]; var a: Array = rg[g.an]; m.set_instance_transform(N[l], Transform3D(Basis(Vector3.UP, g.cap).scaled(Vector3.ONE * taille(g)), g.p + Vector3.UP * g.h)); m.set_instance_custom_data(N[l], Color(a[0], -a[1] if g.et == STATIQUE else a[1], g.ph, g.s)); m.set_instance_color(N[l], Color(0, 1, 0, 0)); N[l] += 1
	ombres.visible_instance_count = 0
	for k in MOD.size():
		for l: int in mm[k].size(): mm[k][l].visible_instance_count = nb[k][l]; (mm[k][l].get_meta("n") as Node3D).visible = nb[k][l] > 0
func maj(dt: float) -> void:
	if dedans:
		dt = minf(dt, 0.1); for g in gens: if g.et == RONDE: _ronde(g, dt)
		_dessine_salle(); return
	var p: Vector3 = jeu.pos(); dt = minf(dt, 0.1); var tp := der == Vector3.INF or der.distance_to(p) > 150.0; der = p; tn -= dt; var i := 0; var nm := 0; hum.maj(dt)
	if tp: gens.clear(); pose_vue.clear(); rue.maj(0.0, p, true); for k in 260: _naitre(p, true); if gens.size() >= n_max * _taux(): break
	if tn < 0.0 or tp:
		tn = 0.25; i = gens.size() - 1
		while i >= 0:
			var g := gens[i]; if g.p.distance_to(p) > rayon + 25.0 or (g.cle != Vector2i.MAX and g.et >= FLANE and not (rue.vus.has(Vector2i(g.cle.x - 200000, g.cle.y)) if g.cle.x > 150000 else pose_vue.has(g.cle))): gens.remove_at(i)
			elif g.cle == Vector2i.MAX: nm += 1
			i -= 1
		if nm < n_max * _taux(): for k in 6: _naitre(p, false)
		_figurants(p); _promeneurs(p, tp)
	if not tp: rue.maj(dt, p, false)
	var D: Array = []; if jeu.veh and jeu.courses.etat == "": var v: Vehicule = jeu.veh; D.append([v.global_position, v.linear_velocity, v.global_basis, v.d.l * 0.5, v.d.la * 0.5, false])
	if jeu.trafic: for a: Trafic.Auto in jeu.trafic.pres_: if a.veh and (a.phys or a.v > 3.0): D.append([a.pos, a.veh.linear_velocity if a.phys else a.dir * a.v, a.X.basis, a.L * 0.5, a.veh.d.la * 0.5, not a.phys])
	ta -= dt; jeu.traversent.clear(); var cp: Vector3 = jeu.cam.global_position; var nb: Array = []; for k in MOD.size(): nb.append([0, 0, 0])
	tg -= dt; if tg < 0.0 or tp:
		tg = 0.1; gr.clear()
		for g in gens: var k := Vector2i(floori(g.p.x / 4.0), floori(g.p.z / 4.0)); if not gr.has(k): gr[k] = []
		for g in gens: gr[Vector2i(floori(g.p.x / 4.0), floori(g.p.z / 4.0))].append(g)
	_corps(dt); _laisses()
	var nv := 14; var no := 0; var sd: Vector3 = jeu.main.atmos.sd; var lo := clampf(1.7 * Vector2(sd.x, sd.z).length() / maxf(sd.y, 0.05), 0.15, 5.0); var fs: float = 0.55 * smoothstep(0.03, 0.16, sd.y) * (1.0 - jeu.main.atmos.rain) * (1.0 - jeu.main.atmos.nightf); var bo := Basis(Vector3.UP, atan2(sd.x, sd.z)); var es := get_world_3d().direct_space_state
	pair = (pair + 1) % 3; var rg_ := 0
	for g in gens:
		rg_ += 1; if not g.ver and nv > 0 and g.p.distance_squared_to(p) < 8100.0 and jeu.main.sol.pret(g.p): nv -= 1; _verifie(g)
		_danger(g, D)
		if g.et != STATIQUE and (g.et == SAUTE or g.p.distance_squared_to(cp) < 3600.0): _pas(g, dt)
		elif g.et != STATIQUE and (rg_ + pair) % 3 == 0: _pas(g, dt * 3.0) # au-delà de 60 m, une image sur trois suffit
		if g.et == TRAVERSE or (g.re and g.h > -100.0 and (g.re.k == Humains.CONDUC or g.re.et == TRAVERSE)): jeu.traversent.append([g.p, Vector3(-sin(g.cap), 0, -cos(g.cap)) * (g.v if g.et == TRAVERSE else 0.0)])
		var d := g.p.distance_to(cp); if d < 0.55: continue
		var l := 0 if d < 12.0 else 1; var N: Array = nb[g.m]; if N[l] >= 60: continue
		var m: MultiMesh = mm[g.m][l]; var e := taille(g); m.set_instance_transform(N[l], Transform3D(Basis(Vector3.UP, g.cap).scaled(Vector3.ONE * e), g.p + Vector3.UP * g.h)); var a: Array = rg[g.an]; var cu := Color(a[0], -a[1] if g.et == STATIQUE or g.et == ATTEND else a[1], g.ph, g.s); m.set_instance_custom_data(N[l], cu)
		if g.an != g.an_: # le nouveau geste remplace l'ancien en douceur
			if g.an_ != "": g.fo = 1.0; g.q0 = g.q1
			g.an_ = g.an
		g.q1 = cu; g.fo = maxf(g.fo - dt / 0.32, 0.0); g.q0.a = smoothstep(0.0, 1.0, g.fo); m.set_instance_color(N[l], g.q0)
		if d < 38.0 and World.hq and N[2] < 60: var o: MultiMesh = mm[g.m][2]; o.set_instance_transform(N[2], m.get_instance_transform(N[l])); o.set_instance_custom_data(N[2], cu); o.set_instance_color(N[2], g.q0); N[2] += 1
		N[l] += 1
		if d > (34.0 if World.hq else 0.0) and d < (95.0 if World.hq else 55.0) and no < 160 and g.h > -5.0: # ombre légère, là où la vraie ne va pas
			g.tl -= dt; if g.tl < 0.0: g.tl = 0.7; g.lum = 1.0 if fs > 0.01 and es.intersect_ray(PhysicsRayQueryParameters3D.create(g.p + Vector3.UP * 1.2, g.p + Vector3.UP * 1.2 + sd * 70.0, 1)).is_empty() else 0.0
			var fd := (smoothstep(34.0, 38.0, d) if World.hq else 1.0) * (1.0 - smoothstep(0.8, 1.0, d / (95.0 if World.hq else 55.0))); ombres.set_instance_transform(no, Transform3D(bo, g.p + Vector3.UP * 0.02)); ombres.set_instance_custom_data(no, Color(lo * (0.75 if g.h < -0.2 else 1.0), fs * g.lum * fd, fd * (0.4 if g.h < -0.2 or g.et == SAUTE else 0.8), 0.0)); no += 1
	ombres.visible_instance_count = no
	for k in MOD.size():
		for l: int in mm[k].size(): mm[k][l].visible_instance_count = nb[k][l]; (mm[k][l].get_meta("n") as Node3D).visible = nb[k][l] > 0
func _danger(g: Gens, D: Array) -> void:
	for q: Array in D:
		var r: Vector3 = g.p - q[0]; var v: Vector3 = q[1]; var sp := v.length(); var R := maxf(12.0, sp * 1.15); if r.length_squared() > R * R: continue
		var l: Vector3 = r * q[2]; var hw: float = q[4] + 0.36; var hl: float = q[3] + 0.36
		if absf(l.x) < hw and absf(l.z) < hl and l.y > -1.6 and l.y < 2.6: l.x = hw * (1.0 if l.x > 0.0 else -1.0); var y := g.p.y; g.p = g.p.move_toward(q[0] + q[2] * l, 0.12 if sp < 2.0 else 9.0); g.p.y = y; if g.et != SAUTE and sp > 2.0 and not (g.re and g.re.k == Humains.CONDUC): hum.danger(g, q, 0.5, q[2].x * signf(l.x) * absf(hw - 0.36), minf(sp, 6.9))
		if g.et == SAUTE or sp < 3.0 or (g.re and g.re.k == Humains.CONDUC): continue
		var tc := r.dot(v) / (sp * sp); if tc < 0.0 or tc > (0.5 if q[5] else 1.25): continue # la circulation normale freine toute seule
		var mi := r - v * tc; mi.y = 0.0; if mi.length() < hw + (0.0 if q[5] else 0.35) and hum.danger(g, q, tc, mi, sp): _saute(g, mi.normalized() if mi.length() > 0.15 else (q[2].x as Vector3))
	if ta > 0.0 and g.et != SAUTE and g.et != COURT and g.p.distance_to(alarme) < 22.0: g.et = COURT; g.t = rng.randf_range(2.0, 4.0); g.f = (g.p - alarme).normalized(); g.f.y = 0.0; g.an = "course"
func _saute(g: Gens, d: Vector3) -> void:
	d.y = 0.0; d = d.normalized(); var r := PhysicsRayQueryParameters3D.create(g.p + Vector3.UP, g.p + Vector3.UP + d * 3.2, 1); if not get_world_3d().direct_space_state.intersect_ray(r).is_empty(): d = -d * 0.4
	g.re = null; g.et = SAUTE; g.t = 0.5; g.f = d; g.an = "saut"; g.cap = atan2(-d.x, -d.z)
var pair := 0
var solides: Array[StaticBody3D] = []
func _corps(dt: float) -> void: ## à pied, Rato ne traverse personne : six corps solides suivent les gens les plus proches ; bousculé, on se retourne
	var on: bool = jeu.veh == null and jeu.joueur.visible; var p: Vector3 = jeu.joueur.global_position; var P: Array = []
	if solides.is_empty():
		for i in 6: var b := StaticBody3D.new(); b.collision_layer = 64; b.collision_mask = 0; b.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var c := CollisionShape3D.new(); var f := CapsuleShape3D.new(); f.radius = 0.20; f.height = 1.7; c.shape = f; c.position.y = 0.87; b.add_child(c); add_child(b); solides.append(b)
	if on:
		var ci := floori(p.x / 4.0); var cj := floori(p.z / 4.0)
		for q in 9: for g: Gens in gr.get(Vector2i(ci + q % 3 - 1, cj + q / 3 - 1), []): var d := g.p.distance_to(p); if d < 3.0 and g.h > -5.0 and g.et != SAUTE: P.append([d, g])
		P.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in 6: solides[i].global_position = P[i][1].p if i < P.size() else Vector3(0, -900, 0)
	if P.is_empty() or P[0][0] > 0.62: return
	var g: Gens = P[0][1]; var v: Vector3 = jeu.joueur.velocity; v.y = 0.0; if v.length() < 1.2: v = jeu.joueur.vouloir * 1.5
	var w := (g.p - p) * Vector3(1, 0, 1); if v.length() < 1.0 or v.dot(w) < 0.0 or (g.re and g.re.k != Humains.FIXE) or (g.acte and g.acte.k in [Rue.BANC, Rue.JONGLE]): return
	if g.re: # il s'efface d'un pas de côté
		var c := v.normalized().cross(Vector3.UP); if c.dot(w) < 0.0: c = -c
		if _passe(g.p, atan2(-c.x, -c.z), 0.3) < 0.9: c = -c
		if _passe(g.p, atan2(-c.x, -c.z), 0.3) > 0.9: g.p += c * 1.3 * dt; g.an = "pietine"; g.ph = fposmod(g.ph + dt / 0.9, 1.0)
		return
	var n := w.normalized(); if _passe(g.p, atan2(-n.x, -n.z), 0.4) > 0.9: g.p += n * minf(v.length(), 2.5) * dt * 0.8
	var e := hum._prend(g, Humains.FIXE, rng.randf_range(1.2, 2.4), p); e.an = "proteste" if v.length() > 4.0 else "attente"
var ferme := false
func _vert(l: Array) -> bool: ## le passage est-il ouvert aux piétons
	if ferme: return false
	var t: float = jeu.main.atmos.time; if l[4]: var c := fmod(t + (15.0 if l[2] == 1 else 0.0), 30.0); return c > 15.6 and c < 21.0
	return true
func _suit_duo(g: Gens, dt: float) -> bool: ## marche à côté de l'autre
	var h := g.duo; if h.et > TRAVERSE or h.et == SAUTE or h.et == COURT or h.p.y < -100.0 or h.p.distance_to(g.p) > 5.0: g.duo = null; g.a = h.a; g.b = h.b; g.lien = h.lien; g.et = MARCHE; return false
	var c := h.p - Vector3(-sin(h.cap), 0, -cos(h.cap)).cross(Vector3.UP) * 0.72; g.tm -= dt; if g.tm < 0.0: g.tm = 0.2; g.dev = 0.0 if _passe(h.p, h.cap - PI * 0.5, 0.75) > 0.95 and _passe(c, h.cap, 1.2) > 0.95 else 1.0
	if g.dev != 0.0: c = h.p - Vector3(-sin(h.cap), 0, -cos(h.cap)) * 0.85 # trop étroit à deux : il passe derrière
	var w := c - g.p; w.y = 0.0; g.a = h.a; g.b = h.b; g.lien = h.lien; g.et = h.et; g.t = h.t
	if h.et == ATTEND or w.length() < 0.06: g.an = h.an; g.cap = lerp_angle(g.cap, h.cap, 1.0 - exp(-dt * 4.0)); g.ph = fposmod(g.ph + (h.v * dt / 1.45 if h.et != ATTEND else 0.0), 1.0); return true
	var v := minf(w.length() / 0.35, 3.0 if h.an == "course" else 1.9); var cm := atan2(-w.x, -w.z); if _passe(g.p, cm, 0.3) < 0.9: g.dev = 1.0; g.tm = 0.6; cm = voie_(g.p, cm); w = Vector3(-sin(cm), 0, -cos(cm)) * w.length()
	g.cap = lerp_angle(g.cap, lerp_angle(h.cap, atan2(-w.x, -w.z), clampf(w.length() * 0.6, 0.0, 0.7)), 1.0 - exp(-dt * 6.0)); g.p += w.normalized() * minf(v * dt, w.length()); g.p.y = h.p.y; g.an = h.an; g.ph = fposmod(g.ph + v * dt / (1.45 if g.an == "marche" else 2.7), 1.0); return true
func occupe_mur(q: Vector3) -> bool: ## quelqu'un debout ici toucherait-il un mur ou un meuble ?
	forme.shape = corps; forme.transform.origin = q + Vector3.UP * 0.98; forme.collision_mask = 1 | Piquets.SOUPLE | Piquets.LAMPADAIRE; return not get_world_3d().direct_space_state.intersect_shape(forme, 1).is_empty()
func perche(q: Vector3) -> bool: ## debout sur une table, un banc, une caisse ? le sol tombe tout autour
	var n := 0; for i in 6: var s := _sol(q + Vector3(cos(i * PI / 3.0), 0, sin(i * PI / 3.0)) * (0.7 if i % 2 else 1.3)); if s != Vector3.INF and s.y < q.y - 0.25: n += 1
	return n >= 3
static var corps: CapsuleShape3D = _capsule(0.19, 1.3)
static var boule: CapsuleShape3D = _capsule(0.22, 1.1)
static func _capsule(r: float, h: float) -> CapsuleShape3D: var c := CapsuleShape3D.new(); c.radius = r; c.height = h; return c
var forme := PhysicsShapeQueryParameters3D.new()
func _verifie(g: Gens) -> void: ## placé avant que le décor soit là : on le sort des murs et des meubles
	g.ver = true; if g.et == REAGIT_ or not (occupe_mur(g.p) or perche(g.p)): return
	for i in range(1, 15):
		var q := g.p + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * (0.5 + i * 0.17); var s := _sol(q); if s == Vector3.INF or absf(s.y - g.p.y) > (1.1 if g.z >= 0 else 0.4) or occupe_mur(s) or perche(s): continue
		g.p.x = q.x; g.p.z = q.z; if g.z >= 0: g.p.y = s.y
		if g.et == FLANE: g.f = g.p
		return
	g.p.y = -900.0
const REAGIT_ := Humains.REAGIT
func _passe(p: Vector3, c: float, l: float) -> float: ## part du chemin libre dans cette direction
	forme.shape = boule; forme.transform.origin = p + Vector3.UP * 0.92; forme.motion = Vector3(-sin(c), 0, -cos(c)) * l; forme.collision_mask = 1 | Piquets.SOUPLE | Piquets.LAMPADAIRE; var r := get_world_3d().direct_space_state.cast_motion(forme); forme.motion = Vector3.ZERO; return r[0] if r.size() else 1.0
func voie_(p: Vector3, c: float) -> float: ## direction libre la plus proche de c
	for a: float in [0.5, -0.5, 1.0, -1.0, 1.5, -1.5]: if _passe(p, c + a, 0.4) > 0.9: return c + a
	return c + PI
func voie(g: Gens, c: float, l: float, dt: float) -> float: ## cap à suivre pour aller vers c sans toucher un mur ni un meuble ; garde le même côté tant qu'il contourne
	g.tm -= dt; if g.tm > 0.0: return c + g.dev
	var d2 := g.p.distance_squared_to(jeu.pos()); g.tm = 0.18 if d2 < 1600.0 else 0.45; if d2 > 6400.0: g.dev = 0.0; return c
	if _passe(g.p, c, l) > 0.96: g.dev = move_toward(g.dev, 0.0, 0.5); g.blo = maxf(g.blo - 0.3, 0.0); return c + g.dev
	var best := 0.0; var bv := -1.0
	for a: float in [0.35, 0.7, 1.05, 1.4, 1.85]:
		for s: float in [g.cote, -g.cote]:
			var v := _passe(g.p, c + a * s, 1.25); if v > 0.96: g.dev = a * s; g.cote = s; g.blo += g.tm * (0.25 if a < 1.2 else 1.0); return c + g.dev
			if v > bv: bv = v; best = a * s
	g.dev = best; g.blo += g.tm * 2.0; if occupe_mur(g.p): g.ver = false # coincé dans quelque chose
	return c + g.dev
func frein(g: Gens) -> float: return 1.0 if g.dev == 0.0 or _passe(g.p, g.cap, 0.30) > 0.9 else 0.0 ## pendant un détour : il finit de tourner avant d'avancer
var gr := {}; var tg := 0.0 # voisinage : carré de 4 m → passants, refait dix fois par seconde
func _evite(g: Gens, dt: float) -> void: ## contourne les gens arrêtés, ceux d'en face, le joueur à pied et sa voiture garée
	g.tv -= dt; if g.tv > 0.0: return
	g.tv = rng.randf_range(0.2, 0.3); g.sd = 0.0; if g.p.distance_squared_to(jeu.pos()) > 1600.0: return # de loin, ça ne se voit pas
	var f := ((C[g.b] + g.o if g.et == MARCHE else g.f) - g.p) * Vector3(1, 0, 1); f = f.normalized() if f.length() > 0.8 else Vector3(-sin(g.cap), 0, -cos(g.cap)); var r := f.cross(Vector3.UP); var but := 0.0; var bd := 3.4; g.rep = Vector3.ZERO; var som := 0.0; var nb := 0
	var ci := floori(g.p.x / 4.0); var cj := floori(g.p.z / 4.0); var K: Array = []; for q in 9: K.append_array(gr.get(Vector2i(ci + q % 3 - 1, cj + q / 3 - 1), []))
	for h: Gens in K: # vu depuis sa route, pas depuis son cap du moment : il garde son détour jusqu'à les avoir dépassés
		if h == g or h == g.duo or h.duo == g or absf(h.p.x - g.p.x) > 3.4 or absf(h.p.z - g.p.z) > 3.4: continue
		var w := h.p - g.p; var d2 := w.x * w.x + w.z * w.z; if d2 < 0.55 and absf(w.y) < 1.5: g.rep += Vector3(-w.x, 0, -w.z).normalized() * (0.75 - sqrt(d2)) * 1.8 if d2 > 0.0001 else r * 0.5
		var s := w.dot(f); var l := w.dot(r); if s < -0.15 or absf(l) > 0.85: continue
		if s > bd + 1.0: continue
		bd = minf(bd, s); som += l; nb += 1
	if nb > 0: var k := clampf(1.0 - (bd - 1.2) / 3.0, 0.35, 1.0); but = (-1.0 if som > 0.12 * nb else 1.0) * k # à égalité, chacun part à sa droite
	var j: Vector3 = jeu.pos() - g.p; var ray := 0.7 if jeu.veh == null else 1.9; var sj := j.dot(f); var lj := j.dot(r); if absf(j.y) < 2.0 and sj > 0.0 and sj < ray + 2.2 and absf(lj) < ray: but = (-1.0 if lj > 0.0 else 1.0) * (1.0 if ray < 1.0 else 1.6)
	g.sd = but
func _pas(g: Gens, dt: float) -> void:
	if g.et == Humains.REAGIT: hum.pas(g, dt); return
	if g.et == Rue.VIT: rue.pas(g, dt); return
	if g.duo and _suit_duo(g, dt): return
	if g.et == MARCHE or g.et == ATTEND or g.et == FLANE:
		_evite(g, dt); if g.rep != Vector3.ZERO and _passe(g.p, atan2(-g.rep.x, -g.rep.z), 0.15) > 0.9: g.p += g.rep.limit_length(0.6) * dt
		if g.et != ATTEND: g.te -= dt; if g.te < 0.0 and g.p.distance_squared_to(jeu.pos()) < 3600.0 and jeu.main.sol.pret(g.p): rue.envie(g); if g.et == Rue.VIT: g.vv = 0.0; return
	match g.et:
		MARCHE, TRAVERSE:
			var c := C[g.b] + g.o; var w := c - g.p; w.y = 0.0; var l := w.length(); if l < 0.6: _arrive(g); return
			if g.et == MARCHE and g.sd != 0.0 and l > 2.0: w = w.normalized() + w.normalized().cross(Vector3.UP) * g.sd
			var cw := atan2(-w.x, -w.z); if g.et == MARCHE: cw = voie(g, cw, minf(l, 1.7), dt); if g.blo > 3.0: g.blo = 0.0; var z := g.a; g.a = g.b; g.b = z; g.cote = -g.cote; return # vraiment bouché : demi-tour
			g.cap = lerp_angle(g.cap, cw, 1.0 - exp(-dt * 5.0)); var v: float = g.v * (1.0 + 0.35 * jeu.main.atmos.rain); g.an = "marche" if g.v < 2.3 else "course" # sous la pluie, on presse le pas
			if g.et == TRAVERSE: g.t -= dt; v = g.v * 1.1 if g.t > l / (g.v * 1.1) else (maxf(g.v * 1.1, 1.9) if g.t > 3.5 else 2.9); g.an = "course" if v > 2.5 else (_merci(g) if g.s > 0.45 else "marche"); var m := minf(l, (C[g.a] + g.o).distance_to(g.p)); g.p.y = Y - 0.14 * smoothstep(1.6, 2.6, m)
			else: g.p.y = move_toward(g.p.y, Y, dt)
			v *= clampf(cos(g.cap - cw), 0.2, 1.0) * (frein(g) if g.et == MARCHE else 1.0); if v < 0.01: g.vv = 0.0
			g.vv = move_toward(g.vv, v, dt * 2.6); v = g.vv; if v < 2.0 and g.an == "course": g.an = "marche"
			g.p += Vector3(-sin(g.cap), 0, -cos(g.cap)) * v * dt; g.ph = fposmod(g.ph + v * dt / (2.7 if g.an == "course" else 1.45), 1.0)
		ATTEND:
			g.t -= dt; g.vv = 0.0; var w := C[g.b] - g.p; g.cap = lerp_angle(g.cap, atan2(-w.x, -w.z), 1.0 - exp(-dt * 4.0)); g.an = "attente"
			if g.t < 0.0 and _vert(g.lien) and _degage(g): g.et = TRAVERSE; g.t = 13.0
		SAUTE:
			g.t -= dt; g.p += g.f * 5.0 * dt; g.h = 0.20 * sin(PI * clampf(g.t / 0.5, 0.0, 1.0)); if g.t <= 0.0: g.h = 0.0; g.et = COURT; g.t = 0.0; hum.apres(g, jeu.pos())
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
				g.t -= dt; g.vv = 0.0; g.an = "attente"; g.ph = fposmod(g.ph + dt / 8.0, 1.0)
				if g.t < 0.0: var z: Array = ZONES[g.z]; var an := rng.randf() * TAU; var r: float = sqrt(rng.randf()) * z[3]; g.f = Vector3(z[0] + cos(an) * r, g.p.y, z[2] + sin(an) * r); if gens.any(func(h: Gens) -> bool: return h != g and absf(h.p.x - g.f.x) < 0.9 and absf(h.p.z - g.f.z) < 0.9): g.f = g.p; g.t = 0.1; return
				if g.t < 0.0: g.t = rng.randf_range(1.0, 6.0)
				return
			if g.sd != 0.0 and w.length() > 1.5: w = w.normalized() + w.normalized().cross(Vector3.UP) * g.sd
			var cw := voie(g, atan2(-w.x, -w.z), minf(w.length(), 1.7), dt); if g.blo > 1.5: g.blo = 0.0; g.f = g.p; g.t = rng.randf_range(0.5, 2.0); return
			g.cap = lerp_angle(g.cap, cw, 1.0 - exp(-dt * 4.0)); g.an = "marche"; g.vv = move_toward(g.vv, minf(g.v, 1.7) * clampf(cos(g.cap - cw), 0.2, 1.0), dt * 2.6) * frein(g); g.p += Vector3(-sin(g.cap), 0, -cos(g.cap)) * g.vv * dt; g.ph = fposmod(g.ph + g.vv * dt / 1.45, 1.0); g.vis -= dt
			if g.vis < 0.0:
				g.vis = 0.15; var s := _sol(g.p)
				if s != Vector3.INF and absf(s.y - g.p.y) < 0.6: g.h = 0.0; g.p.y = s.y
				else: g.f = g.p
func _merci(g: Gens) -> String: ## le joueur s'est arrêté pour le laisser passer : un signe de la main
	if jeu.veh == null or absf(jeu.veh.vit) > 1.0: return "marche"
	var r: Vector3 = g.p - jeu.veh.global_position; var B: Basis = jeu.veh.global_basis; if r.length_squared() > 170.0 or r.dot(-B.z) < 1.5 or absf(r.dot(B.x)) > 1.3: return "marche"
	return "salue" if r.dot(Vector3(-sin(g.cap), 0, -cos(g.cap)).cross(Vector3.UP)) < 0.0 else "salueg"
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
