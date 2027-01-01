class_name Trafic extends Node3D
## Circulation et voitures garées. Loin : dessinées par lots. Près du joueur : vrais véhicules, qui deviennent physiques juste avant un choc.
const CIV := ["solane", "mistral", "atlas", "vesta", "livreur", "taxi", "bucheron", "nomade", "celeste", "brutus", "camion", "bus", "police", "aurion", "ambre61", "vulcan"]
const PM := [20, 16, 15, 9, 8, 11, 7, 5, 5, 4, 5, 4, 3, 1, 1, 1]
const COUL := ["d8dadc", "0d0e10", "5a5e64", "a8acb2", "16243c", "5a0f12", "ece8de", "24362c", "1c4a7a", "7a5a30", "c0c4c8", "2c3036", "8a1a14", "d0d4d8"]
class Auto:
	var cond: Foule.Gens = null; var dv: Array = []; var att := 0.0; var rec := 0.0; var ob: Array = []; var large := false; var kl := 0 # conducteur descendu ; contournement [départ, écarté, retour, fini, écart] en mètres devant ; attente ; marche arrière ; obstacle devant ; garder ses distances ; coups de klaxon
	var id := ""; var c := Color.WHITE; var P := PackedVector3Array(); var i := 0; var u := 0.0; var v := 0.0; var v0 := 14.0; var nd := -1; var lk: Array = []; var stops: Array = []; var pos := Vector3.ZERO; var dir := Vector3.FORWARD; var veh: Vehicule; var gare := false; var phys := false; var acc := 0.0; var tph := 0.0; var gap := 999.0; var vg := 0.0; var fr := false; var cl := 0; var tk := 0.0; var L := 4.5; var bloc := 0.0; var file := 0; var fac := 1.0; var X := Transform3D.IDENTITY; var braq := 0.0; var k := 0
var jeu: Node
var autos: Array[Auto] = []
var gares := {} # cellule 64 m → [Auto]
var pres_: Array[Auto] = []
var peaux := {} # id → [case, coin bas, coin haut]
var mm := {} # id → [MultiMesh mobile, MultiMesh garé]
var flq: MultiMesh
var pool := {}
var larg := {}
var trim := {}
var ech := {} # cellule 128 m → [[nœud, lien]]
var gr := {} # obstacles par cellule 32 m
var ronds := {} # nœuds des ronds-points : on y laisse passer ceux qui tournent
var occ := {}
var rng := RandomNumberGenerator.new()
var tg := 0.0; var tn := 0.0; var tp := 0.0; var ts := 0.0; var img := 0
var cible_n := 52; var rnear := 48.0; var maxnear := 12; var rgare := 230.0; var dehors: Array = []
var der := Vector3.INF
var actif := true
func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; rng.seed = 7; if not World.hq: cible_n = 12; rnear = 26.0; maxnear = 4; rgare = 120.0
	for e: Array in Reseau.V.edges: larg[Vector2i(mini(e[0], e[1]), maxi(e[0], e[1]))] = e[2]
	for id: String in Reseau.LR: if Reseau.R[id].rond: for e: Array in Reseau.LR[id]: ronds[e[0]] = (Reseau.R[id].p[0] + Reseau.R[id].p[Reseau.R[id].p.size() / 2]) * 0.5
	for n: int in Reseau.A: var w := 0.0; for l: Array in Reseau.A[n]: w = maxf(w, larg.get(Vector2i(mini(n, l[0]), maxi(n, l[0])), 9.0)); trim[n] = w * 0.5 + 6.2 if Reseau.deg[n] > 2 and not Reseau.A[n].any(func(l: Array) -> bool: return l[2] == "boucle") else 1.0
	for n: int in Reseau.A:
		for l: Array in Reseau.A[n]:
			if not _bon(l) or l[1] < 30.0 or l[2] == "" and Reseau.interdit.has(Vector2i(n, l[0])): continue
			var p := _voie(n, l, 0); var c := Vector2i.MAX
			for q in Reseau.lisse(p, 40.0): var g := Vector2i(floori(q.x / 128.0), floori(q.z / 128.0)); if g != c: c = g; if not ech.has(g): ech[g] = []
			c = Vector2i.MAX
			for q in Reseau.lisse(p, 40.0): var g := Vector2i(floori(q.x / 128.0), floori(q.z / 128.0)); if g != c: c = g; ech[g].append([n, l, q])
	for id: String in CIV: mm[id] = [_lot(id, 30), _lot(id, 44, false), _lot(id, 24), _lot(id, 110, false)]
	flq = MultiMesh.new(); flq.transform_format = MultiMesh.TRANSFORM_3D; var pl := PlaneMesh.new(); pl.size = Vector2(7.5, 17.0); flq.mesh = pl; flq.instance_count = 90; flq.visible_instance_count = 0; flq.custom_aabb = AABB(Vector3(-6700, -200, -6700), Vector3(13400, 1500, 13400)); var fi := MultiMeshInstance3D.new(); fi.multimesh = flq; var fm := ShaderMaterial.new(); fm.shader = load("res://shaders/flaque.gdshader"); fi.material_override = fm; fi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(fi)
	for p: Array in Reseau.V.parking:
		if rng.randf() > 0.66: continue
		var a := Auto.new(); a.gare = true; a.id = _tire([20, 18, 15, 11, 6, 0, 7, 6, 6, 5, 0, 0, 0, 1.2, 1.2, 1.0]); a.c = _coul(a.id); a.L = Modele.data()[a.id].l; a.pos = Vector3(p[0], Reseau.V.y, p[1]); a.X = Transform3D(Basis(Vector3.UP, p[2] + (PI if rng.randf() < 0.12 else 0.0) + rng.randfn() * 0.012), a.pos); a.dir = -a.X.basis.z; var g := Vector2i(floori(p[0] / 64.0), floori(p[1] / 64.0))
		if not gares.has(g): gares[g] = []
		gares[g].append(a)
