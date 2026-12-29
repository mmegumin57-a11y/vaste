class_name Exploration extends Node3D
## Explorer et en être récompensé : lieux à découvrir, coffres, longues-vues et balades à bord (télécabine, bobsleigh, barque, train, grande roue).
const VivantV3 := preload("res://scripts/vivant_v3.gd")
const GAIN_COFFRE := [[600, 0], [1500, 20], [3500, 60]] # crédits, éclats : commun, rare, unique
const RANGS := [[0, "Promeneur"], [10, "Voyageur"], [30, "Éclaireur"], [70, "Cartographe"], [130, "Grand explorateur"], [200, "Légende de Vaste"]]
const ZONES := {"ile": "Îles du large", "val": "Val des Pétales", "cendre": "Champs de Cendre", "sel": "Désert de Sel", "riz": "Rizières de Céladon", "delta": "Delta de la Sylve", "landes": "Landes d’Argent"}
const C_LIEU := Color(0.93, 0.66, 0.20); const C_SECRET := Color(0.16, 0.62, 0.58); const C_FLOU := Color(0.36, 0.39, 0.45)
var jeu: Node
var lieux: Array[Dictionary] = [] # {n nom, p place, r rayon, k icône, t phrase, z région, s secret}
var coffres: Array = [] # [place, angle, genre, grand lieu, clé]
var vues: Array = [] # [place, angle]
var balades: Array[Dictionary] = []
var d: Dictionary # partie enregistrée : l lieux trouvés, c coffres ouverts, v lieux aperçus à la longue-vue, z récompenses de région et de grand lieu
var sur := {} # nom → repère de carte
var tc := 0.0
var piece := {} # clé → nœud posé près du joueur
var ici := [] # ce que la touche E fera : ["coffre"|"vue"|"balade", numéro]
var tour := {} # balade ou longue-vue en cours
var lisse := Vector3.ZERO; var regard := Vector2.ZERO; var retour := Vector3.ZERO
func _v(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var J: Dictionary = Lieux.mon()
	if not Sauve.d.get("explo") is Dictionary: Sauve.d["explo"] = {}
	d = Sauve.d.explo
	for k: String in ["l", "c", "v", "z"]: if not d.get(k) is Dictionary: d[k] = {}
	for q: Array in Menu.LIEUX:
		if q.size() == 4: lieux.append({"n": q[0], "p": Vector3(q[2][0], World.height(q[2][0], q[2][1]), q[2][1]), "r": 70.0, "k": q[1], "t": "", "z": "", "s": false})
	for l: Dictionary in J.get("explo", []): lieux.append({"n": l.n, "p": _v(l.p), "r": float(l.r), "k": l.k, "t": l.t, "z": str(l.get("z", "")), "s": l.has("s")})
	for i in lieux.size():
		var l := lieux[i]; if l.z == "" or l.z.is_valid_int(): l.z = str(World.BIOMES[World.biome(l.p.x, l.p.z)])
		else: l.z = str(ZONES.get(l.z, l.z))
	for c: Array in J.get("coffres", []): coffres.append([_v(c), float(c[3]), int(c[4]), str(c[5]), "%d_%d" % [roundi(c[0]), roundi(c[2])]])
	for q: Array in J.get("vues", []): vues.append([_v(q), float(q[3])])
	for b: Dictionary in J.get("balades", []): _balade(b, J)
	if J.has("convoi") and J.has("gare"): balades.append({"n": "Train des Landes", "d": _v(J.gare), "g": "train", "v": 0.0, "id": 0})
	if J.has("roue"): var h := _v(J.roue); balades.append({"n": "Grande roue", "d": Vector3(h.x + 9.0, h.y - 38.5, h.z), "g": "roue", "v": 0.0, "id": 0})
	for l in lieux: if d.l.has(l.n): _repere(l, true)
	for l in lieux: if d.v.has(l.n) and not d.l.has(l.n): _repere(l, false)
func _balade(b: Dictionary, J: Dictionary) -> void:
	var t := {"n": b.n, "d": _v(b.d), "g": b.g, "v": float(b.get("v", 12.0)), "h": float(b.get("h", 1.2)), "id": int(b.get("id", 0))}; var p: Array = []
	match b.g:
		"cable": p = J.remontees[t.id].p; t["w"] = float(J.remontees[t.id].w)
		"bob": p = J.bob
		"ligne": p = b.p.duplicate(); p.append(b.p[0])
		"anneau": p = b.p; t["z"] = Vector3(b.z[0], 0, b.z[1])
	t["L"] = VivantV3._ligne(p); balades.append(t)
func trouves() -> int:
	var n := 0; for l in lieux: n += int(d.l.has(l.n))
	return n
func rang() -> String:
	var n := trouves(); var r := ""; for q: Array in RANGS: if n >= q[0]: r = q[1]
	return r
func resume() -> String: return "%s · %d lieux sur %d · %d coffres sur %d" % [rang(), trouves(), lieux.size(), d.c.size(), coffres.size()]
func _repere(l: Dictionary, su: bool) -> void:
	if sur.has(l.n): jeu.reperes.erase(sur[l.n]); sur.erase(l.n)
	if su and not l.s and l.t == "": return # les grands lieux ont déjà leur repère
	var r := {"i": l.k if su else "info", "p": Vector2(l.p.x, l.p.z), "c": (C_SECRET if l.s else C_LIEU) if su else C_FLOU, "bord": false, "petit": true, "nom": l.n if su else "Lieu inconnu"}; sur[l.n] = r; jeu.reperes.append(r)
func maj(dt: float) -> void: ## appelé par le jeu à chaque image
	if not tour.is_empty(): _tour(dt); return
	tc -= dt; if tc > 0.0: return
	tc = 0.25
	if jeu.occupe or jeu.courses.etat != "": return
	var p: Vector3 = jeu.pos(); _pieces(p)
	for l in lieux:
		if absf(l.p.x - p.x) > l.r + 6.0 or absf(l.p.z - p.z) > l.r + 6.0 or d.l.has(l.n): continue
		if Vector2(l.p.x - p.x, l.p.z - p.z).length() < l.r + 4.0 and absf(l.p.y - p.y) < 45.0: decouvrir(l); return
func decouvrir(l: Dictionary) -> void:
	d.l[l.n] = 1; d.v.erase(l.n); _repere(l, true); var g := 500 if l.s else 1000; Sauve.gagner(g); Sons.son("spot", 0.7)
	jeu.hud.annonce(l.n, l.t if l.t != "" else "Nouveau lieu découvert", l.k, C_SECRET if l.s else C_LIEU, 6.0)
	var n := trouves(); for q: Array in RANGS:
		if q[0] == n: Sauve.gagner(0, 80); jeu.hud.annonce("Rang : " + q[1], "+80 éclats", "etoile", UI.VIOLET, 5.0)
	var tt := 0; var tr := 0; for o in lieux: if o.z == l.z: tt += 1; tr += int(d.l.has(o.n))
	if tt == tr and tt > 1 and not d.z.has(l.z): d.z[l.z] = 1; Sauve.gagner(8000, 160); jeu.hud.annonce("%s : tout est découvert" % l.z, "+8 000 crédits, +160 éclats", "trophee", UI.OR, 6.0)
	else: jeu.hud.annonce("+%s crédits" % UI.nombre(g), "%s : %d sur %d" % [l.z, tr, tt], "credit", UI.VERT, 3.6)
	Sauve.note()
# --- objets posés près du joueur ---
func _nœud(n: String, vis := 170.0) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = Bati.part(n); m.material_override = jeu.main.bati.mat; m.visibility_range_end = vis; return m
func _pieces(p: Vector3) -> void:
	for i in coffres.size(): _une("c%d" % i, p.distance_to(coffres[i][0]) < 150.0, i, true)
	for i in vues.size(): _une("v%d" % i, p.distance_to(vues[i][0]) < 150.0, i, false)
func _une(k: String, pres: bool, i: int, coffre: bool) -> void:
	if pres == piece.has(k): return
	if not pres: piece[k].queue_free(); piece.erase(k); return
	var o := Node3D.new(); add_child(o); piece[k] = o; var q: Array = coffres[i] if coffre else vues[i]; o.position = q[0]; o.rotation.y = -q[1] + PI * 0.5
	if coffre:
		o.add_child(_nœud("coffre0")); var c := _nœud("coffre1"); c.name = "couvercle"; c.position = Vector3(0, 0.5, -0.34); o.add_child(c); o.scale = Vector3.ONE * (1.0 + 0.12 * q[2]); if d.c.has(q[4]): c.rotation.x = -1.9
	else: o.add_child(_nœud("longuevue"))
func chercher(p: Vector3) -> String: ## ce qu'il y a à faire ici, à pied : texte de la touche E, ou ""
	ici = []; if jeu.veh != null or jeu.joueur.occupe(): return ""
	for i in coffres.size(): if not d.c.has(coffres[i][4]) and p.distance_to(coffres[i][0]) < 2.3: ici = ["coffre", i]; return "Ouvrir le coffre"
	for i in vues.size(): if p.distance_to(vues[i][0]) < 2.4: ici = ["vue", i]; return "Regarder au loin"
	for i in balades.size(): var b := balades[i]; if Vector2(p.x - b.d.x, p.z - b.d.z).length() < 7.0 and absf(p.y - b.d.y) < 6.0: ici = ["balade", i]; return b.n
	return ""
func agir() -> void:
	if ici.is_empty(): return
	match ici[0]:
		"coffre": _ouvrir(ici[1])
		"vue": _vue(ici[1])
		"balade": _partir(balades[ici[1]])
	ici = []
func _ouvrir(i: int) -> void:
	var c: Array = coffres[i]; d.c[c[4]] = 1; var g: Array = GAIN_COFFRE[c[2]]; Sauve.gagner(g[0], g[1]); Sons.son(["credit", "revele4", "revele5"][c[2]], 0.8)
	if piece.has("c%d" % i): var w := create_tween(); w.tween_property(piece["c%d" % i].get_node("couvercle"), "rotation:x", -1.9, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var t := "+%s crédits" % UI.nombre(g[0]) + (", +%d éclats" % g[1] if g[1] else ""); var n := 0; var o := 0
	if c[3] != "":
		for q: Array in coffres: if q[3] == c[3]: n += 1; o += int(d.c.has(q[4]))
	jeu.hud.annonce(["Coffre", "Coffre rare", "Trésor"][c[2]], t if n == 0 else "%s · %s : %d sur %d" % [t, c[3], o, n], "cadeau", [UI.VERT, UI.VIOLET, UI.OR][c[2]], 4.5)
	if n > 0 and o == n and not d.z.has("c " + c[3]): d.z["c " + c[3]] = 1; Sauve.gagner(6000, 160); jeu.hud.annonce("%s : tous les coffres trouvés" % c[3], "+6 000 crédits, +160 éclats", "trophee", UI.OR, 6.0)
	Sauve.note()
# --- longue-vue et balades : la caméra est guidée ---
func _entree(t: Dictionary) -> void:
	tour = t; retour = jeu.joueur.global_position; regard = Vector2.ZERO; lisse = Vector3.ZERO; jeu.occupe = true; jeu.main_au_joueur(false); jeu.souris(true); jeu.joueur.visible = false; jeu.cam.fixe = true; tour["t"] = 0.0; tour["f0"] = jeu.cam.fov; Cmd.regard = Vector2.ZERO
	jeu.hud.proposer("E", "Descendre" if t.g != "vue" else "Reposer la longue-vue"); jeu.hud.fondu(1.0, 0.0); jeu.hud.fondu(0.0, 0.5)
func _vue(i: int) -> void:
	var q: Array = vues[i]; _entree({"g": "vue", "p": q[0] + Vector3.UP * 1.62, "a": q[1]}); var n := 0
	for l in lieux: if not d.l.has(l.n) and not d.v.has(l.n) and l.p.distance_to(q[0]) < 1900.0: d.v[l.n] = 1; _repere(l, false); n += 1
	jeu.hud.annonce("%d lieux aperçus" % n if n > 1 else ("Un lieu aperçu" if n == 1 else "Rien de nouveau à l’horizon"), "Ils sont notés sur ta carte" if n else "", "camera", C_SECRET, 4.5); Sauve.note()
func _partir(b: Dictionary) -> void:
	var t := {"g": b.g, "b": b, "s": 0.0}
	match b.g:
		"cable": var L: Array = b.L; t["m"] = _nœud("cabine", 0.0); t["sens"] = 1.0 if b.d.distance_to(L[0][0]) < b.d.distance_to(L[0][-1]) else -1.0
		"bob": t["m"] = _nœud("bob", 0.0)
		"anneau": t["m"] = _nœud("cabine", 0.0)
		"ligne": t["m"] = _nœud("barque0", 0.0); t.s = 0.0; t["dep"] = _proche(b.L, b.d)
		"roue":
			var bas := 0; var N: Array = jeu.main.vivant.nac; for i in N.size(): if N[i].position.y < N[bas].position.y: bas = i
			t["n"] = N[bas]; t["haut"] = false
	if t.has("m"): add_child(t.m)
	_entree(t); jeu.hud.annonce(b.n, "Regarde autour de toi", "camera", UI.BLEU, 3.5)
func _proche(L: Array, p: Vector3) -> float:
	var b := 0; for i in L[0].size(): if L[0][i].distance_to(p) < L[0][b].distance_to(p): b = i
	return L[1][b]
func _tour(dt: float) -> void:
	var c: Camera3D = jeu.cam; tour.t += dt; var r := Cmd.regard; Cmd.regard = Vector2.ZERO; if not Cmd.tactile: r += Vector2(Cmd.axe("rgauche", "rdroite"), Cmd.axe("vhaut", "vbas")) * dt * 2.2
	if (tour.t > 0.4 and Input.is_action_just_pressed("action")) or Input.is_action_just_pressed("menu"): _fin(Vector3.INF); return
	if tour.g == "vue":
		var z := smoothstep(0.0, 1.4, tour.t); c.fov = lerpf(62.0, 20.0, z); regard += r * lerpf(1.0, 0.36, z); regard.y = clampf(regard.y, -0.7, 0.5)
		c.global_transform = Transform3D(Basis(Vector3.UP, -tour.a - PI * 0.5 - regard.x) * Basis(Vector3.RIGHT, -regard.y), tour.p); return
	regard += r; regard.y = clampf(regard.y, -0.7, 0.9); if r.length() < 0.0004: regard = regard.lerp(Vector2.ZERO, 1.0 - exp(-dt * 0.25))
	var b: Dictionary = tour.b; var q := Vector3.ZERO; var f := Vector3.FORWARD; var rec := 0.0; var h := 1.6; c.fov = 66.0
	match tour.g:
		"cable", "bob", "ligne", "anneau":
			var L: Array = b.L; var T: float = L[1][-1]
			if tour.g == "bob": tour.s = minf(tour.s + (clampf(tour.t * 5.0, 1.0, 24.0)) * dt, T)
			else: tour.s += b.v * dt * smoothstep(0.0, 3.0, tour.t)
			if tour.s >= T - 2.0: _fin(L[0][-1] if tour.get("sens", 1.0) > 0.0 else L[0][0]) if not tour.g in ["ligne", "anneau"] else _fin(Vector3.INF); return
			var s: float = tour.s; if tour.g == "ligne": s = fposmod(tour.dep + s, T)
			var se: float = tour.get("sens", 1.0); if se < 0.0: s = T - s
			var a: Array = VivantV3._sur(L[0], L[1], s); var e: Array = VivantV3._sur(L[0], L[1], fposmod(s + 6.0 * se, T) if tour.g == "ligne" else clampf(s + 6.0 * se, 0.0, T)); q = a[0]; f = (e[0] - a[0]).normalized() if a[0].distance_to(e[0]) > 0.2 else (a[1] as Vector3) * se
			lisse = f if lisse == Vector3.ZERO else lisse.slerp(f, 1.0 - exp(-dt * (6.0 if tour.g == "bob" else 1.4))).normalized(); f = lisse; var m: Node3D = tour.m
			if tour.g == "cable": var x := Vector3(f.x, 0, f.z).normalized(); var z := Vector3(-x.z, 0, x.x); q += z * float(b.w) * 0.999; m.global_transform = Transform3D(Basis(x, Vector3.UP, z), q); rec = 9.0; h = -0.6
			elif tour.g == "anneau": f = b.z; m.global_transform = Transform3D(Basis(Vector3(-f.z, 0, f.x), Vector3.UP, -f), q); rec = 8.0; h = -0.4
			elif tour.g == "bob": m.global_transform = Transform3D(Basis.looking_at(f, Vector3.UP), q + Vector3.UP * 0.05); rec = 4.6; h = 1.7
			else: q.y += 0.03 * sin(tour.t * 1.3); m.global_transform = Transform3D(Basis.looking_at(Vector3(f.x, 0, f.z).normalized(), Vector3.UP).rotated(f, 0.02 * sin(tour.t * 0.9)), q - Vector3.UP * 0.12); h = b.h; q -= f * -0.9
		"train": var W: Node3D = jeu.main.vivant.terres.rame[2]; q = W.global_position; f = -W.global_basis.z; rec = 0.0; h = 4.7
		"roue":
			q = tour.n.global_position; f = Vector3.LEFT; h = 0.0; rec = -6.0; if q.y > float(b.d.y) + 60.0: tour.haut = true
			if tour.haut and q.y < float(b.d.y) + 9.0: _fin(Vector3.INF); return
	var ya := atan2(-f.x, -f.z) - regard.x; var pi_ := (asin(clampf(f.y, -1.0, 1.0)) * (0.8 if tour.g == "bob" else 0.25)) - regard.y - (0.22 if rec > 0.0 else 0.0); var B := Basis(Vector3.UP, ya) * Basis(Vector3.RIGHT, pi_); var o := q + Vector3.UP * h + B.z * rec
	o.y = maxf(o.y, World.height(o.x, o.z) + 0.7); c.global_transform = Transform3D(B, o)
func _fin(arrivee: Vector3) -> void:
	if tour.has("m"): tour.m.queue_free()
	var g: String = tour.g; var p := retour; var c0: float = tour.f0; tour = {}; if arrivee != Vector3.INF: p = _pose(arrivee)
	if g != "vue": jeu.hud.fondu(1.0, 0.0); jeu.main.sol.force(p); jeu.joueur.placer(p + Vector3.UP * 0.3, jeu.joueur.cap)
	jeu.cam.fixe = false; jeu.cam.fov = c0; jeu.cam.coupe = true; jeu.joueur.visible = true; jeu.occupe = false; jeu.main_au_joueur(true); jeu.hud.proposer("", ""); jeu.hud.fondu(0.0, 0.6)
func _pose(a: Vector3) -> Vector3: ## endroit plat et libre près de l'arrivée
	var E := get_world_3d().direct_space_state; jeu.main.sol.force(a)
	for r: float in [9.0, 13.0, 18.0, 25.0]:
		for i in 12:
			var x := a.x + cos(i * TAU / 12.0) * r; var z := a.z + sin(i * TAU / 12.0) * r; var y := World.height(x, z); if y < 0.4 or absf(World.height(x + 1.5, z) - y) > 0.8 or absf(World.height(x, z + 1.5) - y) > 0.8: continue
			var h := E.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, y + 30.0, z), Vector3(x, y - 1.0, z))); if h.is_empty() or absf(h.position.y - y) < 0.6: return Vector3(x, y, z)
	return retour
