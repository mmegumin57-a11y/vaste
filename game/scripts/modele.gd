class_name Modele extends Node3D
## Apparence d'un véhicule : carrosserie, vitres, roues, pièces mobiles, feux. Aucune physique ici.
static var base := {}
static var mats := {}
var id := ""
var d := {}
var mat: ShaderMaterial
static var plq := false
var vitre: ShaderMaterial
var corps: Node3D
var roues: Array[Node3D] = []
var pieces := {}
var lod := 0
static var _at := {}
static func atelier(vid: String) -> Dictionary: ## pièces d'atelier et zones détachables de ce véhicule ; vide pour les motos, bateaux, avions…
	if _at.is_empty(): _at = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/atelier.json"))
	return _at.get(vid, {})

static var lam := {} # place des feux, écrite par tools/vehicles/feux.py
static var pri := {} # commandes tenues par Rato, écrites par tools/vehicles/prises.py
static func prise(vid: String) -> Dictionary: ## {"G", "D": [centre, axe vers le pouce, rayon]}, ou vide
	if pri.is_empty(): pri = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/prises.json"))
	return pri.get(vid, {})
static func lampes(vid: String) -> Array:
	if lam.is_empty(): lam = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/feux.json"))
	return lam.get(vid, [])
static func data() -> Dictionary:
	if base.is_empty(): base = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/vehicules.json"))
	return base

static func neuf(vid: String, niveau := 0) -> Modele:
	var m := Modele.new(); m.id = vid; m.lod = niveau; m.d = data()[vid]; m._bati(); return m

func _mesh(n: String, p: Node3D) -> MeshInstance3D:
	var k := n; if lod > 0 and FileAccess.file_exists("res://assets/models/%s_1.vmsh" % n): k = n + "_1"
	var i := MeshInstance3D.new(); i.mesh = Vmsh.load_mesh(k); i.layers = 1 | (1 << 9)
	for s in i.mesh.get_surface_count(): i.set_surface_override_material(s, vitre if (i.mesh as ArrayMesh).surface_get_name(s) == "verre" else mat)
	p.add_child(i); i.set_meta("n", n); mailles.append(i); return i

var mailles: Array[MeshInstance3D] = []
func alleger(r := 30.0) -> void: ## rivaux et voitures garées : modèle fin de près seulement, ombre toujours dessinée avec le modèle léger
	if lod > 0: return
	for i in mailles:
		var n := "%s_1" % i.get_meta("n"); if not FileAccess.file_exists("res://assets/models/%s.vmsh" % n): continue
		i.visibility_range_end = r; i.visibility_range_end_margin = 2.0; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for k in 2:
			var j := MeshInstance3D.new(); j.mesh = Vmsh.load_mesh(n); j.layers = i.layers
			for s in j.mesh.get_surface_count(): j.set_surface_override_material(s, vitre if (j.mesh as ArrayMesh).surface_get_name(s) == "verre" else mat)
			if k == 0: j.visibility_range_begin = r; j.visibility_range_begin_margin = 2.0
			else: j.visibility_range_end = r; j.visibility_range_end_margin = 2.0; j.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			i.add_child(j)

func _bati() -> void:
	mat = ShaderMaterial.new(); mat.shader = load("res://shaders/vehicule.gdshader"); if not plq: plq = true; mat.shader.set_default_texture_parameter("plaques", load("res://assets/ui/plaques.png")); mat.shader.set_default_texture_parameter("car_", load("res://assets/ui/car.png"))
	mat.set_shader_parameter("plaque", absi(hash(id)) % 16); vitre = ShaderMaterial.new(); vitre.shader = load("res://shaders/verre.gdshader"); if d.get("genre", "") == "sousmarin": vitre.set_shader_parameter("opaque", 0.10)
	if id == "orbe": mat.set_shader_parameter("neon", Color("38d8ff")) # lumières de la soucoupe
	if id == "police": mat.set_shader_parameter("neon", Color("2f6bff")) # rampe bleue de la patrouille
	var F := lampes(id); if not F.is_empty(): mat.set_shader_parameter("lampes", Vector4(F[0], F[1], F[2], F[3])); mat.set_shader_parameter("ambre", Vector2(F[4], F[5]))
	corps = Node3D.new(); add_child(corps); _mesh("v_" + id, corps)
	var A := atelier(id); demi = float(d.get("l", 4.4)) * 0.5; if not A.is_empty(): for q: ShaderMaterial in [mat, vitre]: _zones(q, A)
	mat.set_shader_parameter("demi", demi); vitre.set_shader_parameter("demi", demi)
	for w: Dictionary in d.get("roues", []):
		var n := Node3D.new(); n.position = Vector3(w.p[0], w.p[1], w.p[2]); add_child(n); var t := Node3D.new(); n.add_child(t); var r := _mesh(w.m, t)
		if w.p[0] < -0.01: r.rotation.y = PI
		roues.append(n)
	for p: Dictionary in d.get("pieces", []):
		var n := Node3D.new(); n.position = Vector3(p.p[0], p.p[1], p.p[2]); corps.add_child(n); _mesh(p.m, n); pieces[p.n] = n; if p.has("de"): n.reparent(pieces[p.de], false) # pièce portée par une autre
	repos()

func assiette() -> void: ## avion à roulette de queue posé dans une vitrine : le nez se lève, comme au sol dans le jeu
	if not d.has("assiette"): return
	var a: Array = d.assiette; var p := Vector3(0, 0, a[1]); corps.transform = Transform3D(Basis.IDENTITY, p) * Transform3D(Basis(Vector3.RIGHT, a[0]), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -p)
func train(k: float) -> void: ## train d'atterrissage : 0 sorti, 1 rentré. Les jambes se replient, puis les trappes se ferment
	for p: Dictionary in d.get("pieces", []):
		if not p.has("tr"): continue
		var n: Node3D = pieces[p.n]; var t: Array = p.tr; var j := smoothstep(0.0, 0.72, k) if p.has("cache") else smoothstep(0.62, 1.0, k); n.basis = Basis(Vector3(t[0], t[1], t[2]), float(t[3]) * j); n.visible = not (p.has("cache") and k >= 0.90); if p.has("gl"): n.position = Vector3(p.p[0] + p.gl[0] * j, p.p[1] + p.gl[1] * j, p.p[2] + p.gl[2] * j)