func _bon(l: Array) -> bool: return l[2] == "" or Reseau.R[l[2]].t in ["hwy", "road"]
func _lot(id: String, n: int, ombre := true) -> MultiMesh:
	var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_custom_data = true; m.mesh = Vmsh.load_mesh(("t_" if ombre else "u2_") + id); m.instance_count = n; m.visible_instance_count = 0
	m.custom_aabb = AABB(Vector3(-6700, -200, -6700), Vector3(13400, 1500, 13400)); var i := MultiMeshInstance3D.new(); i.multimesh = m; var s := ShaderMaterial.new(); s.shader = load("res://shaders/trafic.gdshader"); if peaux.is_empty(): peaux = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/peaux.json"))
	var pe: Array = peaux[id]; s.set_shader_parameter("peaux", Donnees.tex("res://assets/models/peaux.png")); s.set_shader_parameter("cell", Vector2(int(pe[0]) % 4 * 512, int(pe[0]) / 4 * 256)); s.set_shader_parameter("b0", Vector3(pe[1], pe[2], pe[3])); s.set_shader_parameter("b1", Vector3(pe[4], pe[5], pe[6])); i.material_override = s; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ombre else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.visible = false; add_child(i); m.set_meta("n", i); return m
func _nb(m: MultiMesh, n: int) -> void: m.visible_instance_count = n; (m.get_meta("n") as Node3D).visible = n > 0
func _tire(w: Array) -> String:
	var s := 0.0; for x: float in w: s += x
	var r := rng.randf() * s; for i in w.size(): r -= w[i]; if r <= 0.0: return CIV[i]
	return CIV[0]
func _coul(id: String) -> Color: return Color(String(Catalogue.fiche(id).c1)) if id in ["taxi", "police", "bus", "aurion", "vulcan", "ambre61"] or rng.randf() < 0.15 else Color(String(COUL[rng.randi() % COUL.size()]))

# --- voies ---
func _voie(n: int, l: Array, file: int) -> PackedVector3Array: ## tracé de la voie de droite, du nœud n vers l[0]
	var o := PackedVector3Array(); var ta: float = trim.get(n, 1.0); var tb: float = trim.get(l[0], 1.0)
	if l[2] == "":
		var A_ := Reseau.N[n]; var B_ := Reseau.N[l[0]]; var d := B_ - A_; d.y = 0.0; var L := d.length(); d /= L; var w: float = larg.get(Vector2i(mini(n, l[0]), maxi(n, l[0])), 12.0); var r := d.cross(Vector3.UP); var e := (2.05 if file == 0 else 5.6) if w >= 20.0 else ((w * 0.5 - 2.3) * 0.5 if w >= 14.0 else w * 0.25); if ta + tb > L * 0.8: var k := L * 0.8 / (ta + tb); ta *= k; tb *= k
		o.append(A_ + d * ta + r * e); o.append(B_ - d * tb + r * e); return o
	var R: Dictionary = Reseau.R[l[2]]; var p: PackedVector3Array = R.p; var s := Reseau.sens(l); var e: float = (2.95 if file == 0 else 6.65) if R.dc else (0.0 if R.br or R.rond else (R.w * 0.25 if R.w < 15.0 else (2.1 if file == 0 else 5.6))); var lo: float = l[1]; if ta + tb > lo * 0.8: var k := lo * 0.8 / (ta + tb); ta *= k; tb *= k
	var ac := 0.0; var pq := p[l[3]]
	for k in Reseau.indices(l[2], l[3], l[4], s):
		var q := p[k]; ac += q.distance_to(pq); pq = q
		if ac >= ta and ac <= lo - tb + 4.0: var a := p[clampi(k - 1, 0, p.size() - 1)]; var b := p[clampi(k + 1, 0, p.size() - 1)]; var d := (b - a) * s; d.y = 0.0; o.append(q + d.normalized().cross(Vector3.UP) * e)
	if o.size() < 2: o = PackedVector3Array([p[l[3]], p[l[4]]])
	return o
func _suite(a: Auto) -> bool: ## choisit la route suivante et prolonge le trajet
	var L: Array = Reseau.A.get(a.nd, []); var C: Array = []; var de := a.P[-1] - a.P[-2]; de.y = 0.0; de = de.normalized()
	for l: Array in L:
		if not _bon(l) or l[1] < 14.0 or (l[2] == "" and Reseau.interdit.has(Vector2i(a.nd, l[0]))) or (l[2] == a.lk[2] and l[3] == a.lk[4] and l[4] == a.lk[3] and (l[2] != "" or l[0] == int(a.get_meta("dep", -1)))): continue
		var bo: bool = l[2] == "boucle"; var sort_: bool = a.lk[2] == "boucle" and not bo; if sort_ and a.file == 0: continue # on ne quitte l'autoroute que par la voie de droite
		var V := _voie(a.nd, l, 1 if bo and a.lk[2] != "boucle" else a.file); if V.size() < 2: continue
		var d := V[1] - V[0]; d.y = 0.0; if de.dot(d.normalized()) < -0.55: continue
		C.append([l, V, (1.0 + 1.6 * maxf(de.dot(d.normalized()), 0.0)) * (0.4 if sort_ else 1.0)])
	if C.is_empty(): return false
	var s := 0.0; for c: Array in C: s += c[2]
	var r := rng.randf() * s; var ch: Array = C[0]; for c: Array in C: r -= c[2]; if r <= 0.0: ch = c; break
	var V: PackedVector3Array = ch[1]; var E := a.P[-1]; var S := V[0]; var d2 := (V[1] - V[0]).normalized(); var deg: int = Reseau.deg.get(a.nd, 2); var feu := false; var auto_: bool = ch[0][2] == "boucle"
	if deg > 3 and a.lk[2] == "" and larg.get(Vector2i(mini(a.nd, int(a.get_meta("dep", 0))), maxi(a.nd, int(a.get_meta("dep", 0)))), 0.0) >= 16.0: feu = true
	if deg > 2 and not auto_ and a.lk[2] != "boucle" and not (a.lk[2] != "" and Reseau.R[a.lk[2]].rond): a.stops.append([a.P.size() - 1, a.nd, 0 if absf(de.x) > absf(de.z) else 1, feu, signf(de.cross(d2).y) if absf(de.cross(d2).y) > 0.4 else 0.0])
	var ds := E.distance_to(S); if ds > 1.5: var c1 := E + de * ds * 0.40; var c2 := S - d2 * ds * 0.40; var n := clampi(int(ds / 2.6), 2, 12); for k in range(1, n): var t := float(k) / n; a.P.append(E.bezier_interpolate(c1, c2, S, t))
	a.P.append_array(V); a.set_meta("dep", a.nd); if auto_ and a.lk[2] != "boucle": a.file = 1
	a.nd = ch[0][0]; a.lk = ch[0]; a.v0 = _vit(a); return true
