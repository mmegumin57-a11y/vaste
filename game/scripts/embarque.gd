class_name Embarque
## Rato monte, descend ou saute d'un véhicule : il marche jusqu'à la porte, l'ouvre, s'installe et la referme. Une recette par famille ; tout est écrit dans le repère du véhicule, donc rien ne glisse s'il bouge.
const VIF := 1.12 # vitesse générale des gestes
var jeu: Jeu
var j: Joueur
var p: Perso
var v: Vehicule
var phase := "" # "", approche, monte, descend, saute
var t := 0.0; var dur := 1.0; var t_libre := 9.0 # à partir de t_libre, vouloir repartir coupe la fin du geste
var sg := -1 # côté : -1 gauche, 1 droite
var C: Array = [] # bassin : [temps, position, cap, buste penché, roulis]
var pied := [[], []] # [temps, position au sol, cap du pied, hauteur du pas]
var main_ := [[], []] # [temps, position, force 0 à 1, tenue à la porte]
var por: Array = [] # [temps, ouverture]
var R0: Array[Quaternion] = []; var E0 := 1.0; var att := 0.0; var bute := 0.0; var but := Vector3.ZERO; var relache := false; var fin := Vector3.ZERO; var fin_y := 0.0
var battants: Array = [] # portières qui se referment seules : {v, sg, k, vit}
var confirme := 0.0
var ech: Node3D = null # échelle repliable des machines hautes
func _init(o: Jeu) -> void: jeu = o; j = o.joueur; p = j.p
func actif() -> bool: return phase != ""
func geste() -> bool: return phase in ["monte", "descend", "saute"]
# --- demandes ---
func monter(o: Vehicule) -> void:
	v = o; if v.has_meta("auto"): jeu.trafic.prendre(v)
	v.main = 1.0; v.gaz = 0.0; sg = _cote(); phase = "approche"; att = 0.0; bute = 0.0; relache = Cmd.mouvement().length() < 0.3; _viser()
func descendre() -> void: ## le véhicule est arrêté, ou presque
	v = jeu.veh; sg = _cote_libre(-1 if not v.d.siege[0] > 0.1 else 1); _prendre_corps(); _bilan("descend")
func demander_saut() -> bool: ## deux appuis rapprochés : on ne saute pas d'une voiture lancée par erreur
	if confirme > 0.0: confirme = 0.0; v = jeu.veh; sg = _cote_libre(-1 if not v.d.siege[0] > 0.1 else 1); _prendre_corps(); _bilan("saute"); return true
	confirme = 1.6; return false
func passer() -> void: ## l'appui suivant saute l'animation
	if phase == "approche": var o := v; annuler(); jeu.monter(o)
	elif phase != "": _finir()
func annuler() -> void: phase = ""; j.guide = Vector3.INF; j.guide_cap = NAN
func oublier() -> void: ## le joueur est emmené ailleurs : garage, course, téléportation
	_sans_echelle()
	if geste(): _rendre_corps()
	annuler(); battants.clear(); jeu.cam.dehors = false
# --- choix du côté ---
func _larg() -> float: ## demi-largeur à longer : le fuselage, pas les ailes
	return {"avion": 0.62, "marcheur": 1.45, "soucoupe": 2.35, "attelage": 0.95}.get(v.genre, float(v.d.la) * 0.5)
func _bloque(s: int) -> bool: ## un mur ou une autre voiture empêche de passer
	var b := BoxShape3D.new(); b.size = Vector3(0.62, 0.8, 0.9); var q := PhysicsShapeQueryParameters3D.new(); q.shape = b; q.collision_mask = 3; q.exclude = [v.get_rid(), j.get_rid()]
	q.transform = Transform3D(v.global_basis.orthonormalized(), v.global_transform * Vector3(s * (_larg() + 0.50), maxf(_sol_en(Vector3(s * (_larg() + 0.5), 0, v.d.siege[2])) + 1.10, 0.6), v.d.siege[2])); return not v.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()
func _amarre() -> bool: return v.ava != null and v.ava.quai > 0.5
func _cote_libre(s: int) -> int:
	if v.id == "bus": return 1
	if _amarre(): return 1 if v.ava.bord_n.dot(v.global_basis.x) < 0.0 else -1 # du côté du quai
	return -s if _bloque(s) and not _bloque(-s) else s
func _cote() -> int:
	var l := v.global_transform.affine_inverse() * j.global_position; var a := 1 if l.x > 0.0 else -1
	if absf(v.d.siege[0]) > 0.1 and v.genre not in ["bateau", "aeroglisseur"]: a = 1 if v.d.siege[0] > 0.0 else -1 # le côté du conducteur
	return _cote_libre(a)
func _sol_en(l: Vector3) -> float: ## hauteur du sol (ou de l'eau) dans le repère du véhicule
	var X := v.global_transform; var g := X * Vector3(l.x, 0.9, l.z); var r := PhysicsRayQueryParameters3D.create(g + Vector3.UP * 0.9, g + Vector3.DOWN * 9.0, 1); var h := v.get_world_3d().direct_space_state.intersect_ray(r)
	var y: float = h.position.y if not h.is_empty() else World.height(g.x, g.z); var e := World.water_y(g.x, g.z); if e > y + 1.3: y = World.vague(g.x, g.z) - 1.15 # il nage
	return (X.affine_inverse() * Vector3(g.x, y, g.z)).y
func _place(s: int) -> Vector3: ## où il se tient avant de monter, dans le repère du véhicule
	var S := v3(v.d.siege); var P := Modele.portes(v.id); var z := S.z + 0.08
	if P.has("tr"): z = float(P.tr[0])
	if P.has("poi") and v.genre != "aeroglisseur": z = float(P.poi[2]) + (0.14 if P.o in ["b", "s"] else -0.05)
	match v.genre:
		"attelage": return Vector3(0, 0, S.z + 1.15)
		"soucoupe", "marcheur": return Vector3(s * (_larg() + 0.35), 0, S.z)
		"jetpack": return Vector3(0, 0, 0.55)
	return Vector3(s * (maxf((v.global_position - v.ava.bord).dot(v.ava.bord_n) + 0.45, _larg() + 0.42) if _amarre() else _larg() + (0.42 if P.is_empty() else 0.50)), 0, z)