func repos(bas := 0.0) -> void: ## engins articulés : pose à l'arrêt (garage, menus, photos)
	match String(d.get("genre", "")):
		"marcheur": Marcheur.debout(self, d, bas)
		"attelage": Attelage.debout(self, d)
		"jetpack": if pieces.has("harnais"): (pieces.harnais as Node3D).visible = false
func regle(k: String, v: Variant) -> void: ## change un réglage de la carrosserie, y compris sur les pièces ouvertes ou ajoutées
	mat.set_shader_parameter(k, v); if mats_.size() > 0: for q: ShaderMaterial in mats_: q.set_shader_parameter(k, v)
func noircir(o: Vector3, k: float) -> void: ## tôle brûlée autour du moteur
	regle("foyer", Vector4(o.x, o.y, o.z, k)); if matr: matr.set_shader_parameter("foyer", Vector4.ZERO)
var phare := Color.WHITE # couleur des phares
var deco: Deco; var deco_cle := ""; var deco_vif := false # décoration : image en cours, ce qu'elle montre, vrai pendant qu'on la modifie
func garder_roues() -> void: ## donne aux roues leur propre matière
	if matr == null: _lisse(); for n in roues: _rhabille(n, matr)
func teinte(c1: Color, c2 := Color(0.02, 0.02, 0.025), metal := 0.6, matte := 0.0, nacre := 0.0) -> void:
	regle("peinture", c1); regle("peinture2", c2); regle("metal", metal); regle("mat_", matte); regle("nacre", nacre)

var nb := 0
var feu := 0.0
var clign := 0
var plie := 0.0
var plie_v := false
var jets: Array[MeshInstance3D] = []
var phares: Array[SpotLight3D] = []
# --- tôle froissée, pièces qui s'ouvrent ou s'arrachent ---
const NB := 10
var B: Array[Vector4] = []; var C: Array[Vector4] = [] # mêmes données que le shader : point + rayon, direction + enfoncement
var demi := 2.2; var fend := 0.0; var casse := Vector4.ZERO; var coups := [0.0, 0.0] # force reçue à l'avant et à l'arrière
var mats_: Array[ShaderMaterial] = [] # copies de la matière : pièces à part, pièces ajoutées, roues d'une voiture accidentée
var mate: ShaderMaterial; var matr: ShaderMaterial; var matm: ShaderMaterial
var zones := {} # pièces dessinées à part : 1 capot, 2 pare-chocs avant, 4 pare-chocs arrière, 8 et 16 portières -> {n, e} ; e : 1 ouverte, 2 qui pend, 3 partie
var eq := {}; var perso := {}; var baie: Node3D
signal arrache(piece: Node3D, centre: Vector3, taille: Vector3) # pièce qui se détache : le véhicule la jette dans le décor
func _zones(q: ShaderMaterial, A: Dictionary) -> void:
	var cp: Array[Vector3] = []; for i in 4: cp.append(Vector3(A.cp[i][0], A.cp[i][1], A.cp[i][2]) if i < A.cp.size() else Vector3(0, 0, 9))
	q.set_shader_parameter("z_cp", cp); q.set_shader_parameter("z_cy", Vector2(A.cy[0], A.cy[1])); q.set_shader_parameter("z_cb", Vector3(A.cb[0], A.cb[1], A.cs)); q.set_shader_parameter("z_av", Vector2(A.av[0], A.av[1])); q.set_shader_parameter("z_ar", Vector2(A.ar[0], A.ar[1]))
func _copie(garde := 0, bosse_ := true) -> ShaderMaterial:
	var q: ShaderMaterial = mat.duplicate(); q.set_shader_parameter("ouvert", 0); q.set_shader_parameter("garde", garde); q.set_shader_parameter("fp", 0.0); q.set_shader_parameter("fre", -1); q.set_shader_parameter("baquet", Vector4.ZERO); if garde == 0: q.set_shader_parameter("ote", 0)
	if not bosse_: q.set_shader_parameter("nbosses", 0)
	mats_.append(q); return q
func _entiere() -> ShaderMaterial: ## matière des pièces ajoutées : bosselée comme la caisse, jamais découpée
	if mate == null: mate = _copie()
	return mate
func _lisse() -> ShaderMaterial: ## matière des roues et du moteur : jamais bosselée
	if matr == null: matr = _copie(0, false)
	return matr
func enfonce(p: Vector3) -> Vector3: ## même calcul que dans tole.gdshaderinc, sans les plis
	var o := p; var cel := 1.0 - 0.25 * smoothstep(0.62, 0.30, absf(o.z) / demi)
	for i in B.size():
		var a := Vector3(C[i].x, C[i].y, C[i].z); var e := p - Vector3(B[i].x, B[i].y, B[i].z); var f := C[i].w * cel; var h := e.dot(a); var s := (e - a * h).length_squared() / (B[i].w * B[i].w); if s >= 1.0: continue
		p += a * f * (1.0 - s) * (1.0 - s) * (1.0 + 2.0 * s) * clampf(1.0 - h / (0.30 + f * 2.4), 0.0, 1.0)
	return p
func cabosser(p: Vector3, dirv: Vector3, f: float, force := 0.0, large := 0.0) -> void: ## f : enfoncement en mètres, large : étendue du contact. Un choc au même endroit creuse la bosse, un petit choc n'efface jamais une grosse
	var k := -1; var mini_ := 0
	for i in B.size():
		if Vector3(B[i].x, B[i].y, B[i].z).distance_to(p) < 0.60 and Vector3(C[i].x, C[i].y, C[i].z).dot(dirv) > 0.3: k = i
		if C[i].w < C[mini_].w: mini_ = i
	nb += 1; fend = clampf(fend + force * 0.022, 0.0, 0.85); var ra: float = minf(0.55 + f * 1.4 + large * 0.9, 2.1)
	if k >= 0: dirv = (dirv * f + Vector3(C[k].x, C[k].y, C[k].z) * C[k].w).normalized(); f = minf(maxf(C[k].w, f) + minf(C[k].w, f) * 0.35, Conduite.CHOC_TOLE_MAX); p = p.lerp(Vector3(B[k].x, B[k].y, B[k].z), 0.5); ra = maxf(ra, B[k].w)
	elif B.size() < NB: k = B.size(); B.append(Vector4()); C.append(Vector4())
	elif f <= C[mini_].w: _abime(p, force); return
	else: k = mini_
	B[k] = Vector4(p.x, p.y, p.z, ra); C[k] = Vector4(dirv.x, dirv.y, dirv.z, f)
	_lisse()
	for n: Node3D in roues: _rhabille(n, matr)
	for n: Node3D in pieces.values(): _rhabille(n, matr)
	_bosseler(); _abime(p, force)
	for i in roues.size(): # roue poussée et mise de travers par la tôle
		var w: Array = d.roues[i].p; var o := Vector3(w[0], w[1], w[2]); var e := ((enfonce(o) - o) * 0.9).limit_length(0.24); roues[i].position.x = o.x + e.x; roues[i].position.z = o.z + e.z; if id_auto(): carr[i] = clampf(e.x * 1.6 + signf(o.x) * absf(e.z) * 0.9, -0.22, 0.22); roues[i].rotation.z = carr[i]
	_reculer()