func _vit(a: Auto) -> float: ## allure selon la route : ville, bretelle, route, autoroute (voie de gauche plus rapide)
	var l: Array = a.lk; var v := 14.0
	if l[2] != "": var R: Dictionary = Reseau.R[l[2]]; v = (33.5 if a.file == 0 else 27.0) if R.dc else (8.5 if R.rond else 19.0 if R.br else (28.5 if R.t == "hwy" else 19.5))
	return v * a.fac * (0.82 if a.id in ["bus", "camion"] else 1.0)
func _pt(a: Auto, d: float) -> Vector3:
	var i := a.i; var r := a.u + d; var n := a.P.size()
	while i < n - 1:
		var L := a.P[i].distance_to(a.P[i + 1])
		if r <= L or i == n - 2:
			var q := a.P[i].lerp(a.P[i + 1], clampf(r / maxf(L, 0.01), 0.0, 1.0)); if a.dv.is_empty(): return q
			var s := a.P[i + 1] - a.P[i]; s.y = 0.0; return q + s.normalized().cross(Vector3.UP) * _ecart(a, d)
		r -= L; i += 1
	return a.P[-1]
func _ecart(a: Auto, d: float) -> float: return a.dv[4] * smoothstep(a.dv[0], a.dv[1], d) * (1.0 - smoothstep(a.dv[2], a.dv[3], d)) ## écart de côté, à d mètres devant
func _place(a: Auto) -> void: ## position et orientation d'après les deux essieux
	var e := a.L * 0.60; var r := _pt(a, 0.0); var f := _pt(a, e); var d := f - r; d = d.normalized() if d.length() > 0.1 else a.dir; var g := _pt(a, e + 2.4) - f; a.braq = clampf(-d.signed_angle_to(g, Vector3.UP), -0.5, 0.5) if g.length() > 0.2 else 0.0; a.dir = d; a.pos = r + d * e * 0.5; a.X = Transform3D(Basis.looking_at(d, Vector3.UP), a.pos)
func ajouter(n: int, l: Array, q: Vector3, id := "") -> Auto:
	var a := Auto.new(); a.id = id if id != "" else _tire(PM if l[2] == "" else [18, 14, 14, 9, 7, 3, 9, 8, 5, 4, 9, 2, 2, 1.5, 1.5, 1.5]); a.c = _coul(a.id); a.L = Modele.data()[a.id].l; a.file = 1 if a.id in ["bus", "camion"] else rng.randi() % 2; a.P = _voie(n, l, a.file); a.nd = l[0]; a.lk = l; a.set_meta("dep", n); a.k = rng.randi() % 8; a.fac = rng.randf_range(0.87, 1.13); a.v0 = _vit(a)
	var b := 0; var d := 1e9; for i in a.P.size() - 1: var c := Geometry3D.get_closest_point_to_segment(q, a.P[i], a.P[i + 1]); if c.distance_to(q) < d: d = c.distance_to(q); b = i; a.u = c.distance_to(a.P[i])
	a.i = b; a.v = a.v0 * 0.8; _place(a); autos.append(a); return a
func _naitre(loin: bool) -> void:
	var p: Vector3 = jeu.pos(); var an := rng.randf() * TAU; var v: Vector3 = jeu.veh.linear_velocity if jeu.veh else Vector3.ZERO; if v.length() > 12.0 and rng.randf() < 0.7: an = atan2(v.z, v.x) + rng.randfn() * 0.5
	var r := rng.randf_range(170.0 if loin else 64.0, 400.0); var q := p + Vector3(cos(an), 0, sin(an)) * r; var C: Array = ech.get(Vector2i(floori(q.x / 128.0), floori(q.z / 128.0)), []); if C.is_empty(): return
	var e: Array = C[rng.randi() % C.size()]; q = e[2]; var d := q.distance_to(p); if d > 460.0 or d < (150.0 if loin else 60.0) or (loin and d < 260.0 and jeu.cam.is_position_in_frustum(q)): return
	for a in autos: if a.pos.distance_squared_to(q) < 260.0: return
	ajouter(e[0], e[1], q)

# --- boucle ---
func vehicules() -> Array:
	var r := []
	for a in pres_: if a.veh: r.append(a.veh)
	r.append_array(dehors.filter(func(v: Variant) -> bool: return is_instance_valid(v))); return r
func prendre(v: Vehicule) -> void: ## le joueur monte dans une voiture de la rue
	for a: Auto in pres_:
		if a.veh != v: continue
		a.veh = null; v.remove_meta("auto"); if v.has_meta("pilote"): (v.get_meta("pilote") as Node3D).visible = false
		pres_.erase(a); autos.erase(a); if a.gare: gares[Vector2i(floori(a.pos.x / 64.0), floori(a.pos.z / 64.0))].erase(a)
		v.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT; v.freeze = false; v.reset_physics_interpolation(); dehors.append(v); if not a.gare and jeu.has_method("ejecter"): jeu.ejecter(a.pos - a.X.basis.x * 1.9, a.dir) if a.cond == null else null
		return
func suspendre(o: bool) -> void: ## routes fermées pendant une course
	actif = not o; visible = not o; jeu.foule.ferme = o
	if o: for a: Auto in pres_.duplicate(): _rendre(a)