static func v3(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
# --- approche ---
func _viser() -> void: # prochain point à rejoindre, en contournant le véhicule
	var X := v.global_transform; var l := X.affine_inverse() * j.global_position; var D := _place(sg); var hx := _larg() + 0.42; var hz := float(v.d.l) * 0.5 + 0.45; var b := D
	if v.genre not in ["jetpack", "soucoupe", "avion"] and absf(D.x) > 0.1 and l.x * sg < hx - 0.30:
		var bz := hz * (1.0 if l.z > D.z * 0.5 else -1.0)
		b = Vector3(sg * (hx + 0.1), 0, bz) if absf(l.z) > hz - 0.30 else Vector3(-sg * (hx + 0.1), 0, bz) # d'abord le coin, puis l'autre flanc
	but = D; j.guide = X * b; j.guide_pres = b == D
func _approche(dt: float) -> void:
	att += dt; if Cmd.mouvement().length() < 0.3: relache = true
	elif relache and Cmd.mouvement().length() > 0.5 and jeu.libre: annuler(); return # le joueur a changé d'avis
	v.main = 1.0; v.gaz = 0.0; _viser(); var q := v.global_transform * but; var d := Vector2(q.x - j.global_position.x, q.z - j.global_position.z).length()
	bute = bute + dt if j.velocity.length() < 0.4 else maxf(bute - dt, 0.0)
	if d < 0.16 or (d < (2.4 if v.genre in ["avion", "helico", "marcheur", "soucoupe"] else 1.1) and bute > 0.30): j.guide = Vector3.INF; j.guide_cap = NAN; _prendre_corps(); _bilan("monte")
	elif att > 5.0 or bute > 0.9: var o := v; annuler(); jeu.monter(o)
# --- corps ---
func _prendre_corps() -> void: ## le corps de Rato passe dans le repère du véhicule
	jeu._asseoir(v); var c := jeu.cond; c.visible = false
	if jeu.veh == v: # il descend : on part exactement de la pose du conducteur
		var X := c.global_transform; j.p.get_parent().remove_child(p); v.m.corps.add_child(p); p.global_transform = X; p.R = c.R.duplicate(); p.T = c.T
	else: var X := p.global_transform; p.get_parent().remove_child(p); v.m.corps.add_child(p); p.global_transform = X
	p.visible = true; p.reset_physics_interpolation(); R0 = p.R.duplicate(); E0 = p.scale.x; j.visible = false; j.process_mode = Node.PROCESS_MODE_DISABLED; j.collision_layer = 0; jeu.cam.dehors = true; p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; j.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
func _rendre_corps() -> void:
	if p.get_parent() != j: p.get_parent().remove_child(p); j.add_child(p)
	p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT; j.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	p.scale = Vector3.ONE; p.position = Vector3.ZERO; p.rotation = Vector3(0, j.cap, 0); p.cibles = {}; p.prises = {}; p.queue = ""; p.anim = "attente"; if p.os: p.os.prise = NAN
	if is_instance_valid(jeu.cond): jeu.cond.visible = true
func _bassin(c: Perso) -> Vector3: return c.position + c.basis * (c.J[0] + c.T)
func _pieds(c: Perso) -> Array: var G := Pose.globales(c.J, c.par, c.R, c.T); return [c.transform * G[13].origin - Vector3(0, 0.088, 0), c.transform * G[16].origin - Vector3(0, 0.088, 0)]
# --- recettes ---
func _bilan(ph: String) -> void:
	phase = ph; t = 0.0; t_libre = 9.0; C = []; pied = [[], []]; main_ = [[], []]; por = []; var c := jeu.cond; var S := _bassin(c); var FS := _pieds(c); var P0 := _bassin(p); var F0 := _pieds(p); var y0 := p.rotation.y
	var D := _place(sg); D.y = _sol_en(D); if v.id == "cormoran": D.y = maxf(D.y, 0.47) # debout sur le flotteur
	var P := Modele.portes(v.id); var g := v.genre; var k0: float = float(v.m.angle_p.get(sg, 0.0))
	if ph == "saute": _saut(S, FS, D, P)
	elif P.has("poi") and g != "aeroglisseur": _porte_monte(S, FS, P0, F0, y0, D, P, k0) if ph == "monte" else _porte_descend(S, FS, D, P, k0)
	else:
		if ph == "descend": P0 = Vector3(D.x, D.y + p.J[0].y, D.z); y0 = float(sg) * 0.35 if D.x != 0.0 else 0.0; var B := Basis(Vector3.UP, y0); F0 = [D + B * Vector3(-0.10, 0, 0.02), D + B * Vector3(0.10, 0, 0.02)]
		if g in ["moto", "quad", "motovolante"] or v.c.son == "jetski": _selle(S, FS, P0, F0, y0, D)
		elif g == "soucoupe": _rayon(S, FS, P0, F0, y0)
		elif g == "jetpack": _harnais(S, FS, P0, F0, y0)
		else: _grimpe(S, FS, P0, F0, y0, D, P, k0)
		if ph == "descend": _inverser()
	if ph == "monte": _marche(P0, F0, y0, D)
	jeu.camera_pieton()
	fin = D; fin_y = C[-1][2] if ph != "monte" else 0.0
func _marche(P0: Vector3, F0: Array, y0: float, D: Vector3) -> void: ## arrêté trop loin par une aile ou un hauban : il finit à pied, en baissant la tête
	var d := Vector2(D.x - P0.x, D.z - P0.z); var l := d.length(); if l < 0.75: return
	var e := (l - 0.45) / 2.0; var n := maxi(int(ceilf(l / 0.55)), 2); var cap := atan2(-d.x, -d.y)
	for L: Array in [C, pied[0], pied[1], main_[0], main_[1], por]: for q: Array in L: if q[0] > 0.07: q[0] += e
	dur += e; t_libre += e; var B := Basis(Vector3.UP, cap); C.insert(1, [e * 0.35, P0.lerp(Vector3(D.x, P0.y, D.z), 0.35) + Vector3(0, -0.06, 0), cap, -0.34, 0.0]); C.insert(2, [e * 0.85, P0.lerp(Vector3(D.x, P0.y, D.z), 0.78) + Vector3(0, -0.06, 0), cap, -0.34, 0.0])
	for i in range(1, n):
		var g := i % 2; var u := float(i) / n; var q := Vector3(P0.x, lerpf(F0[g].y, D.y, u), P0.z).lerp(Vector3(D.x, lerpf(F0[g].y, D.y, u), D.z), minf(u + 0.12, 1.0)) + B * Vector3((2 * g - 1) * 0.10, 0, 0)
		var L: Array = pied[g]; var k := 1
		while k < L.size() and L[k][0] < e * u: k += 1
		L.insert(k, [e * u, q, cap, 0.09])
func _inverser() -> void: ## descendre d'une machine sans porte : les mêmes gestes à l'envers
	for L: Array in [C, pied[0], pied[1], main_[0], main_[1], por]:
		L.reverse(); for e: Array in L: e[0] = dur - float(e[0])
	for g in 2: for i in range(pied[g].size() - 1, 0, -1): pied[g][i][3] = pied[g][i - 1][3] # la hauteur du pas appartient à l'intervalle
	t_libre = dur - 0.12
func _k(tt: float, q: Vector3, cap := 0.0, pen := 0.0, rou := 0.0) -> void: C.append([tt, q, cap, pen, rou])
func _f(g: int, tt: float, q: Vector3, cap := 0.0, haut := 0.0) -> void: pied[g].append([tt, q, cap, haut])
func _m(g: int, tt: float, q: Vector3, w: float, tenue := false) -> void: main_[g].append([tt, q, w, tenue])
func _porte_monte(S: Vector3, FS: Array, P0: Vector3, F0: Array, y0: float, D: Vector3, P: Dictionary, k0: float) -> void:
	var a := 0 if sg < 0 else 1; var b := 1 - a; var s := float(sg); var la := _larg(); var st := D.y + p.J[0].y; var poi := Vector3(s * float(P.poi[0]), P.poi[1], P.poi[2]); var poc := Vector3(s * float(P.poc[0]), P.poc[1], P.poc[2]) # a : côté de la charnière, b : l'autre
	var haut := clampf(float(P.bas) - 0.75 - D.y, 0.0, 0.8); var e := haut * 0.9; var X := S.x; var passe := absf(X - s * 0.36) > 0.45 # il entre par la place du passager et glisse derrière le volant
	var A := Vector3(s * absf(X), S.y, S.z) if passe else S; var tp := 0.55 if passe else 0.0; var bz := float(P.poc[2]) * 0.4 + S.z * 0.6
	_k(0, P0, y0); _k(0.42, Vector3(D.x, st - 0.02, D.z), s * 1.15, -0.10); _k(0.80, Vector3(D.x + s * 0.06, st - 0.02, D.z + 0.02), s * 1.10, -0.06)
	if haut > 0.05: _k(0.95 + e * 0.55, Vector3(s * (la + 0.10), D.y + haut * 0.6 + 0.98, bz + 0.05), s * 0.85, -0.22)
	_k(1.12 + e, Vector3(s * (la - 0.02), maxf(S.y + 0.30, D.y + haut + 0.62), bz + 0.06), s * 0.72, -0.62, s * 0.10); _k(1.42 + e, A + Vector3(s * 0.16, 0.07, 0.03), s * 0.52, -0.52, s * 0.12); _k(1.72 + e, A + Vector3(0, 0.0, 0), s * 0.14, -0.10)
	if passe: _k(2.0 + e, (A + S) * 0.5 + Vector3(0, 0.15, 0.02), s * 0.25, -0.35); _k(2.25 + e, S, 0.0, 0.0)
	_k(2.5 + e + tp, S, 0.0, 0.0); dur = 2.5 + e + tp; t_libre = 1.85 + e + tp
	var d0: Array = [D + Vector3(0, 0, -0.10), D + Vector3(0, 0, 0.12)]; var u := A - S
	_f(a, 0, F0[a], y0); _f(a, 0.34, d0[0], s * 1.0, 0.05); _f(b, 0.10, F0[b], y0); _f(b, 0.44, d0[1], s * 1.1, 0.05)
	_f(b, 0.78, d0[1], s * 1.1)
	if haut > 0.05: _f(b, 0.78 + e * 0.5, Vector3(s * (la + 0.02), D.y + haut * 0.62, bz), s * 0.9, 0.10); _f(b, 0.86 + e, Vector3(s * (la + 0.02), D.y + haut * 0.62, bz), s * 0.9)
	_f(b, 1.22 + e, FS[b] + u, 0.1, 0.16); _f(a, 1.30 + e, d0[0] if haut <= 0.05 else Vector3(s * (la + 0.05), D.y + haut * 0.62, bz - 0.12), s * 0.8); _f(a, 1.74 + e, FS[a] + u, 0.0, 0.18)
	if passe: _f(b, 1.85 + e, FS[b] + u); _f(b, 2.1 + e, FS[b], 0.0, 0.08); _f(a, 2.0 + e, FS[a] + u); _f(a, 2.25 + e, FS[a], 0.0, 0.10)
	_m(a, 0.08, poi, 0.0, true); _m(a, 0.34, poi, 1.0, true); _m(a, 0.74, poi, 1.0, true); _m(a, 0.95, poi, 0.0, true); var vo := _volant(a)
	_m(a, 1.05 + e, vo, 0.0); _m(a, 1.24 + e, vo, 0.9); _m(a, 1.52 + e, vo, 0.8); _m(a, 1.76 + e, poc, 1.0, true); _m(a, 2.05 + e, poc, 1.0, true); _m(a, 2.2 + e, poc, 0.0, true)
	_m(b, 0.95, Vector3(s * 0.62, P.haut - 0.04, S.z + 0.22), 0.0); _m(b, 1.15 + e, Vector3(s * 0.62, P.haut - 0.04, S.z + 0.22), 0.7); _m(b, 1.42 + e, Vector3(s * 0.62, P.haut - 0.04, S.z + 0.22), 0.0)
	por = [[0.36, k0], [0.84, 1.0], [1.78 + e, 1.0], [2.10 + e, 0.0]]
func _porte_descend(S: Vector3, FS: Array, D: Vector3, P: Dictionary, k0: float) -> void:
	var a := 0 if sg < 0 else 1; var b := 1 - a; var s := float(sg); var la := _larg(); var st := D.y + p.J[0].y; var poi := Vector3(s * float(P.poi[0]), P.poi[1], P.poi[2]); var poc := Vector3(s * float(P.poc[0]), P.poc[1], P.poc[2])
	var haut := clampf(float(P.bas) - 0.75 - D.y, 0.0, 0.8); var e := haut * 0.7; var passe := absf(S.x - s * 0.36) > 0.45; var A := Vector3(s * absf(S.x), S.y, S.z) if passe else S; var tp := 0.0; var u := A - S; var bz := float(P.poc[2]) * 0.4 + S.z * 0.6
	_k(0, S)
	if passe: tp = 0.55; _k(0.28, (A + S) * 0.5 + Vector3(0, 0.15, 0.02), 0.2 * s, -0.3); _k(tp, A)
	_k(tp + 0.34, A + Vector3(s * 0.02, 0.0, 0), -s * 0.14, -0.08); _k(tp + 0.64, A + Vector3(s * 0.12, 0.03, -0.01), -s * 0.62, -0.30); _k(tp + 0.96 + e * 0.3, Vector3(s * (la - 0.10), maxf(S.y + 0.26, D.y + haut * 0.8 + 0.56), bz), -s * 0.85, -0.62)
	_k(tp + 1.30 + e, Vector3(s * (la + 0.24), st - 0.06, bz + 0.04), -s * 0.75, -0.22); _k(tp + 1.66 + e, Vector3(s * (la + 0.50), st - 0.01, D.z), -s * 0.10, -0.03); _k(tp + 1.95 + e, Vector3(D.x, st - 0.01, D.z + 0.02), s * 0.45, -0.10); _k(tp + 2.3 + e, Vector3(D.x, st, D.z + 0.02), s * 0.35, 0.0); dur = tp + 2.3 + e; t_libre = tp + 1.5 + e
	_f(a, 0, FS[a]); _f(b, 0, FS[b])
	if passe: _f(a, 0.30, FS[a] + u, 0.0, 0.08); _f(b, tp, FS[b] + u, 0.0, 0.10)
	var ga := Vector3(s * (la + 0.20), D.y, bz - 0.16); _f(a, tp + 0.46, FS[a] + u); _f(a, tp + 0.86 + e * 0.6, ga, -s * 0.9, 0.17); _f(a, tp + 1.36 + e, ga, -s * 0.9); _f(a, tp + 1.62 + e, D + Vector3(-s * 0.0, 0, -0.10), 0.0, 0.06)
	_f(b, tp + 0.92 + e * 0.6, FS[b] + u); _f(b, tp + 1.30 + e, Vector3(s * (la + 0.34), D.y, bz + 0.16), -s * 0.5, 0.17); _f(b, tp + 1.60 + e, Vector3(s * (la + 0.34), D.y, bz + 0.16), -s * 0.5); _f(b, tp + 1.86 + e, D + Vector3(-s * 0.02, 0, 0.14), s * 0.4, 0.06)
	_m(a, tp + 0.04, poc, 0.0, true); _m(a, tp + 0.24, poc, 1.0, true); _m(a, tp + 0.58, poc, 1.0, true); _m(a, tp + 0.80, poc, 0.0, true); _m(a, tp + 1.42 + e, poi, 0.0, true); _m(a, tp + 1.66 + e, poi, 1.0, true); _m(a, tp + 1.96 + e, poi, 1.0, true); _m(a, tp + 2.14 + e, poi, 0.0, true)
	var se := Vector3(s * 0.55, S.y - 0.02, S.z + 0.12); _m(b, tp + 0.55, se, 0.0); _m(b, tp + 0.76, se, 0.9); _m(b, tp + 0.96, se, 0.7); _m(b, tp + 1.14, se, 0.0)
	por = [[tp + 0.24, k0], [tp + 0.66, 1.0], [tp + 1.68 + e, 1.0], [tp + 2.02 + e, 0.0]]
func _saut(S: Vector3, FS: Array, D: Vector3, P: Dictionary) -> void: ## il pousse la porte et se jette dehors
	var a := 0 if sg < 0 else 1; var s := float(sg); var la := _larg(); _k(0, S); _k(0.20, S + Vector3(s * 0.10, 0.05, 0), -s * 0.45, -0.25); _k(0.46, Vector3(s * (la + 0.25), maxf(S.y + 0.22, 0.85), S.z), -s * 1.0, -0.55, -s * 0.3); dur = 0.46
	for g in 2: _f(g, 0, FS[g]); _f(g, 0.22, FS[g]); _f(g, 0.46, Vector3(s * (la + (0.05 if g == a else -0.20)), S.y - 0.25, S.z - 0.25 + 0.35 * float(g != a)), -s * 0.6, 0.10)
	if P.has("poi"): por = [[0.04, 0.0], [0.30, 1.0]]; var poc := Vector3(s * float(P.poc[0]), P.poc[1], P.poc[2]); _m(a, 0.0, poc, 0.6, true); _m(a, 0.10, poc, 1.0, true); _m(a, 0.30, poc, 0.0, true)
func _volant(g: int) -> Vector3: ## prise de la main sur le volant ou le guidon, une fois assis
	var c := jeu.cond; var n := "mainD" if g == 1 else "mainG"; return c.transform * (c.cibles[n] as Vector3) if c.cibles.has(n) else _bassin(c) + Vector3((2 * g - 1) * 0.2, 0.3, -0.35)
func _selle(S: Vector3, FS: Array, P0: Vector3, F0: Array, y0: float, D: Vector3) -> void: ## une main au guidon, la jambe passe par-dessus la selle
	var a := 0 if sg < 0 else 1; var b := 1 - a; var s := float(sg); var st := D.y + p.J[0].y; var x := s * minf(_larg() * 0.75 + 0.02, 0.62); var y := s * 0.18
	_k(0, P0, y0); _k(0.38, Vector3(x + s * 0.10, st - 0.03, S.z + 0.06), y, -0.22); _k(0.72, Vector3(x * 0.72, maxf(st + 0.02, S.y + 0.14), S.z + 0.08), y * 1.6, -0.50, -s * 0.16); _k(1.02, Vector3(0, S.y + 0.09, S.z + 0.03), 0.0, -0.40); _k(1.24, S, 0.0, -0.30); _k(1.5, S, 0.0, -0.20); dur = 1.5; t_libre = 1.2
	var pa := Vector3(x + s * 0.02, D.y, S.z - 0.08); _f(a, 0, F0[a], y0); _f(a, 0.32, pa, y, 0.06); _f(a, 1.12, pa, y); _f(a, 1.42, FS[a], 0.0, 0.10)
	_f(b, 0.06, F0[b], y0); _f(b, 0.40, Vector3(x + s * 0.16, D.y, S.z + 0.20), y, 0.06); _f(b, 0.48, Vector3(x + s * 0.16, D.y, S.z + 0.20), y); _f(b, 0.76, Vector3(s * 0.08, S.y + 0.02, S.z + 0.62), s * 0.7, 0.20); _f(b, 1.16, Vector3(FS[b].x - s * 0.06, FS[b].y + 0.02, FS[b].z + 0.04), 0.0, 0.10); _f(b, 1.26, FS[b], 0.0)
	for g in 2: var vo := _volant(g); var r := 0.0 if g == a else 0.10; _m(g, 0.08 + r, vo, 0.0); _m(g, 0.36 + r, vo, 1.0); _m(g, 1.5, vo, 1.0)
func _grimpe(S: Vector3, FS: Array, P0: Vector3, F0: Array, y0: float, D: Vector3, P: Dictionary, k0 := 0.0) -> void: ## bateau, avion, cabine haute, buggy : il pose les mains, monte par paliers et enjambe le bord
	var a := 0 if sg < 0 else 1; var b := 1 - a; var s := float(sg); var arr := absf(D.x) < 0.05; var st := D.y + p.J[0].y; var h := S.y - (0.06 if v.genre == "attelage" else -0.42) - D.y - p.J[0].y; var tr := P.has("tr"); if tr: h = float(P.tr[1]) - D.y
	var mp := v.genre == "vis"; if mp: h = 1.13 - D.y # engin à vis : une échelle jusqu'au marchepied, puis il enjambe le bord ; sinon, hauteur à gagner avant d'enjamber
	var debout := v.genre == "attelage"; var la := _larg(); var y := 0.0 if arr else s * 1.15; var bord := Vector3(0, 0, D.z) if arr else Vector3(s * clampf(la - 0.05, 0.42, 1.1), 0, S.z + 0.05); if tr: bord = Vector3(s * 0.30, 0, D.z)
	if mp: bord.x = s * 1.06
	var n := clampi(ceili(maxf(h, 0.0) / 0.42), 0, 9); var T := 0.38
	_k(0, P0, y0); _k(T, Vector3(D.x, st - 0.03, D.z), y, -0.08); _f(a, 0, F0[a], y0); _f(b, 0.06, F0[b], y0); _f(a, 0.32, D + Vector3(-s * 0.02, 0, -0.10), y, 0.05); _f(b, 0.38, D + Vector3(-s * 0.02, 0, 0.10), y, 0.05); var pas := 0.30 if n < 4 else 0.24
	if v.genre == "marcheur" or v.id == "foudre": _echelle(Vector3(bord.x + s * 0.07, D.y, bord.z), h, n, s)
	if mp: _echelle(Vector3(s * 1.49, D.y, bord.z), h, n, s)
	for i in n: # barreaux
		var yy := D.y + h * float(i + 1) / n; T += pas; var g := b if i % 2 == 0 else a; var q := bord + Vector3(s * 0.12 if not arr else 0.0, 0, 0); if mp and i < n - 1: q.x = s * 1.54
		_k(T, Vector3(q.x + s * 0.24, yy + p.J[0].y - 0.10, q.z), y, -0.16, s * 0.05 * (1 if i % 2 == 0 else -1)); _f(g, T, Vector3(q.x, yy - (0.0 if mp and i == n - 1 else h / n * 0.25), q.z + (0.10 if g == b else -0.10)), y, 0.06)
		var m := 1 - g; _m(m, T - pas * 0.5, Vector3(q.x - s * 0.06, yy + 1.10, q.z + (0.16 if m == b else -0.16)), 1.0)
	if mp: T += pas; var g := b if n % 2 == 0 else a; _k(T, Vector3(bord.x + s * 0.24, D.y + h + p.J[0].y - 0.04, bord.z), y, -0.14); _f(g, T, Vector3(bord.x + s * 0.14, D.y + h, bord.z + (0.10 if g == b else -0.10)), y, 0.08) # les deux pieds sur le marchepied
	if n == 0: for g in 2: var q := Vector3(bord.x, S.y + 0.22, S.z + (0.18 if g == b else -0.26)); _m(g, 0.15, q, 0.0); _m(g, 0.40, q, 0.9); _m(g, T + 0.35, q, 0.7); _m(g, T + 0.55, q, 0.0)
	else: for g in 2: _m(g, T + 0.10, Vector3(bord.x, S.y + 0.35, S.z + (0.2 if g == b else -0.2)), 0.8); _m(g, T + 0.45, Vector3(bord.x, S.y + 0.35, S.z), 0.0)
	var mi := (bord + S) * 0.5; if debout: _k(T + 0.40, Vector3(S.x, S.y, S.z + 0.30), 0.0, -0.20); _k(T + 0.70, S); _f(b, T + 0.34, FS[b], 0.0, 0.14); _f(a, T + 0.62, FS[a], 0.0, 0.14); dur = T + 0.85
	elif tr: # par la trappe : il s'assoit au bord et se laisse descendre
		var y1: float = P.tr[1]; _k(T + 0.32, Vector3(s * 0.12, y1 + 0.62, D.z), y * 0.4, -0.30); _k(T + 0.62, Vector3(0, y1 + 0.20, D.z), 0.0, -0.12); _k(T + 0.95, Vector3(0, y1 - 0.75, D.z - 0.04), 0.0, -0.05); _k(T + 1.25, S); _k(T + 1.4, S); dur = T + 1.4
		for g in 2: var c := (2 * g - 1) * 0.09; _f(g, T + 0.05 + 0.1 * g, pied[g][-1][1], y); _f(g, T + 0.42 + 0.1 * g, Vector3(c, y1 - 0.35, D.z - 0.04), 0.0, 0.28); _f(g, T + 0.95, Vector3(c, y1 - 1.45, D.z - 0.06)); _f(g, T + 1.25, FS[g]); main_[g].clear(); _m(g, T + 0.25, Vector3((2 * g - 1) * 0.27, y1 + 0.03, D.z), 0.0); _m(g, T + 0.45, Vector3((2 * g - 1) * 0.27, y1 + 0.03, D.z), 1.0); _m(g, T + 0.78, Vector3((2 * g - 1) * 0.27, y1 + 0.03, D.z), 0.0)
	else:
		_k(T + 0.32, Vector3(mi.x + s * 0.10, S.y + 0.52, S.z + 0.05), y * 0.7, -0.36); _k(T + 0.62, S + Vector3(s * 0.06, 0.20, 0.02), y * 0.25, -0.34); _k(T + 0.86, S); _k(T + 1.1, S); dur = T + 1.1
		_f(b, T + 0.02, pied[b][-1][1], y); _f(b, T + 0.36, FS[b] + Vector3(0, 0.03, 0.05), y * 0.3, 0.42 if n < 2 else 0.20); _f(b, T + 0.7, FS[b]); _f(a, T + 0.36, pied[a][-1][1], y); _f(a, T + 0.76, FS[a], 0.0, 0.40)
	if not P.is_empty(): por = [[0.10, k0], [0.80, 1.0], [dur - 0.12, 1.0], [dur + 0.40, 0.0]]; dur += 0.45
	t_libre = dur - 0.25
	for g in 2: var vo := _volant(g); _m(g, dur - 0.42, vo, 0.0); _m(g, dur - 0.12, vo, 1.0)
func _rayon(S: Vector3, FS: Array, P0: Vector3, F0: Array, y0: float) -> void: ## la soucoupe l'aspire dans sa lumière
	var h := S.y + 1.45; _k(0, P0, y0); _k(0.30, P0 + Vector3(0, 0.02, 0), y0, 0.10); _k(0.95, Vector3(P0.x * 0.8, h * 0.72, P0.z), y0 + 1.6, 0.22, 0.10); _k(1.45, Vector3(P0.x * 0.25, h, P0.z * 0.5), y0 * 0.3 + 1.0, 0.10, -0.08); _k(1.95, S + Vector3(0, 0.22, 0), 0.0, 0.05); _k(2.2, S); _k(2.65, S); dur = 2.65; t_libre = 2.4; por = [[0.55, 0.0], [1.15, 1.0], [2.05, 1.0], [2.55, 0.0]]
	for g in 2: _f(g, 0, F0[g], y0); _f(g, 0.30, F0[g], y0); _f(g, 0.95, Vector3(P0.x * 0.8 + (2 * g - 1) * 0.12, h * 0.72 - 0.86 + 0.12 * g, P0.z + 0.10), y0 + 1.6); _f(g, 1.45, Vector3(P0.x * 0.25 + (2 * g - 1) * 0.12, h - 0.80 + 0.10 * g, P0.z * 0.5), 1.0); _f(g, 1.95, FS[g] + Vector3(0, 0.16, 0)); _f(g, 2.2, FS[g]); var vo := _volant(g); _m(g, 1.95, vo, 0.0); _m(g, 2.25, vo, 1.0)
func _harnais(S: Vector3, FS: Array, P0: Vector3, F0: Array, y0: float) -> void: ## il s'accroupit, passe les sangles et se relève avec les réacteurs
	_k(0, P0, y0); _k(0.42, S + Vector3(0, -0.02, 0.06), 0.0, -0.10); _k(0.80, S + Vector3(0, -0.36, 0.10), 0.0, -0.50); _k(1.10, S + Vector3(0, -0.34, 0.08), 0.0, -0.40); _k(1.50, S + Vector3(0, 0.01, 0), 0.0, 0.06); _k(1.75, S); dur = 1.75; t_libre = 1.4
	for g in 2: var c := 2 * g - 1; _f(g, 0.04 + 0.16 * g, F0[g], y0); _f(g, 0.30 + 0.16 * g, FS[g], 0.0, 0.06); _f(g, 1.7, FS[g]); _m(g, 0.55, Vector3(c * 0.30, 0.55, 0.12), 0.0); _m(g, 0.80, Vector3(c * 0.30, 0.55, 0.12), 0.9); _m(g, 1.15, Vector3(c * 0.17, 0.95, -0.12), 1.0); _m(g, 1.45, Vector3(c * 0.14, 1.25, -0.16), 1.0); _m(g, 1.7, _volant(g), 0.4)
func _echelle(o: Vector3, h: float, n: int, s: float) -> void: ## deux montants et des barreaux ; elle descend de la coque
	_sans_echelle(); ech = Node3D.new(); v.m.corps.add_child(ech); ech.position = o + Vector3(0, h + 0.45, 0); var S := SurfaceTool.new(); S.begin(Mesh.PRIMITIVE_TRIANGLES); var L := h + 0.40
	for z in [-0.21, 0.21]: var b := BoxMesh.new(); b.size = Vector3(0.035, L, 0.035); S.append_from(b, 0, Transform3D(Basis.IDENTITY, Vector3(0, -L * 0.5, z)))
	for i in n + 1: var c := CylinderMesh.new(); c.top_radius = 0.015; c.bottom_radius = 0.015; c.height = 0.42; c.radial_segments = 8; c.rings = 1; S.append_from(c, 0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, -0.45 - h + h * float(i + 1) / n - 0.02 if i < n else -0.10, 0)))
	var m := MeshInstance3D.new(); m.mesh = S.commit(); var q := StandardMaterial3D.new(); q.albedo_color = Color(0.32, 0.33, 0.35); q.metallic = 0.85; q.roughness = 0.42; m.material_override = q; ech.add_child(m); ech.scale = Vector3(1, 0.02, 1)