var carr := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0] # inclinaison de chaque roue poussée par la tôle
func perdre_roue(i: int) -> Node3D: ## cache la roue et en rend une copie à jeter dans le décor
	var w := roues[i]; if not w.visible: return null
	var n: Node3D = w.duplicate(); w.visible = false; n.transform = Transform3D.IDENTITY; return n
func _reculer() -> void: ## le moteur recule avec l'avant (ou l'arrière) de la voiture au lieu de traverser la tôle
	if baie == null or bloc == null: return
	var M: Array = atelier(id).mo; var o := Vector3(0, M[2], -M[1]); var f := o + Vector3(0, 0.35, 0.42 if M[6] else -0.42); bloc.position = o + (enfonce(f) - f)
var bloc: Node3D
func id_auto() -> bool: return d.get("genre", "") == "voiture"
func _bosseler() -> void:
	var b := B.duplicate(); var c := C.duplicate(); b.resize(NB); c.resize(NB); var L: Array[ShaderMaterial] = [mat, vitre]; L.append_array(mats_); for z: Dictionary in zones.values(): if z.has("v"): L.append(z.v)
	for q: ShaderMaterial in L:
		if q == matr or q == matm: continue
		q.set_shader_parameter("bosses", b); q.set_shader_parameter("creux", c); q.set_shader_parameter("nbosses", B.size())
	for z: Dictionary in zones.values(): if z.has("v"): z.v.set_shader_parameter("fissure", fend)
	vitre.set_shader_parameter("fissure", fend)
func _rhabille(n: Node, q: ShaderMaterial) -> void:
	if n.has_meta("fr"): return # freins et liserés gardent leur matière
	if n is MeshInstance3D: for s in (n as MeshInstance3D).get_surface_override_material_count(): if n.get_surface_override_material(s) != vitre: n.set_surface_override_material(s, q)
	for e in n.get_children(): _rhabille(e, q)
func _abime(p: Vector3, force: float) -> void: ## phares cassés, capot qui saute, pare-chocs et ailerons arrachés
	if not id_auto() or force < 5.0: return
	var av := p.z < -demi * 0.45; var ar := p.z > demi * 0.45; var cp := 1 if p.x >= 0.0 else -1
	if absf(p.x) > float(d.la) * 0.28 and not ar: _flanc(cp, force * (0.45 if av else 1.0))
	if not av and not ar: return
	if force > 7.0: for i in 2: var x := -1.0 if i == 0 else 1.0; if p.x * x > -0.18 or force > 17.0: casse[i + (0 if av else 2)] = 1.0
	regle("casse", casse); var j := 0 if av else 1; coups[j] += force; var t: float = coups[j]; var A := atelier(id); if A.is_empty(): return
	var zp := 2 if av else 4; var sg := 1.0 if p.x >= 0.0 else -1.0
	if t > Conduite.CHOC_PARECHOC * 1.7 or t > Conduite.CHOC_PARECHOC and int(zones.get(zp, {}).get("e", 0)) == 2: _partir(zp)
	elif t > Conduite.CHOC_PARECHOC: _pend(zp, sg)
	if av == (float(A.cs) > 0.0): # le capot est du côté du choc
		if t > Conduite.CHOC_CAPOT * 2.2 and int(zones.get(1, {}).get("e", 0)) == 2: _partir(1)
		elif t > Conduite.CHOC_CAPOT: _pend(1, sg)
	for n: String in (["lame"] if av else ["ail", "diff"]): if eq.has(n) and t > Conduite.CHOC_PARECHOC * (0.7 if av else 1.2): var m_: Node3D = eq[n]; eq.erase(n); if is_instance_valid(m_): _jeter(m_, _centre(m_))
var flanc := {-1: 0.0, 1: 0.0} # force reçue par chaque côté
func _flanc(sg: int, force: float) -> void: ## choc de côté : la serrure lâche, la portière bat, puis s'arrache
	var P := portes(id); if P.is_empty() or P.o in ["v", "s"]: return
	flanc[sg] += force; var t: float = flanc[sg]; if t <= Conduite.CHOC_PORTE: return
	var z := 8 if sg < 0 else 16; if not zones.has(z): porte(sg, 0.08)
	var Z: Dictionary = zones[z]; if int(Z.e) == 3: return
	if t > Conduite.CHOC_PORTE * 2.2 and int(Z.e) == 2:
		Z.e = 3; var lo := Vector2(9, 9); var hi := -lo; for a: Array in P.c: var c := Vector2(a[0], a[1]); lo = lo.min(c); hi = hi.max(c)
		arrache.emit(Z.n, sur_porte(sg, float(Z.a), enfonce(Vector3(sg * (float(d.la) * 0.5 - 0.10), (lo.y + hi.y) * 0.5, (lo.x + hi.x) * 0.5))), Vector3(0.16, hi.y - lo.y, hi.x - lo.x)); if is_instance_valid(Z.n) and is_ancestor_of(Z.n): Z.n.queue_free()
	elif int(Z.e) != 2: Z.e = 2; Z.a = 0.08; Z["va"] = 1.2; Z["sg"] = sg