const HEURES := [0.45, 0.36, 0.36, 0.40, 0.45, 0.60, 0.85, 1.05, 1.12, 1.0, 0.95, 0.95, 1.0, 0.98, 0.95, 0.95, 1.0, 1.12, 1.12, 1.0, 0.85, 0.75, 0.65, 0.55, 0.45] # circulation selon l'heure : pointes du matin et du soir, nuit calme
func _dense() -> int: var h: float = fposmod(jeu.main.atmos.tod, 24.0); return roundi(cible_n * lerpf(HEURES[int(h)], HEURES[int(h) + 1], fmod(h, 1.0)))
func maj(dt: float) -> void:
	if not actif: return
	img += 1; var p: Vector3 = jeu.pos(); if der == Vector3.INF or der.distance_to(p) > 160.0: _vider(p); for i in 420: if autos.size() < _dense(): _naitre(false)
	der = p; var vp: Vector3 = jeu.veh.linear_velocity if jeu.veh else Vector3.ZERO; tn -= dt
	if tn < 0.0:
		tn = 0.12; if autos.size() < _dense(): _naitre(true)
		for i in range(autos.size() - 1, -1, -1): var a := autos[i]; if a.pos.distance_to(p) > 520.0 and not a.phys: _rendre(a); autos.remove_at(i)
		for i in range(dehors.size() - 1, -1, -1):
			var o: Variant = dehors[i]
			if not is_instance_valid(o): dehors.remove_at(i)
			elif o != jeu.veh and o.global_position.distance_to(p) > 260.0: jeu.retirer(o); dehors.remove_at(i)
	tg -= dt; if tg < 0.0: tg = 0.1; _grille(p, vp)
	for a in autos:
		if a.phys: continue
		if World.hq or a.pos.distance_squared_to(p) < 14400.0: _conduit(a, dt)
		elif (img + a.k) % 3 == 0: _conduit(a, dt * 3.0) # téléphone : au loin, une image sur trois suffit
	tp -= dt; if tp < 0.0: tp = 0.1; _proches(p)
	for a: Auto in pres_: _pres(a, dt, p, vp)
	_dessine(p, dt)
func _vider(_p: Vector3) -> void:
	for a in autos: _rendre(a)
	autos.clear(); occ.clear()
func _grille(p: Vector3, vp: Vector3) -> void:
	gr.clear(); for a in autos: _obs(a.pos, a.dir * a.v, a.L * 0.5, a, a.X.basis)
	if jeu.main.vivant.v3.ferme > 0.25: for bq: Vector3 in jeu.main.vivant.v3.barre: _obs(bq, Vector3.ZERO, 0.4, null) # col fermé : la file attend devant la barrière
	if jeu.veh: _obs(p, vp, jeu.veh.d.l * 0.5, null, jeu.veh.global_basis)
	else: _obs(p, Vector3.ZERO, 0.4, null)
	for v: Variant in dehors: if is_instance_valid(v) and v != jeu.veh: _obs(v.global_position, v.linear_velocity, v.d.l * 0.5, null, v.global_basis)
	if is_instance_valid(jeu.mien) and jeu.mien != jeu.veh: _obs(jeu.mien.global_position, jeu.mien.linear_velocity, jeu.mien.d.l * 0.5, null, jeu.mien.global_basis)
	for o: Array in jeu.traversent: _obs(o[0], o[1], 0.5, null)
func _obs(q: Vector3, v: Vector3, l: float, a: Variant, B := Basis.IDENTITY) -> void:
	var g := Vector2i(floori(q.x / 32.0), floori(q.z / 32.0))
	if not gr.has(g): gr[g] = []
	gr[g].append([q, v, l, a, B])
func _regarde(a: Auto) -> void: ## distance et vitesse du premier obstacle sur le trajet
	a.gap = 999.0; a.vg = 0.0; a.ob = []; var h := clampf(a.v * 2.4 + 10.0, 14.0, 60.0); var vu := {}; var c0 := Vector2i.MAX; var z := 0.0
	while z <= h + 16.0:
		var q := _pt(a, a.L * 0.3 + z); var c := Vector2i(floori(q.x / 32.0), floori(q.z / 32.0)); z += 16.0; if c == c0: continue
		c0 = c
		for ij in 9:
			var k := c + Vector2i(ij % 3 - 1, floori(ij / 3.0) - 1); if vu.has(k): continue
			vu[k] = true
			for o: Array in gr.get(k, []):
				if o[3] != null and o[3] == a: continue
				var r: Vector3 = o[0] - a.pos; var s := r.dot(a.dir); if s < 0.5 or s > h + 8.0 or absf(r.y) > 4.0: continue
				var m := _pt(a, a.L * 0.3 + s); var e := Vector2(m.x - o[0].x, m.z - o[0].z).length(); if e > 1.75 + (0.5 if o[3] == null else 0.0) and a.dv.is_empty(): continue
				var g: float = s - a.L * 0.5 - o[2] if a.dv.is_empty() else _reste(a, o); if g < a.gap: a.gap = g; a.vg = maxf((o[1] as Vector3).dot(a.dir), 0.0); a.ob = o
	a.large = not a.ob.is_empty() and a.dv.is_empty() and _fige(a.ob)
# --- contourner ce qui bloque ---
func _reste(a: Auto, o: Array) -> float: ## pendant un contournement : distance libre avant de toucher vraiment ce rectangle
	var B: Basis = o[4]; var la: float = Modele.data()[a.id].la * 0.5 + 0.12; var hx := 0.35 if o[2] < 0.6 else 0.95; var z := 0.0
	while z < 18.0:
		var w: Vector3 = _pt(a, a.L * 0.8 + z) - o[0]; if Vector2(maxf(absf(w.dot(B.x)) - hx, 0.0), maxf(absf(w.dot(B.z)) - o[2], 0.0)).length() < la: return z
		z += 0.75
	return 999.0
func _large(o: Array, d: Vector3) -> float: var B: Basis = o[4]; var r := d.cross(Vector3.UP); return 0.4 if o[2] < 0.6 else absf(B.z.dot(r)) * o[2] + absf(B.x.dot(r)) * 0.95 ## demi-largeur d'un obstacle, vu dans la direction d
func _long(o: Array, d: Vector3) -> float: var B: Basis = o[4]; return 0.4 if o[2] < 0.6 else absf(B.z.dot(d)) * o[2] + absf(B.x.dot(d)) * 0.95
func _fige(o: Array) -> bool: ## obstacle arrêté pour longtemps, pas une simple file
	if (o[1] as Vector3).length_squared() > 0.6: return false
	if o[3] == null: return jeu.main.vivant.v3.ferme < 0.25 and (o[2] > 0.6 or jeu.foule.hum.pres(o[0], 14.0))
	var b: Auto = o[3]; return b.cond != null or b.phys and (b.acc > 0.0 or b.veh != null and b.veh.degats > 0.5)
func _rouge(a: Auto) -> bool: ## un feu rouge l'arrête de toute façon
	if a.stops.is_empty() or not a.stops[0][3]: return false
	var s: Array = a.stops[0]; return fmod(jeu.main.atmos.time + (15.0 if s[2] == 1 else 0.0), 30.0) >= 12.0 and a.P[mini(int(s[0]), a.P.size() - 1)].distance_to(a.pos) < 22.0