func _sans_echelle() -> void:
	if is_instance_valid(ech): ech.queue_free()
	ech = null
# --- image ---
func maj(dt: float) -> void:
	confirme = maxf(confirme - dt, 0.0); _battants(dt)
	if phase == "": return
	dt = minf(dt, 0.05)
	if not is_instance_valid(v): oublier(); return
	if phase == "approche": _approche(dt); return
	t += dt * VIF; v.gaz = 0.0; v.main = 0.0 if phase == "saute" else 1.0
	if phase != "saute" and t > t_libre and jeu.libre: # il est prêt : le joueur peut reprendre la main sans attendre la fin
		if phase == "monte" and (Input.is_action_pressed("avancer") or Cmd.tact.gaz > 0.3): _finir(); return
		if phase == "descend" and Cmd.mouvement().length() > 0.4: _finir(); return
	if t >= dur: _finir(); return
	_poser(dt)
func _porte_k(x: float) -> float:
	if por.is_empty(): return 0.0
	for i in range(1, por.size()): if x < por[i][0]: var u := clampf((x - por[i - 1][0]) / (por[i][0] - por[i - 1][0]), 0.0, 1.0); return lerpf(por[i - 1][1], por[i][1], u * u * (3.0 - 2.0 * u))
	return por[-1][1]