var va0 := Vector3.ZERO; var acc := Vector3.ZERO
func _battant(Z: Dictionary, v: Vehicule, dt: float) -> void: ## portière sans serrure : freiner ou tourner l'ouvre, l'air et l'accélération la referment
	var sg: int = Z.sg; var k: float = Z.a; var s := v.vit; var f := acc.z * 0.30 * (k + 0.25) - acc.x * sg * 0.22 - 0.0030 * s * absf(s) * k - 1.2 * float(Z.va) - 0.25 * k
	Z.va = clampf(float(Z.va) + f * dt, -5.0, 5.0); k += float(Z.va) * dt
	if k < 0.035: k = 0.035; Z.va = absf(Z.va) * 0.30
	elif k > 0.95: k = 0.95; Z.va = -absf(Z.va) * 0.25
	Z.a = k; angle_p[sg] = k; Z.n.transform = Transform3D(pivot(portes(id), sg, k), charniere(portes(id), sg) + glisse(portes(id), sg, k))
func _centre(n: Node3D) -> AABB:
	var r := AABB(); var u := false
	var L: Array = n.find_children("*", "MeshInstance3D", true, false); L.append(n)
	for m_: Node in L: if m_ is MeshInstance3D: var b: AABB = m_.get_aabb(); r = r.merge(b) if u else b; u = true
	return r
func _jeter(n: Node3D, b: AABB) -> void: arrache.emit(n, b.get_center(), b.size); if n.get_parent() and n.is_inside_tree() and is_ancestor_of(n): n.queue_free()
func _interieur(nom: String, p: Node3D, q: ShaderMaterial = null) -> MeshInstance3D: ## surface du fichier de pièces de cette voiture
	var me := Vmsh.surface("a_" + id, nom); if me == null: return null
	var i := MeshInstance3D.new(); i.mesh = me; i.layers = 1 | (1 << 9); i.set_surface_override_material(0, q if q else _entiere()); i.visibility_range_end = 120.0; i.name = nom; p.add_child(i); return i
func _separer(z: int) -> Dictionary: ## dessine une pièce à part de la caisse, pour l'ouvrir ou la détacher
	if zones.has(z): return zones[z]
	var A := atelier(id); var q := _copie(z); var v: ShaderMaterial = vitre.duplicate(); v.set_shader_parameter("garde", z); v.set_shader_parameter("ouvert", 0); var n := Node3D.new(); corps.add_child(n); var o := Vector3(0, A.ch[0], A.ch[1]) if z == 1 else (Vector3(0, A.av[1], A.av[0]) if z == 2 else Vector3(0, A.ar[1], A.ar[0])); n.position = o
	var t := Node3D.new(); t.name = "t"; t.position = -o; n.add_child(t); var i := MeshInstance3D.new(); i.mesh = mailles[0].mesh; i.layers = 1 | (1 << 9); for s in i.mesh.get_surface_count(): i.set_surface_override_material(s, v if (i.mesh as ArrayMesh).surface_get_name(s) == "verre" else q)
	t.add_child(i); _interieur({1: "dcapot", 2: "dpcav", 4: "dpcar"}[z], t); zones[z] = {"n": n, "t": t, "e": 1, "o": o, "v": v, "q": q, "a": 0.0}; _ouvert()
	if z == 1: _moteur()
	else: _interieur("fpcav" if z == 2 else "fpcar", corps).set_meta("z", z)
	var p: String = {1: "prise", 2: "lame", 4: "diff"}[z]; if eq.has(p): eq[p].reparent(t, false) # la pièce ajoutée suit la tôle qui la porte
	return zones[z]
func _ouvert() -> void:
	var k := 0; for z: int in zones: k |= z
	mat.set_shader_parameter("ouvert", k); vitre.set_shader_parameter("ouvert", k)
func _refermer(z: int) -> void:
	if not zones.has(z): return
	var Z: Dictionary = zones[z]
	if is_instance_valid(Z.n):
		for n: String in ["prise", "lame", "diff"]: if eq.has(n) and is_instance_valid(eq[n]) and Z.n.is_ancestor_of(eq[n]): eq[n].reparent(corps, false)
		Z.n.queue_free()
	mats_.erase(Z.q); zones.erase(z); _ouvert(); if z == 1 and baie: baie.queue_free(); baie = null
	for n in corps.get_children(): if n.get_meta("z", 0) == z: n.queue_free()
func _moteur() -> void: ## baie moteur, accessoires et moteur au niveau acheté
	if matm == null: matm = _copie(0, false)
	if baie: baie.queue_free()
	var A := atelier(id); baie = Node3D.new(); corps.add_child(baie); var niv := clampi(int(perso.get("moteur", 0)), 0, 3)
	for n: String in ["baie", "acc"]: _interieur(n, baie)
	if niv > 0: _interieur("barre%d" % niv, baie, matm)
	var ni := clampi(int(perso.get("turbo", 0)), 0, 3)
	if ni > 0:
		if matn == null: matn = _copie(0, false)
		_interieur("nitro%d" % ni, baie, matn)
	_accents()
	var M: Array = A.mo; var o := Node3D.new(); baie.add_child(o); bloc = o; o.transform = Transform3D(Basis(Vector3.UP, PI if M[6] else 0.0) * Basis.from_scale(Vector3(M[5], M[4], M[3])), Vector3(0, M[2], -M[1])); _reculer()
	for n: String in ["mot", "mot%d" % niv]:
		var me: ArrayMesh = Vmsh.surface("moteur_" + String(M[0]), n)
		if me: var i := MeshInstance3D.new(); i.mesh = me; i.layers = 1 | (1 << 9); i.set_surface_override_material(0, matm); i.visibility_range_end = 60.0; o.add_child(i)
func capot(k: float) -> void: ## ouverture du capot dans le garage, de 0 (fermé) à 1
	var A := atelier(id); if A.is_empty(): return
	if k < 0.004: _refermer(1); return
	var Z := _separer(1); if is_instance_valid(Z.n): Z.n.rotation.x = float(A.cs) * k * 1.22
# --- améliorations visibles : freins, pneus, couleurs du moteur ---
const TEINTE_M := ["2a2b2e", "a01016", "0b3f9e", "c07a10"] # caches et barres : origine, rouge, bleu, or
const TEINTE_F := ["2c2d30", "a01016", "0b3f9e", "d8a106"] # étriers : gris, rouge, bleu, jaune
const JR := 0.284 # rayon de jante pour lequel freins.vmsh est dessiné
static var _fr := {}
static func cotes() -> Dictionary: ## place des freins dans chaque roue, écrite par tools/vehicles/freins.py
	if _fr.is_empty(): _fr = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/freins.json"))
	return _fr