func _gabarit(a: Auto) -> Vector2: ## place à gauche et à droite de sa voie, jusqu'au bord de la chaussée
	var l: Array = a.lk; var la: float = Modele.data()[a.id].la * 0.5 + 0.25
	if l[2] == "": var w: float = larg.get(Vector2i(mini(int(a.get_meta("dep", 0)), l[0]), maxi(int(a.get_meta("dep", 0)), l[0])), 12.0); var e := (2.05 if a.file == 0 else 5.6) if w >= 20.0 else ((w * 0.5 - 2.3) * 0.5 if w >= 14.0 else w * 0.25); var u := w * 0.5 - (2.3 if w >= 14.0 else 0.0); return Vector2(e + u - la, u - e - la)
	var R: Dictionary = Reseau.R[l[2]]; var e: float = (2.95 if a.file == 0 else 6.65) if R.dc else (0.0 if R.br or R.rond else (R.w * 0.25 if R.w < 15.0 else (2.1 if a.file == 0 else 5.6))); return Vector2(e - 1.6 - la if R.dc else e + R.w * 0.5 - la, R.w * 0.5 - e - la)
func _contourne(a: Auto, dt: float) -> void: ## après quelques secondes derrière un accident ou une voiture arrêtée : clignotant, coup d'œil en face, et il passe
	if not a.dv.is_empty() or a.rec > 0.0 or a.cond != null or a.acc > 0.0: return
	if a.ob.is_empty() or a.v > 1.0 or a.gap > 16.0 or not a.large: a.att = maxf(a.att - dt * 2.0, 0.0); return
	a.att += dt; var acc_: bool = jeu.foule.hum.pres(a.ob[0], 14.0); if a.att < (2.2 if acc_ else 4.0) + 0.35 * a.k: return
	a.att -= 0.6; if not acc_ and _rouge(a): return
	var la: float = Modele.data()[a.id].la * 0.5; var r := a.dir.cross(Vector3.UP); var O: Array = []; var vu := {}
	for z: float in [0.0, 24.0, 44.0]: # tout ce qui est arrêté devant : [début, fin, gauche, droite] par rapport à sa voie
		var c := a.pos + a.dir * z; var g := Vector2i(floori(c.x / 32.0), floori(c.z / 32.0))
		for ij in 9:
			var k := g + Vector2i(ij % 3 - 1, floori(ij / 3.0) - 1); if vu.has(k): continue
			vu[k] = true
			for o: Array in gr.get(k, []):
				if o[3] != null and o[3] == a or (o[1] as Vector3).length_squared() > 1.0: continue
				var w: Vector3 = o[0] - a.pos; var s := w.dot(a.dir); if s < 0.5 or s > 46.0 or absf(w.y) > 4.0: continue
				var m := _pt(a, a.L * 0.3 + s); var x: float = (o[0] - m).dot(r); var t := _large(o, a.dir); var u := _long(o, a.dir); if absf(x) < 11.0: O.append([s - u, s + u, x - t, x + t])
	O.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0]); var G := _gabarit(a); var ch := []
	for sg: float in [-1.0, 1.0]: # par la gauche, par la droite
		var e := 0.0; var deb := 1e9; var fin := 0.0
		for tour in 4:
			var avant := e
			for o: Array in O:
				if (deb < 1e8 and o[0] > fin + 9.0) or o[2] > maxf(e, 0.0) + la + 0.4 or o[3] < minf(e, 0.0) - la - 0.4: continue
				if o[2] > e + la + 0.4 or o[3] < e - la - 0.4: if o[2] > la + 0.4 or o[3] < -la - 0.4: continue
				deb = minf(deb, o[0]); fin = maxf(fin, o[1]); e = minf(e, o[2] - la - 0.6) if sg < 0.0 else maxf(e, o[3] + la + 0.6)
			if e == avant: break
		if deb < 1e8 and (-e <= G.x if sg < 0.0 else e <= G.y): ch.append([absf(e) + (0.8 if sg > 0.0 else 0.0), e, deb, fin])
	if ch.is_empty(): return
	ch.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0]); var c: Array = ch[0]; var e: float = c[1]; var s0 := a.L * 0.6; var s1: float = a.L * 0.3 + c[2] - 0.3; var veut := absf(e) * 1.45 + 0.6
	if s1 - s0 < veut: # trop près pour braquer : il recule un peu, s'il a la place
		var m := veut - (s1 - s0) + 0.4; for b in autos: if b != a: var w := b.pos - a.pos; if w.dot(a.dir) < 0.0 and w.dot(a.dir) > -(a.L + b.L) * 0.5 - m - 0.8 and absf(w.dot(r)) < 2.0: m = 0.0; break
		if m > 0.0 and m < 7.0: a.rec = m; return
		if s1 - s0 < absf(e) * 0.95: return
	var s2: float = a.L * 0.8 + c[3] + 0.6; var s3 := s2 + maxf(7.0, absf(e) * 2.6); var de := a.P[a.i + 1] - a.P[a.i]; var f := _pt(a, s3) - _pt(a, s3 - 2.0); if absf(de.signed_angle_to(f, Vector3.UP)) > 0.8: s3 = s2 + maxf(4.5, absf(e) * 1.7)
	for b in autos: # quelqu'un en face, ou déjà en train de passer
		if b == a or b.pos.distance_squared_to(a.pos) > 8000.0: continue
		var w := b.pos - a.pos; var s := w.dot(a.dir); var x := w.dot(r)
		if s > 0.0 and b.dir.dot(a.dir) < -0.3 and absf(x - e) < la + 1.5 and s < s3 + 4.0 + b.v * (s3 / 4.5) and (b.v > 0.6 or s < s3 + 2.0): return
		if s > -14.0 and s < s3 and not b.dv.is_empty() and b.dir.dot(a.dir) < 0.0: return
		if s < 0.0 and s > -8.0 - b.v * 2.0 and b.v > 1.0 and b.dir.dot(a.dir) > 0.3 and absf(x - e) < 1.8: return
	if jeu.veh and jeu.veh.vit > 2.0: var w: Vector3 = jeu.veh.global_position - a.pos; if w.length() < 45.0 and absf(w.dot(r) - e) < 2.6 and (jeu.veh.linear_velocity as Vector3).dot(a.dir) * w.dot(a.dir) < 0.0: return
	a.dv = [s0, s1, s2, s3, e]; a.att = 0.0; a.large = false; a.tk = 0.0