func _poser(dt: float) -> void:
	var x := t; var kp := _porte_k(x); var c := jeu.cond
	if not por.is_empty():
		var av: float = v.m.angle_p.get(sg, 0.0); v.m.porte(sg, kp)
		if (av < 0.01 and kp >= 0.01) or (av >= 0.02 and kp < 0.02): _bruit(kp < 0.02)
	if is_instance_valid(ech): ech.scale.y = maxf(smoothstep(0.0, 0.32, x) * (1.0 - smoothstep(dur - 0.40, dur - 0.05, x)), 0.02)
	# bassin : courbe continue, sans arrêt à chaque étape
	var i := 0; while i < C.size() - 2 and x > C[i + 1][0]: i += 1
	var a: Array = C[i]; var b: Array = C[i + 1]; var l: float = b[0] - a[0]; var u := clampf((x - a[0]) / l, 0.0, 1.0); var q: Array = [null]
	for n in range(1, 5): var ma: Variant = _tan(i, n) * l; var mb: Variant = _tan(i + 1, n) * l; var u2 := u * u; var u3 := u2 * u; q.append(a[n] * (2 * u3 - 3 * u2 + 1) + ma * (u3 - 2 * u2 + u) + b[n] * (-2 * u3 + 3 * u2) + mb * (u3 - u2))
	var assis := smoothstep(dur - 0.42, dur - 0.04, x) if phase == "monte" else smoothstep(0.34, 0.0, x); var ec := lerpf(1.0, c.scale.x, assis); var bas: Vector3 = q[1]; var cap: float = q[2]
	p.scale = Vector3.ONE * ec; p.rotation = Vector3(0, cap, 0); p.position = bas - Basis(Vector3.UP, cap) * (p.J[0] * ec)
	var Q: Array[Quaternion] = []; Q.resize(p.J.size()); Q.fill(Quaternion.IDENTITY); var pe: float = q[3]; var ro: float = q[4]; var I := p.transform.affine_inverse()
	Q[0] = Pose.e(pe * 0.45, 0.0, ro * 0.6); Q[1] = Pose.e(pe * 0.35, 0.0, ro * 0.25); Q[2] = Pose.e(pe * 0.20, 0.0, ro * 0.15); Q[3] = Pose.e(-pe * 0.25, 0.0, -ro * 0.4); Q[4] = Pose.e(-pe * 0.30, 0.0, -ro * 0.3)
	for g in 2: var s := 2 * g - 1; Q[5 + 3 * g] = Pose.e(0.10 - pe * 0.5, 0.0, s * 0.14); Q[6 + 3 * g] = Pose.e(0.42 - pe * 0.3); Q[11 + 3 * g] = Pose.e(0.1); Q[12 + 3 * g] = Pose.e(-0.2)
	for g in 2:
		var f := _suivre(pied[g], x); var F := Quaternion(Vector3.UP, float(f[1]) - cap); var ta := I * ((f[0] as Vector3) + Vector3(0, 0.088, 0)); var an := clampf(float(f[2]) * 3.0, 0.0, 0.5)
		Pose.ik(p.J, p.par, Q, Vector3.ZERO, 11 + 3 * g, ta, (F * Vector3((2 * g - 1) * 0.16, 0.0, -1.0) + Vector3(0, 0.45, -0.3)).normalized(), F * Quaternion(Vector3.RIGHT, -an))
	p.cibles = {}; p.prises = {}
	for g in 2:
		var m := _prise(main_[g], x, kp); var w: float = m[1]; if w <= 0.01: continue
		var ep := p._epaule(Q, Vector3.ZERO, 5 + 3 * g); var ci: Vector3 = I * (m[0] as Vector3); var dist := ep.distance_to(ci); w *= smoothstep(1.02, 0.72, dist); if w <= 0.01: continue # hors de portée : le bras ne s'étire pas
		var r0 := Q[5 + 3 * g]; var r1 := Q[6 + 3 * g]; ci -= (ci - ep).normalized() * 0.055; Pose.ik(p.J, p.par, Q, Vector3.ZERO, 5 + 3 * g, ci, Vector3(-0.6 if g == 0 else 0.6, -0.8, 0.25), null)
		w = w * w * (3.0 - 2.0 * w); Q[5 + 3 * g] = r0.slerp(Q[5 + 3 * g], w); Q[6 + 3 * g] = r1.slerp(Q[6 + 3 * g], w); if p.os: p.cibles["mainD" if g == 1 else "mainG"] = ci
	_queue(Q, x, assis)
	var w0 := 1.0 - smoothstep(0.0, 0.28, x)
	if phase == "monte":
		if w0 > 0.0: for n in Q.size(): Q[n] = Q[n].slerp(R0[n], w0)
		if assis > 0.0: for n in Q.size(): Q[n] = Q[n].slerp(c.R[n], assis)
	elif assis > 0.0: for n in Q.size(): Q[n] = Q[n].slerp(R0[n], assis)
	if phase == "monte" and assis > 0.0 or phase != "monte" and assis > 0.0: var cc := _bassin(c); p.position = p.position.lerp(cc - Basis(Vector3.UP, cap) * (p.J[0] * ec), assis); p.rotation.y = lerp_angle(cap, 0.0, assis)
	if p.os: p.os.prise = NAN; p.os.gueule = 0.0; p.os.souffle = 0.0; p.os.tend = NAN
	p.poser(Q, Vector3.ZERO); var gp := v.m.corps.global_transform * Vector3(bas.x, fin.y if phase != "monte" else bas.y - 0.9 * ec, bas.z); j.global_position = gp; j.cap = v.m.corps.global_rotation.y + cap