var matc: ShaderMaterial; var matn: ShaderMaterial; var matf: ShaderMaterial; var fr_: Array[Node3D] = []; var depose := false
func _accents() -> void: ## couleur propre à chaque niveau ; celle choisie par le joueur pour ses étriers passe avant
	if matm: matm.set_shader_parameter("accent", Color(TEINTE_M[clampi(int(perso.get("moteur", 0)), 0, 3)]))
	if matn: matn.set_shader_parameter("accent", Color("0b3f9e"))
	if matc: matc.set_shader_parameter("accent", Color("8c1014"))
	if matf: matf.set_shader_parameter("accent", Color(String(perso.etrier)) if perso.has("etrier") else Color(TEINTE_F[clampi(int(perso.get("freins", 0)), 0, 3)]))
func _avg() -> int: ## roue avant gauche
	for i in roues.size(): if d.roues[i].p[0] < 0.0 and d.roues[i].p[2] < 0.0: return i
	return -1
func _pose_fr(nom: String, me: Mesh, p: Node3D, q: ShaderMaterial, loin := 38.0) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = me; i.layers = 1 | (1 << 9); i.set_surface_override_material(0, q); i.visibility_range_end = loin; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.set_meta("fr", nom); p.add_child(i); fr_.append(i); return i
func _freins() -> void: ## disques, étriers et liseré des pneus au niveau acheté ; roue avant gauche démontée dans le garage quand on regarde les freins
	for n in fr_: if is_instance_valid(n): n.queue_free()
	fr_.clear(); if atelier(id).is_empty(): return
	var nf := clampi(int(perso.get("freins", 0)), 0, 3); var np := clampi(int(perso.get("pneus", 0)), 0, 3); var mis := nf > 0 or depose; var av := _avg()
	for q: ShaderMaterial in [mat, matr]: if q: q.set_shader_parameter("fre", 1 if mis else (-1 if perso.has("etrier") else 0)); q.set_shader_parameter("gomme", float(np))
	if (mis or np > 0) and matf == null: matf = _copie(0, false)
	for i in roues.size():
		var w: Dictionary = d.roues[i]; var g: bool = w.p[0] < -0.01; var t: Node3D = roues[i].get_child(0); var nom := "j_" + jante_ if jante_ != "" else String(w.m); var c: Dictionary = cotes().get(nom, {}); if c.is_empty(): continue
		var tt := jante_ in ["acier", "cercle"]; var ke := Vector2(1, 1); if jante_ != "": ke = Vector2(float(w.w) / (0.29 if tt else 0.27), float(w.r) / (0.43 if tt else 0.345))
		var cote := Basis(Vector3.UP, PI if g else 0.0); var k: float = float(c.r) * ke.y / JR; var ax: float = float(c.z) * ke.x + minf(0.0, float(c.l) * ke.x - 0.058 * k); var pos := cote * Vector3(ax, 0, 0)
		if mis:
			var a := PI - 0.20 if w.p[2] < 0.0 else 0.20; var D := _pose_fr("disque", Vmsh.surface("freins", "disque%d" % nf), t, matf); D.transform = Transform3D(cote.scaled(Vector3.ONE * k), pos)
			var E := _pose_fr("etrier", Vmsh.surface("freins", "etrier%d" % nf), roues[i], matf); E.transform = Transform3D((cote * Basis(Vector3.RIGHT, PI - a if g else a)).scaled(Vector3.ONE * k), pos)
		if np > 0: var L := _pose_fr("lisere", _lisere(nom, c, np), t, matf, 55.0); L.transform = Transform3D(cote * Basis.from_scale(Vector3(ke.x, ke.y, ke.y)), Vector3.ZERO)
		if i == av:
			for n in t.get_children(): if n.get_meta("fr", "") != "disque": n.visible = not depose
			if depose: _demonter(i, w, nom, c, np, k, ke, pos)
static var _lis := {}
static func _lisere(nom: String, c: Dictionary, np: int) -> ArrayMesh: ## fin anneau de couleur posé sur le flanc du pneu
	var cle := "%s%d" % [nom, np]; if _lis.has(cle): return _lis[cle]
	var S := SurfaceTool.new(); S.begin(Mesh.PRIMITIVE_TRIANGLES); var P: Array = c.g; var n := 56; var co := Color(1, [0, 0.3, 0.55, 0.9][np], 0, 14.5 * 8.0 / 255.0)
	for j in P.size():
		for i in n + 1: var a := TAU * i / n; S.set_color(co); S.set_normal(Vector3(1, 0, 0)); S.set_uv(Vector2(0, P[j][1])); S.add_vertex(Vector3(P[j][0], cos(a) * float(P[j][1]), sin(a) * float(P[j][1])))
	for j in P.size() - 1: for i in n: var a := j * (n + 1) + i; var b := a + n + 1; for v: int in [a, a + 1, b, b, a + 1, b + 1]: S.add_index(v)
	_lis[cle] = S.commit(); return _lis[cle]
func _demonter(i: int, w: Dictionary, nom: String, c: Dictionary, np: int, k: float, ke: Vector2, pos: Vector3) -> void: ## moyeu à nu, roue posée contre la caisse, chandelle sous le bas de caisse
	if matc == null: matc = _copie(0, false)
	var r: float = w.r; var sol := roues[i].position.y - r; var x: float = roues[i].position.x; var z: float = roues[i].position.z; var H := _pose_fr("moyeu", Vmsh.surface("freins", "moyeu"), roues[i], matc); H.transform = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * k), pos)
	var B: Array = cotes().bas[id]; var ha := maxf(float(B[0]) - sol, 0.05); var C := _pose_fr("chandelle", Vmsh.surface("freins", "chandelle"), corps, matc); C.position = Vector3(-float(B[2]), sol, -float(B[1])); C.scale = Vector3(0.8, ha, 0.8)
	var t := 0.21; var o := Vector3(-float(d.la) * 0.5 - float(w.w) * 0.5 - r * sin(t) - 0.03, sol + r * cos(t) + float(w.w) * 0.5 * sin(t), z + r * 2.0 + 0.20); var b := Basis(Vector3.BACK, -t) * Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, 0.4) * Basis.from_scale(Vector3(ke.x, ke.y, ke.y))
	var R := _pose_fr("roue", Vmsh.load_mesh(nom), corps, matr if matr else mat); R.transform = Transform3D(b, o); if np > 0: _pose_fr("lisere", _lisere(nom, c, np), corps, matf).transform = R.transform