func _avance_ecart(a: Auto, ds: float) -> void:
	if a.dv.is_empty(): return
	for k in 4: a.dv[k] -= ds
	a.cl = 0; if a.dv[0] > -3.0 or a.dv[2] > a.L * 0.6: a.cl = 4 if a.dv[4] < 0.0 else 2
	elif a.dv[3] > 0.0: a.cl = 2 if a.dv[4] < 0.0 else 4
	if a.dv[3] < 0.0: a.dv = []
func _touche(a: Auto, m := 0.22) -> bool: ## la voiture du joueur est-elle vraiment sur son passage ?
	var v: Vehicule = jeu.veh; var I := a.X.affine_inverse(); var la: float = Modele.data()[a.id].la * 0.5 + m; var L := a.L * 0.5 + m
	for x: float in [-0.5, 0.0, 0.5]:
		for z: float in [-0.5, -0.25, 0.0, 0.25, 0.5]: var q := I * (v.global_transform * Vector3(x * v.d.la, 0, z * v.d.l)); if absf(q.x) < la and absf(q.z) < L: return true
	return false
func _tourne(q: Vector3, c: Vector3, moi: Auto) -> bool: ## une voiture arrive-t-elle sur l'anneau (centre c), juste avant ce point ?
	var ray := q.distance_to(c)
	for b in autos:
		if b == moi or b.pos.distance_squared_to(q) > 280.0 or absf(b.pos.distance_to(c) - ray) > 3.5: continue
		var r := q - b.pos; if r.dot(b.dir) > -3.5: return true
	return false
func _conduit(a: Auto, dt: float) -> void:
	a.tk -= dt; var att := a.gap
	if a.tk < 0.0: a.tk = 0.16 + 0.01 * a.k; _regarde(a)
	else: a.gap -= (a.v - a.vg) * dt
	if a.rec > 0.0: # petite marche arrière avant de contourner
		var ds := minf(1.5 * dt, a.rec); a.rec -= ds; a.u -= ds; a.v = 0.0; a.fr = false
		while a.u < 0.0 and a.i > 0: a.i -= 1; a.u += a.P[a.i].distance_to(a.P[a.i + 1])
		if a.u < 0.0: a.u = 0.0; a.rec = 0.0
		if a.rec <= 0.0: a.att = 9.0; a.tk = 0.0
		_place(a); return
	_contourne(a, dt)
	att = a.gap; var va := a.vg; var am := 2.4; var vm := a.v0 if a.dv.is_empty() else minf(a.v0, 10.0 if a.lk[2] == "boucle" else 5.0); a.cl = 0
	# virage à venir
	var dd := -a.u; var i := a.i; var n := a.P.size(); var fin := false
	while dd < 34.0 and i < n - 2:
		var s1 := a.P[i + 1] - a.P[i]; var L := s1.length(); dd += L; var s2 := a.P[i + 2] - a.P[i + 1]; var an := s1.angle_to(s2); if an > 0.03 and dd > -2.0: var vc := sqrt(2.9 * minf(L + s2.length(), 24.0) * 0.5 / an); vm = minf(vm, sqrt(vc * vc + 2.0 * 2.6 * maxf(dd - 3.0, 0.0)))
		i += 1
	if i >= n - 2 and dd < 34.0: fin = true
	# feux et priorités
	while not a.stops.is_empty() and a.stops[0][0] < a.i: var s: Array = a.stops.pop_front(); a.set_meta("sort", s[1])
	if not a.stops.is_empty():
		var s: Array = a.stops[0]; var d := -a.u - a.L * 0.8; for k in range(a.i, int(s[0])): d += a.P[k].distance_to(a.P[k + 1])
		if s[4] != 0.0 and d < 34.0: a.cl = 2 if s[4] > 0.0 else 4
		if d < 45.0:
			var arret := false; if s[3]: arret = fmod(jeu.main.atmos.time + (15.0 if s[2] == 1 else 0.0), 30.0) >= 12.0
			if ronds.has(s[1]):
				if d < 11.0: arret = _tourne(Reseau.N[s[1]], ronds[s[1]], a)
			elif not arret and d < 11.0:
				var o: Array = occ.get(s[1], []); var tps: float = jeu.main.atmos.time
				if o.is_empty() or o[0] == a or tps - o[1] > 4.5 or tps < o[1] or o[2] == a.get_meta("dep"): occ[s[1]] = [a, tps, a.get_meta("dep")]
				else: arret = true
			if arret and d > -1.0 and a.v * a.v / 11.0 < d + 2.0 and d + 1.0 < att: att = maxf(d + 1.0, 0.1); va = 0.0
	var f := 1.0 - pow(a.v / maxf(vm, 0.5), 4.0); if att < 90.0: var ss := (7.0 if a.large else 2.6) + maxf(a.v * 1.15 + a.v * (a.v - va) / (2.0 * sqrt(am * 4.0)), 0.0); f -= pow(ss / maxf(att, 0.3), 2.0)
	var ac := clampf(am * f, -9.0, am); a.fr = ac < -0.9 or a.v < 0.3; a.v = maxf(a.v + ac * dt, 0.0); a.bloc = a.bloc + dt if a.v < 0.4 and a.gap < 8.5 else 0.0
	if a.v > 3.0: a.kl = 0
	if a.bloc > 2.6 and a.kl < 2 and not a.ob.is_empty() and a.ob[3] == null and a.pos.distance_to(jeu.pos()) < 14.0 and not jeu.foule.hum.pres(a.pos, 30.0): a.kl += 1; a.bloc = -rng.randf_range(3.0, 7.0); if Sons.I: Sons.I.jouer("klaxon", 0.6, a.pos, rng.randf_range(0.85, 1.2))
	# avance
	a.u += a.v * dt; _avance_ecart(a, a.v * dt)
	while a.i < a.P.size() - 2:
		var L := a.P[a.i].distance_to(a.P[a.i + 1])
		if a.u < L: break
		a.u -= L; a.i += 1
	if a.P.size() - a.i < 6 or fin: if not _suite(a) and a.i >= a.P.size() - 2 and a.u > a.P[-2].distance_to(a.P[-1]) - a.L: a.v = 0.0; if a.pos.distance_to(jeu.pos()) > 60.0: a.pos = Vector3(0, -900, 0)
	if a.i > 40: a.P = a.P.slice(a.i - 2); var de := a.i - 2; a.i = 2; for s: Array in a.stops: s[0] -= de
	if a.pos.y > -500.0: _place(a)