func _tan(i: int, n: int) -> Variant: # pente au point i ; nulle aux deux bouts
	if i <= 0 or i >= C.size() - 1: return C[0][n] * 0.0
	return (C[i + 1][n] - C[i - 1][n]) / (C[i + 1][0] - C[i - 1][0])
func _suivre(L: Array, x: float) -> Array: ## pied : [position, cap, hauteur]
	if x <= L[0][0]: return [L[0][1], L[0][2], 0.0]
	for i in range(1, L.size()):
		if x < L[i][0]: var a: Array = L[i - 1]; var b: Array = L[i]; var u: float = (x - a[0]) / maxf(b[0] - a[0], 0.01); var w := u * u * (3.0 - 2.0 * u); var h: float = b[3] * sin(PI * u); return [(a[1] as Vector3).lerp(b[1], w) + Vector3(0, h, 0), lerp_angle(a[2], b[2], w), h]
	return [L[-1][1], L[-1][2], 0.0]
func _prise(L: Array, x: float, kp: float) -> Array: ## main : [position, force]
	if L.is_empty() or x < L[0][0]: return [Vector3.ZERO, 0.0]
	var ou := func(e: Array) -> Vector3: return v.m.sur_porte(sg, kp, e[1]) if e[3] else e[1]
	for i in range(1, L.size()):
		if x < L[i][0]: var a: Array = L[i - 1]; var b: Array = L[i]; var u := smoothstep(a[0], b[0], x); return [(ou.call(a) as Vector3).lerp(ou.call(b), u), lerpf(a[2], b[2], u)]
	return [ou.call(L[-1]), L[-1][2]]