func demonter(o: bool) -> void: ## garage : roue avant gauche démontée
	if depose == o or atelier(id).is_empty(): return
	depose = o; _freins(); _accents()
static var _po := {}
static func portes(vid: String) -> Dictionary: ## contour, charnière et poignées des portières (portes.json) ; vide si ce véhicule n'en a pas
	if _po.is_empty(): _po = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/portes.json"))
	return _po.get(vid, {})
var angle_p := {} # ouverture de chaque portière : {-1 (gauche) ou 1 (droite): 0 à 1}
func porte(sg: int, k: float) -> void: ## ouvre une portière, de 0 (fermée) à 1 ; sg : -1 gauche, 1 droite
	var P := portes(id); if P.is_empty(): return
	var z := 8 if sg < 0 or (P.o == "v" and P.zi[2] > 0.5) else 16; angle_p[sg] = k # une verrière entière compte comme la porte gauche
	if zones.has(z) and int(zones[z].e) >= 2: # accidentée : elle ne ferme plus, ou elle est partie
		if int(zones[z].e) == 3: 
			if k < 0.002: angle_p.erase(sg)
			return
		zones[z].a = maxf(k, 0.035); zones[z].va = 0.0; k = zones[z].a
	if k < 0.002: angle_p.erase(sg); _refermer(z); return
	if not zones.has(z):
		var c := PackedVector2Array(); for a: Array in P.c: c.append(Vector2(a[0], a[1]))
		for q: ShaderMaterial in [mat, vitre] + mats_: q.set_shader_parameter("z_po", c); q.set_shader_parameter("z_npo", int(P.n)); q.set_shader_parameter("z_pi", Vector4(P.zi[0], P.zi[1], P.zi[2], P.zi[3]))
		var q := _copie(z); var v: ShaderMaterial = vitre.duplicate(); v.set_shader_parameter("garde", z); v.set_shader_parameter("ouvert", 0); var n := Node3D.new(); corps.add_child(n); var o := charniere(P, sg); n.position = o; var t := Node3D.new(); t.position = -o; n.add_child(t)
		var i := MeshInstance3D.new(); i.mesh = mailles[0].mesh; i.layers = 1 | (1 << 9); for s in i.mesh.get_surface_count(): i.set_surface_override_material(s, v if (i.mesh as ArrayMesh).surface_get_name(s) == "verre" else q)
		t.add_child(i); var cote := "G" if sg < 0 else "D"
		for a: Array in [["porte", t], ["cadre", corps]]:
			var me := Vmsh.surface("p_" + id, a[0] + cote); if me == null: continue
			var g := MeshInstance3D.new(); g.mesh = me; g.layers = i.layers; g.set_surface_override_material(0, _entiere()); a[1].add_child(g); if a[0] == "cadre": g.set_meta("z", z)
		zones[z] = {"n": n, "t": t, "e": 1, "o": o, "v": v, "q": q, "a": 0.0}; _ouvert(); if B.size() > 0: _bosseler()
	(zones[z].n as Node3D).transform = Transform3D(pivot(P, sg, k), charniere(P, sg) + glisse(P, sg, k))
static func charniere(P: Dictionary, sg: int) -> Vector3: return Vector3(sg * float(P.ch[1]), P.ch[2], P.ch[0])
static func glisse(P: Dictionary, sg: int, k: float) -> Vector3: ## porte coulissante : elle se décolle, puis recule
	if P.o != "s": return Vector3.ZERO
	return Vector3(sg * 0.075 * smoothstep(0.0, 0.2, k), 0, smoothstep(0.08, 1.0, k) * 0.94 * (float(P.c[int(P.n) - 1][0]) - float(P.ch[0])))
static func pivot(P: Dictionary, sg: int, k: float) -> Basis:
	match String(P.o):
		"s": return Basis.IDENTITY
		"v": return Basis(Vector3.RIGHT, float(P.a) * k) # verrière : l'avant se lève
		"c": return Basis(Vector3.UP, sg * 0.10 * minf(k * 4.0, 1.0)) * Basis(Vector3.RIGHT, -1.05 * k) # ciseaux : la porte monte
		"p": return Basis(Vector3.UP, sg * 0.80 * k) * Basis(Vector3.RIGHT, -0.52 * k) # papillon : elle s'écarte et se lève
	return Basis(Vector3.UP, sg * 1.12 * k)
func sur_porte(sg: int, k: float, p: Vector3) -> Vector3: ## où se trouve un point de la portière quand elle est ouverte de k
	var P := portes(id); var o := charniere(P, sg); return o + glisse(P, sg, k) + pivot(P, sg, k) * (p - o)
func _pend(z: int, sg: float) -> void:
	var Z := _separer(z); if int(Z.e) == 3: return
	Z.e = 2; Z["sg"] = sg
	if z == 1: Z.a = maxf(Z.a, 0.17)
	else: # il ne tient plus que d'un côté : on le fait tourner autour de l'autre coin
		var x := -sg * float(d.la) * 0.40; Z.n.position = Z.o + Vector3(x, 0, 0); Z.t.position = -Z.o - Vector3(x, 0, 0); Z.n.rotation = Vector3(0, sg * (0.035 if z == 2 else -0.035), -sg * 0.075)
func _partir(z: int) -> void:
	var Z := _separer(z); if int(Z.e) == 3: return
	Z.e = 3; var A := atelier(id); var la: float = d.la; var c := Vector3(0, (float(A.av[1]) if z == 2 else float(A.ar[1])) - 0.12, (float(A.av[0]) - demi) * 0.5 if z == 2 else (float(A.ar[0]) + demi) * 0.5); var t := Vector3(la * 0.9, 0.34, 0.5); if z == 1: c = Vector3(0, float(A.ch[0]) - 0.06, float(A.ch[1]) - float(A.cs) * 0.45); t = Vector3(la * 0.75, 0.10, 0.9)
	for n: String in ["prise", "lame", "diff"]: if eq.has(n) and is_instance_valid(eq[n]) and Z.n.is_ancestor_of(eq[n]): eq.erase(n)
	arrache.emit(Z.n, enfonce(c), t); if is_instance_valid(Z.n) and is_ancestor_of(Z.n): Z.n.queue_free()