# --- près du joueur ---
func _proches(p: Vector3) -> void:
	var C: Array = []; for a in autos: var d := a.pos.distance_to(p); if d < rnear or a.phys: C.append([d - (100.0 if a.phys else (6.0 if a.veh else 0.0)), a])
	var g := Vector2i(floori(p.x / 64.0), floori(p.z / 64.0)); for j in range(-1, 2): for i in range(-1, 2): for a: Auto in gares.get(g + Vector2i(i, j), []): var d := a.pos.distance_to(p); if d < rnear * 0.62 or a.phys: C.append([d * 1.5 - (100.0 if a.phys else (6.0 if a.veh else 0.0)), a])
	C.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0]); var G := {}; for i in mini(C.size(), maxnear): G[C[i][1]] = true
	for a: Auto in pres_.duplicate(): if not G.has(a) and not (a.phys and a.pos.distance_to(p) < 130.0): _rendre(a)
	for a: Auto in G: if a.veh == null: _incarne(a); break # un seul par passage : pas de saccade
func _incarne(a: Auto) -> void:
	var v: Vehicule; var P: Array = pool.get(a.id, [])
	if P.is_empty(): v = Vehicule.neuf(a.id, 1); v.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC; v.freeze = true; v.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; jeu.main.add_child(v); jeu.effets.suivre(v); v.choc.connect(_choc.bind(v)); _chauffeur(v)
	else: v = P.pop_back()
	v.visible = true; v.process_mode = Node.PROCESS_MODE_INHERIT; v.collision_layer = 2; v.m.teinte(a.c, Color(String(v.c.c2)), 0.5); v.global_transform = a.X; for i in v.comp.size(): v.comp[i] = v.det
	a.veh = v; v.set_meta("auto", a); if v.has_meta("pilote"): (v.get_meta("pilote") as Node3D).visible = not a.gare
	pres_.append(a)
func _chauffeur(v: Vehicule) -> void:
	var im := rng.randi() % Foule.MOD.size(); var c := Perso.neuf(Foule.MOD[im], 2); c.set_meta("m", im); v.m.corps.add_child(c); c.anim = "volant"; var s: Array = v.d.siege; c.scale = Vector3.ONE * 0.92; c.position = Vector3(s[0], s[1], s[2]) - Vector3(0, c.J[0].y * 0.92 - 0.06, 0); c.couleurs({1: Color(rng.randf_range(0.02, 0.4), rng.randf_range(0.02, 0.35), rng.randf_range(0.02, 0.4))}); c.maj(9.0); v.set_meta("pilote", c)
func _rendre(a: Auto) -> void:
	pres_.erase(a); var v := a.veh; a.veh = null; a.dv = []; a.rec = 0.0; if v == null or not is_instance_valid(v): return
	if a.phys: a.phys = false; jeu.main.sol.foyers.erase(v); if a.gare: a.X = v.global_transform; a.pos = v.global_position
	v.freeze = true; v.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; v.linear_velocity = Vector3.ZERO; v.reparer(); v.visible = false; v.process_mode = Node.PROCESS_MODE_DISABLED; v.collision_layer = 0; v.global_position = Vector3(0, -800, 0); if not pool.has(a.id): pool[a.id] = []
	pool[a.id].append(v)
func _choc(f: float, p: Vector3, v: Vehicule) -> void: if v.has_meta("auto") and f > 1.6: var a: Auto = v.get_meta("auto"); if a.veh == v: a.dv = []; a.rec = 0.0; a.acc = maxf(a.acc, rng.randf_range(5.0, 9.0) if f > 4.0 else rng.randf_range(2.5, 4.5)); if f > 2.6: jeu.foule.hum.accident(p, f, a)
func _liberer(a: Auto) -> void: ## passe en vraie physique
	var v := a.veh; a.phys = true; a.tph = 0.0; v.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT; v.freeze = false; v.reset_physics_interpolation(); v.linear_velocity = a.dir * a.v; v.angular_velocity = Vector3.ZERO; v.moteur_on = not a.gare; v.main = 1.0 if a.gare else 0.0; v.gaz = 0.0; v.frein = 0.0; if not v in jeu.main.sol.foyers: jeu.main.sol.foyers.append(v)