func _queue(Q: Array[Quaternion], x: float, assis: float) -> void: ## elle suit en retombant, sans rester coincée sous lui
	for i in 6: Q[17 + i] = Pose.e(-0.10 + 0.05 * sin(x * 5.0 - i * 0.7), 0.10 * sin(x * 4.0 - i * 0.8))
	Q[17] = Pose.e(-0.35 * (1.0 - assis), 0.0)
func _bruit(ferme: bool) -> void: if Sons.I: Sons.I.jouer("porte" if ferme else "ouvre", 0.9 if ferme else 0.6, v.global_position, randf_range(0.96, 1.04))
func _finir() -> void:
	_sans_echelle(); var ph := phase; var k: float = v.m.angle_p.get(sg, 0.0); phase = ""; jeu.cam.dehors = false; var X := v.m.corps.global_transform
	if k > 0.0: battants.append({"v": v, "sg": sg, "k": k, "vit": 0.9 if ph == "saute" else 3.4})
	if ph == "monte": _rendre_corps(); jeu.monter(v, true); return
	if ph == "saute": _jeter(X); return
	var o := X * fin; var y := X.basis.get_euler().y + fin_y; if t < t_libre: y = X.basis.get_euler().y # animation passée : il est posé à côté
	var Rf := p.R.duplicate(); var cont := t >= t_libre; j.cap = y; if cont: o = p.global_position; y = p.global_rotation.y; o.y = (X * fin).y
	_rendre_corps(); jeu._quitter(v, o, y, true)
	if cont: p.R = Rf; p.T = Vector3.ZERO; j.al.fondu(0.30)