func neuf_etat() -> void: ## réparée : tôles lisses, pièces remises
	if nb == 0 and zones.is_empty() and casse == Vector4.ZERO and roues.all(func(w: Node3D) -> bool: return w.visible): return
	angle_p.clear(); flanc = {-1: 0.0, 1: 0.0}
	nb = 0; fend = 0.0; B.clear(); C.clear(); coups = [0.0, 0.0]; casse = Vector4.ZERO; regle("casse", casse); for z: int in zones.keys(): _refermer(z)
	_bosseler(); vitre.set_shader_parameter("fissure", 0.0)
	for i in roues.size(): var w: Array = d.roues[i].p; roues[i].position.x = w[0]; roues[i].position.z = w[2]; roues[i].rotation.z = 0.0; carr[i] = 0.0; roues[i].visible = true
	equiper(perso)
# --- pièces de l'atelier ---
const VOLANTS := [["kv_course", 0.160, 12, 0.0168, 0], ["kv_tulipe", 0.175, 12, 0.0165, 0], ["kv_classic", 0.200, 14, 0.0135, 0], ["kv_super", 0.176, 14, 0.0175, 0], ["kv_proto", 0.140, 0, 0.0175, 1]] # maillage, rayon, angle des mains, boudin, sans haut ni bas
static func volant(vid: String, p: Dictionary) -> Dictionary: ## volant posé dans cette voiture : celui d'origine ou celui acheté, à la même place
	var o: Dictionary = data()[vid].volant; var n := int(p.get("volant", 0)); if n < 1 or n > VOLANTS.size(): return o
	var q: Array = VOLANTS[n - 1]; var r := o.duplicate(); r["m"] = q[0]; r["r"] = q[1]; r["a"] = q[2]; r["b"] = q[3]; r["y"] = q[4]; return r
func habillage() -> Array[String]: ## maillages de la cabine détaillée : planche, garnitures et compteurs ajoutés
	var r: Array[String] = ["k_" + id]; if FileAccess.file_exists("res://assets/models/u_%s.vmsh" % id): r.append("u_" + id)
	var n := int(perso.get("cpt", 0)); if n > 0 and Vmsh.surface("kc_" + id, "cpt%d" % n) != null: r.append("kc_%s#cpt%d" % [id, n])
	return r
func mat_dedans() -> ShaderMaterial: ## matière de la cabine détaillée : ni bosses ni découpes
	var q: ShaderMaterial = mat.duplicate(); for a: Array in [["nbosses", 0], ["ouvert", 0], ["garde", 0], ["dedans", 1.0], ["fp", 0.0], ["planche", 0.0], ["ote", 0], ["deco_on", 0], ["baquet", Vector4.ZERO], ["car_", load("res://assets/ui/car.png")]]: q.set_shader_parameter(a[0], a[1])
	return q
var vitrine: Node3D
func cabine(o: bool) -> void: ## garage : montre la cabine détaillée, avec le volant et les compteurs choisis
	if is_instance_valid(vitrine): vitrine.queue_free()
	vitrine = null; o = o and d.has("volant"); mat.set_shader_parameter("planche", float(o)); if not o: return
	vitrine = Node3D.new(); corps.add_child(vitrine); var q := mat_dedans(); var V := volant(id, perso); var w := Node3D.new(); w.position = Vector3(V.p[0], V.p[1], V.p[2]); w.basis = Basis(Vector3.RIGHT, -float(V.t)); vitrine.add_child(w)
	for n: String in habillage() + [String(V.m)]: var i := MeshInstance3D.new(); i.mesh = Vmsh.load_mesh(n); i.material_override = q; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; (w if n == V.m else vitrine).add_child(i)
const PIECES := ["ail", "lame", "jupe", "ailes", "diff", "echap", "prise", "toit", "siege", "arceau"]
const OTE := {"lame1": 8, "lame2": 16, "jupe": 32, "ail": 64} # drapeaux écrits par atelier.py : pièce d'origine que la nouvelle remplace
static func piece(k: String, n: int) -> String: return k if k == "ailes" and n == 1 else "%s%d" % [k, n] ## nom de la surface dans a_<véhicule>.vmsh
func equiper(p: Dictionary) -> void: ## pose les pièces choisies ; p : personnalisation enregistrée du véhicule
	perso = p; var A := atelier(id)
	if not A.is_empty():
		for k: String in PIECES:
			var n := int(p.get(k, 0)); var nom := piece(k, n) if n > 0 and piece(k, n) in A.p else ""
			var la_: Node3D = eq.get(k); if la_ != null and is_instance_valid(la_) and la_.get_meta("nom", "") == nom: continue
			if la_ != null and is_instance_valid(la_): la_.queue_free()
			eq.erase(k); if nom == "": continue
			if nom == "prise4": continue # peint par la matière, plus bas
			var z: int = {"prise": 1, "lame": 2, "diff": 4}.get(k, 0); if zones.has(z) and int(zones[z].e) == 3: continue
			var i := _interieur(nom, zones[z].t if zones.has(z) else corps); if i: i.set_meta("nom", nom); eq[k] = i
		var o := 0; for k: String in A.get("ote", []): var f := k.rstrip("0123456789"); var n := int(p.get(f, 0)); if n > 0 and (k == f or k == f + str(n)): o |= int(OTE[k])
		mat.set_shader_parameter("ote", o); for z: Dictionary in zones.values(): z.q.set_shader_parameter("ote", o)
		if baie: _moteur()
	if d.get("genre", "") != "voiture": return
	var ha := hauteur(id, p); for i in roues.size(): roues[i].position.y = float(d.roues[i].p[1]) - ha
	var j := String(p.get("jante", "")); if j != jante_: _jantes(j)
	regle("capcar", (2.0 if A.has("bandes") else 1.0) if int(p.get("prise", 0)) == 4 and not A.is_empty() else 0.0); mat.set_shader_parameter("baquet", _place() if eq.has("siege") else Vector4.ZERO); regle("cuir", Color(String(p.sellerie)) if p.has("sellerie") else null); regle("motif", int(p.get("motif", 0))); if p.has("etrier"): regle("accent", Color(String(p.etrier)))
	elif mat.get_shader_parameter("accent") != null: regle("accent", Color(0.35, 0.05, 0.04))
	if p.has("cjante") or matr != null: # la couleur des jantes reste sur les roues : ni moteur, ni chromes
		_lisse().set_shader_parameter("jante", Color(String(p.cjante)) if p.has("cjante") else Color(0.62, 0.63, 0.65))
		for n in roues: _rhabille(n, matr)
	_freins(); _accents(); Deco.poser(self, p)
	vitre.set_shader_parameter("opaque", [0.30, 0.72, 0.97][clampi(int(p.get("vitres", 0)), 0, 2)])