func _pres(a: Auto, dt: float, p: Vector3, vp: Vector3) -> void:
	var v := a.veh; if v == null: return
	v.m.feu = 0.0 if a.gare else (1.0 if jeu.main.atmos.nightf > 0.3 else 0.0)
	if not a.phys:
		v.global_transform = a.X; v.vit = a.v; v.braq = a.braq; v.frein = 1.0 if a.fr and not a.gare else 0.0; for i in v.rot.size(): v.rot[i] += a.v * dt / v.wr[i]
		v.m.mat.set_shader_parameter("cligno", Vector2(1.0 if a.cl == 2 else 0.0, 1.0 if a.cl == 4 else 0.0) * float(fmod(jeu.main.atmos.time * 1.45, 1.0) > 0.5)); var r := a.pos - p; var d := r.length(); var f := -(r / maxf(d, 0.1)).dot(a.dir * a.v - vp); var ray: float = (a.L + (jeu.veh.d.l if jeu.veh else 0.6)) * 0.5
		if jeu.veh and d < ray + 0.5 + maxf(f, 0.0) * 0.16 and absf(r.y) < 4.0 and (vp.length_squared() > 4.0 or _touche(a)): _liberer(a)
		else:
			for o: Auto in pres_: if o.phys and o != a and o.pos.distance_to(a.pos) < (o.L + a.L) * 0.5 + 0.4 + o.veh.linear_velocity.length() * 0.10 and (o.veh.linear_velocity.length_squared() > 1.0): _liberer(a); break
		return
	a.tph += dt; a.pos = v.global_position; a.dir = -v.global_basis.z; a.X = v.global_transform; a.acc = maxf(a.acc - dt, 0.0); var s := v.linear_velocity.length(); v.mouille = jeu.main.atmos.rain; if a.gare: if a.tph > 4.0 and s < 0.05 and a.pos.distance_to(p) > 14.0: a.phys = false; v.freeze = true; v.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; jeu.main.sol.foyers.erase(v)
	if a.gare: return
	for z in 6: if a.i < a.P.size() - 2 and (a.pos + a.dir * 1.0 - a.P[a.i + 1]).dot(a.P[a.i + 1] - a.P[a.i]) > 0.0: a.i += 1
	var sg := a.P[a.i + 1] - a.P[a.i]; a.u = clampf((a.pos - a.dir * a.L * 0.3 - a.P[a.i]).dot(sg.normalized()), 0.0, sg.length()); a.v = maxf(v.vit, 0.0); if a.P.size() - a.i < 6: _suite(a)
	var w := float(fmod(jeu.main.atmos.time * 1.45, 1.0) > 0.5) * float(a.acc > 0.0); v.m.mat.set_shader_parameter("cligno", Vector2(w, w)); a.tk -= dt; if a.tk < 0.0: a.tk = 0.2; _regarde(a)
	if a.acc > 0.0: v.gaz = 0.0; v.frein = 1.0 if v.vit > 1.0 else 0.0; v.main = 1.0; v.dir = 0.0; return
	_avance_ecart(a, v.vit * dt); _contourne(a, dt); v.main = 0.0
	if a.rec > 0.0: a.rec -= maxf(-v.vit, 0.15) * dt; v.gaz = 0.0; v.dir = 0.0; v.frein = 0.6 if v.vit > -1.6 else 0.0; if a.rec <= 0.0: a.att = 9.0
	if a.rec > 0.0: return
	var c := _pt(a, (7.0 if a.dv.is_empty() else 4.6) + s * 0.45); var l := v.global_transform.affine_inverse() * c; v.dir = clampf(atan2(l.x, -l.z) * 3.2, -1.0, 1.0); var vt := (a.v0 * 0.6 if a.gap > 12.0 else (0.0 if a.gap < (7.5 if a.large else 4.0) else 3.0)) if a.dv.is_empty() else (3.6 if a.gap > 3.0 else 0.0); v.gaz = clampf((vt - s) * 0.4, 0.0, 0.6); v.frein = clampf((s - vt) * 0.3, 0.0, 1.0)
	if a.tph > 2.5 and a.dv.is_empty(): var e := Geometry3D.get_closest_point_to_segment(a.pos, a.P[a.i], a.P[a.i + 1]).distance_to(a.pos); if e < 0.9 and a.dir.dot(sg.normalized()) > 0.985 and a.pos.distance_to(p) > 11.0 and v.degats < 0.5: a.phys = false; v.freeze = true; v.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; jeu.main.sol.foyers.erase(v)
	if (a.pos.distance_to(p) > 125.0): _rendre(a); a.pos = Vector3(0, -900, 0)
func _dessine(p: Vector3, dt: float) -> void:
	var n := {}; var nf := 0; var cp: Vector3 = jeu.cam.global_position
	for a in autos:
		if nf < 90 and a.pos.y > -100.0 and not a.phys: flq.set_instance_transform(nf, Transform3D(a.X.basis, a.pos + a.dir * (a.L * 0.5 + 8.6) + Vector3.UP * 0.05)); nf += 1
		if a.veh or a.pos.y < -100.0 or (not World.hq and not Vue.voit(a.pos, 7.0)): continue
		var pr := a.pos.distance_squared_to(cp) < 3000.0; var cl := a.id + ("*" if pr else ""); var k: int = n.get(cl, 0); if k >= (30 if pr else 44): continue
		var m: MultiMesh = mm[a.id][0 if pr else 1]; m.set_instance_transform(k, a.X); m.set_instance_custom_data(k, Color(a.c.srgb_to_linear(), float(1 if a.fr else 0) + a.cl)); n[cl] = k + 1
	for id: String in mm: _nb(mm[id][0], n.get(id + "*", 0)); _nb(mm[id][1], n.get(id, 0))
	flq.visible_instance_count = nf if jeu.main.atmos.nightf > 0.15 else 0; ts -= dt; if ts > 0.0: return
	ts = 0.35; n.clear(); var g := Vector2i(floori(p.x / 64.0), floori(p.z / 64.0)); var R := ceili(rgare / 64.0)
	for j in range(-R, R + 1):
		for i in range(-R, R + 1):
			for a: Auto in gares.get(g + Vector2i(i, j), []):
				if a.veh or a.pos.distance_squared_to(p) > rgare * rgare: continue
				var pr := a.pos.distance_squared_to(p) < 2500.0; var cl := a.id + ("*" if pr else ""); var k: int = n.get(cl, 0); if k >= (24 if pr else 110): continue
				var m: MultiMesh = mm[a.id][2 if pr else 3]; m.set_instance_transform(k, a.X); m.set_instance_custom_data(k, Color(a.c.srgb_to_linear(), 8.0)); n[cl] = k + 1
	for id: String in mm: _nb(mm[id][3], n.get(id, 0)); _nb(mm[id][2], n.get(id + "*", 0))
func banc(s: float) -> String: ## essai : fait tourner la circulation seule et compte les défauts
	var n := int(s * 30.0); var tch := 0; var bl := 0; var vm := 0.0; var k := 0; var t0 := Time.get_ticks_usec(); var tm: float = jeu.main.atmos.time; var mx := 0.0; var ex := ""
	for i in n:
		jeu.main.atmos.time += 1.0 / 30.0; maj(1.0 / 30.0)
		if i % 15 == 0 and i > 60:
			for a in autos:
				vm += a.v; k += 1; if a.v < 0.3: a.set_meta("arr", int(a.get_meta("arr", 0)) + 1); mx = maxf(mx, int(a.get_meta("arr")) * 0.5); bl += 1 if int(a.get_meta("arr")) > 70 else 0
				else: a.set_meta("arr", 0)
				if a.has_meta("arr") and int(a.get_meta("arr")) == 71: ex += " %s(%d,%d gap %.1f)" % [a.id, a.pos.x, a.pos.z, a.gap]
				for b in autos: if b != a and a.pos.distance_squared_to(b.pos) < 4.0: tch += 1
	jeu.main.atmos.time = tm; var o := "autos %d, vitesse moyenne %.0f km/h, superposées %d/%d, bloquées %d, arrêt max %.0f s, %.2f ms par image%s" % [autos.size(), vm / maxf(k, 1) * 3.6, tch, k, bl, mx, (Time.get_ticks_usec() - t0) / 1000.0 / n, ex]; print(o); return o