func _jeter(X: Transform3D) -> void: ## sorti en marche : il roule s'il va lentement, s'étale sinon ; la voiture continue seule
	var e := v.linear_velocity; var cote := X.basis.x * float(sg); var P := p.global_transform; var Rf := p.R.duplicate(); var y := P.basis.get_euler().y; _rendre_corps(); var o := P.origin; o.y = maxf(o.y, World.height(o.x, o.z) + 0.05) if not jeu.souterrain(o) else o.y
	jeu._quitter(v, o, y, true); v.linear_velocity = e; v.main = 0.0; p.global_transform = Transform3D(P.basis.orthonormalized(), o); p.R = Rf; p.T = Vector3.ZERO; jeu.cam.secouer(0.25)
	if e.length() < 8.5: j.cap = atan2(-e.x, -e.z); p.position = Vector3.ZERO; p.rotation = Vector3(0, j.cap, 0); j.velocity = e * 0.8 + cote * 1.6; j.t_roule = Joueur.T_ROULE; j.al.roulade(); j.t_rep = 0.6
	else: j.renverser(e * 0.86 + cote * 2.8 + Vector3.UP * 1.7); p.position = Vector3.ZERO; p.rotation = Vector3(0, y, 0)
func _battants(dt: float) -> void: ## portières laissées ouvertes : elles se referment
	for i in range(battants.size() - 1, -1, -1):
		var b: Dictionary = battants[i]
		if not is_instance_valid(b.v): battants.remove_at(i); continue
		if geste() and b.v == v and b.sg == sg: battants.remove_at(i); continue
		b.k = maxf(b.k - dt * b.vit, 0.0); b.v.m.porte(b.sg, b.k)
		if b.k <= 0.0: battants.remove_at(i); if Sons.I: Sons.I.jouer("porte", 0.8, b.v.global_position)