func _place() -> Vector4: var s: Array = d.siege; return Vector4(absf(s[0]), s[1], s[2], 1.0) ## sièges avant d'origine, cachés quand un autre siège est posé
static func hauteur(vid: String, p: Dictionary) -> float: ## réglage de la caisse, en mètres : 0 origine, 1 sport, 2 piste ; un tout-terrain monte au lieu de descendre
	var A := atelier(vid); if A.is_empty(): return 0.0
	return Reglages.garde(p, A.has("tt"), [0.0, 0.035, 0.07][clampi(int(p.get("garde", 0)), 0, 2)] if A.has("tt") else [0.0, -0.022, -0.042][clampi(int(p.get("garde", 0)), 0, 2)])
var jante_ := ""
func _jantes(j: String) -> void:
	jante_ = j
	for i in roues.size():
		var t: Node3D = roues[i].get_child(0); for n in t.get_children(): mailles.erase(n); n.queue_free()
		var w: Dictionary = d.roues[i]; var r := _mesh("j_" + j if j != "" else String(w.m), t); if w.p[0] < -0.01: r.rotation.y = PI
		if j != "": var tt := j in ["acier", "cercle"]; var k: float = float(w.r) / (0.43 if tt else 0.345); r.scale = Vector3(float(w.w) / (0.29 if tt else 0.27), k, k)
		if matr: _rhabille(r, matr)
func replier(o: bool) -> void: plie_v = o
func maj(v: Vehicule, dt: float) -> void: ## feux, tableau de bord, roues repliées
	mat.set_shader_parameter("cadran", Vector4(absf(v.vit) * 3.6, v.regime, v.rapport, 1.0)); mat.set_shader_parameter("frein", 1.0 if v.frein > 0.1 or v.main > 0.1 else 0.0); mat.set_shader_parameter("phares", feu); mat.set_shader_parameter("feux", maxf(feu, 0.25)); mat.set_shader_parameter("chaud", 1.0 if v.pousse else v.regime * v.gaz * 0.5)
	if zones.size() > 0: _bat(v, dt)
	if id_auto(): _ombre(v, dt)
	plie = move_toward(plie, 1.0 if plie_v else 0.0, dt * 1.4)
	if plie > 0.0: for i in roues.size(): var w := roues[i]; w.rotation.z = -signf(v.wp[i].x) * plie * 1.45; w.position.y = v.wp[i].y - plie * 0.10
var omb: MeshInstance3D; var omb_k := 0.0
func _ombre(v: Vehicule, dt: float) -> void: ## ombre de contact posée sur le plan des pneus : la voiture ne semble plus flotter
	var n := roues.size(); if n < 3: return
	if omb == null:
		omb = MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = Vector2(float(d.la) + 0.9, float(d.l) + 0.9); omb.mesh = pl; omb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; omb.visibility_range_end = 90.0; omb.visibility_range_end_margin = 10.0; var q := ShaderMaterial.new(); q.shader = load("res://shaders/contact.gdshader"); q.render_priority = -2; omb.material_override = q; add_child(omb)
		var W: Array[Vector4] = []; for w: Dictionary in d.roues: W.append(Vector4(w.p[0], w.p[2], float(w.w) * 0.5, w.r))
		while W.size() < 6: W.append(Vector4(99, 99, 0.1, 0.3))
		q.set_shader_parameter("roue", W); q.set_shader_parameter("nr", mini(n, 6)); var A := atelier(id); q.set_shader_parameter("caisse", Vector4(float(d.la) * 0.5 - 0.04, float(d.l) * 0.5 - 0.10, 0.0, 0.22 if A.has("tt") else 0.12))
	var my := 0.0; var sz := 0.0; var sx := 0.0; var zz := 0.0; var xx := 0.0; var mz := 0.0
	for i in n: my += roues[i].position.y - float(d.roues[i].r); mz += float(d.roues[i].p[2])
	my /= n; mz /= n
	for i in n: var y := roues[i].position.y - float(d.roues[i].r) - my; var z := float(d.roues[i].p[2]) - mz; var x := float(d.roues[i].p[0]); sz += y * z; zz += z * z; sx += y * x; xx += x * x
	var pz := sz / maxf(zz, 0.1); var px := sx / maxf(xx, 0.1); var ay := Vector3(-px, 1, -pz).normalized(); var ax := Vector3(1, px, 0).normalized(); omb.transform = Transform3D(Basis(ax, ay, ax.cross(ay)), Vector3(0, my - pz * mz + 0.012, 0))
	omb_k = move_toward(omb_k, clampf(float(v.au_sol) / n * 1.6 - 0.6, 0.0, 1.0), dt * 6.0); omb.visible = omb_k > 0.01; (omb.material_override as ShaderMaterial).set_shader_parameter("force", omb_k)
func _bat(v: Vehicule, dt: float) -> void: ## capot mal fermé qui bat avec la vitesse, pare-chocs qui pend et tremble
	for q: String in ["phares", "feux", "frein"]: var x: Variant = mat.get_shader_parameter(q); for z: Dictionary in zones.values(): z.q.set_shader_parameter(q, x)
	if dt > 0.0: acc = acc.lerp(((v.global_basis.transposed() * (v.linear_velocity - va0)) / dt).limit_length(60.0), 1.0 - exp(-dt * 14.0)); va0 = v.linear_velocity
	for z: int in zones:
		var Z: Dictionary = zones[z]; if int(Z.e) != 2 or not is_instance_valid(Z.n): continue
		tb += dt; var s := clampf(absf(v.vit) / 40.0, 0.0, 1.0)
		if z >= 8: _battant(Z, v, minf(dt, 0.04)); continue
		if z == 1: Z.n.rotation.x = float(atelier(id).cs) * (Z.a + 0.05 * s + 0.035 * s * sin(tb * 31.0) + 0.02 * s * sin(tb * 47.0)); Z.n.rotation.z = float(Z.sg) * 0.03
		else: Z.n.rotation.z = -float(Z.sg) * (0.075 + 0.012 * s * sin(tb * 39.0 + z))
var tb := 0.0
