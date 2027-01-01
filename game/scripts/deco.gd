class_name Deco extends SubViewport
## Décoration libre d'une voiture : formes, textes et plaque peints sur une seule image, posée sur la tôle par vehicule.gdshader (deco_on). Un nombre quelconque de stickers coûte donc toujours pareil.
## Un sticker : f face (0 gauche, 1 droite, 2 dessus, 3 avant, 4 arrière), t forme, x et y place en mètres depuis le milieu de la face, s taille (m), e étirement, r degrés, c couleur, q symétrie, txt texte.
const FACES := ["Gauche", "Droite", "Dessus", "Avant", "Arrière"]
const FORMES := [["texte", "Texte"], ["rond", "Rond"], ["anneau", "Anneau"], ["carre", "Carré"], ["bande", "Bande"], ["triangle", "Triangle"], ["etoile", "Étoile"], ["eclair", "Éclair"], ["fleche", "Flèche"], ["chevron", "Chevron"], ["flamme", "Flamme"], ["coeur", "Cœur"], ["couronne", "Couronne"], ["patte", "Patte"], ["griffes", "Griffes"], ["damier", "Damier"], ["points", "Points"], ["vitesse", "Vitesse"], ["vague", "Vague"], ["croissant", "Croissant"], ["hexagone", "Hexagone"], ["goutte", "Goutte"]]
const MAX := 60
const CLES := ["c1", "c2", "metal", "matte", "nacre", "usure", "motif", "vitres", "cjante", "etrier", "sellerie", "neon", "phare", "deco"] # ce qu'une création emporte ; ni pièces, ni plaque
const ENTETE := "VASTE1-"
static var cache := {} # images prêtes, de la plus ancienne à la plus récente
var L: Array = []
var pq := ""
var dim := Vector3.ONE # largeur, hauteur, longueur de la voiture
var k := 100.0 # pixels par mètre
var toiles: Array[Control] = [] # une par face, plus celle de la plaque : rien ne déborde sur la voisine
var toile: Control # celle qu'on dessine

# --- pose sur la voiture ---
static func poser(m: Modele, p: Dictionary) -> void: ## met la décoration de p sur ce modèle ; rien n'est refait si elle n'a pas changé
	var l: Array = p.get("deco", []); var t := String(p.get("plaque", "")); var cle := "" if l.is_empty() and t == "" else m.id + JSON.stringify([l, t])
	if cle == m.deco_cle and (m.deco_vif == is_instance_valid(m.deco) or cle == ""): return
	m.deco_cle = cle
	if cle == "": _mettre(m, null, false, false); _fin(m); return
	if not m.deco_vif and cache.has(cle): _mettre(m, cache[cle], not l.is_empty(), t != ""); _fin(m); return
	if DisplayServer.get_name() == "headless": return
	var nee := not is_instance_valid(m.deco); if nee: m.deco = Deco.new(); m.deco._naitre(m.d); m.add_child(m.deco)
	var o := m.deco; o.L = l; o.pq = t; for c in o.toiles: c.queue_redraw()
	o.render_target_update_mode = SubViewport.UPDATE_ALWAYS # une image demandée une seule fois sort vide la première fois
	if m.deco_vif:
		if nee: # une image tout juste créée n'est lisible qu'une fois dessinée
			await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw
			if not is_instance_valid(m) or not is_instance_valid(o) or m.deco != o or not m.deco_vif: return
			m.regle("deco", null)
		_mettre(m, o.get_texture(), not o.L.is_empty(), o.pq != ""); return
	await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw # l'image est dessinée : on la garde avec ses réductions, nette de loin
	if not is_instance_valid(m) or m.deco_cle != cle or m.deco_vif or not is_instance_valid(o): return
	var im := o.get_texture().get_image(); if im == null: return
	im.generate_mipmaps(); var x := ImageTexture.create_from_image(im); cache[cle] = x; if cache.size() > 5: cache.erase(cache.keys()[0])
	_mettre(m, x, not l.is_empty(), t != ""); _fin(m)
static func _fin(m: Modele) -> void:
	if is_instance_valid(m.deco): m.deco.queue_free()
	m.deco = null
static func _mettre(m: Modele, x: Texture2D, stickers: bool, plaque: bool) -> void:
	if stickers: m.garder_roues() # les roues ont leur propre matière : rien ne s'y colle
	var e := echelle(m.d); var v := taille(); m.regle("deco", x); m.regle("deco_on", 1 if stickers else 0); m.regle("plaque_on", 1 if plaque else 0); m.regle("deco_d", Vector3(m.d.la, m.d.h, m.d.l)); m.regle("deco_k", Vector2(e / v.x, e / v.y))
	if m.matr: m.matr.set_shader_parameter("deco_on", 0)
static func taille() -> Vector2i: return Vector2i(2048, 1536) if World.hq else Vector2i(1024, 768)
static func echelle(d: Dictionary) -> float: var v := taille(); return minf(v.x / (float(d.l) + float(d.la) + 0.4), v.y / (2.0 * float(d.h) + float(d.la) + 0.4))
static func cadre(d: Vector3, f: int) -> Vector2: ## largeur et hauteur d'une face, en mètres. d : largeur, hauteur, longueur
	return Vector2(d.z, d.y) if f < 2 else (Vector2(d.z, d.x) if f == 2 else Vector2(d.x, d.y))

# --- dessin ---
func _naitre(d: Dictionary) -> void:
	size = taille(); transparent_bg = true; disable_3d = true; process_mode = Node.PROCESS_MODE_ALWAYS; dim = Vector3(d.la, d.h, d.l); k = echelle(d); 
	for f in 6: var c := Control.new(); var z := _zone(f); c.position = z.position * k; c.size = z.size * k; c.clip_contents = true; add_child(c); toiles.append(c); c.draw.connect(_dessiner.bind(f))
func _zone(f: int) -> Rect2: ## place d'une face dans l'image, en mètres ; les mêmes nombres sont dans vehicule.gdshader
	var l := dim.z + 0.2; var h := dim.y + 0.1; var w := dim.x + 0.2
	return [Rect2(0, 0, l, h), Rect2(0, h, l, h), Rect2(0, 2.0 * h, l, w), Rect2(l, 0, w, h), Rect2(l, h, w, h), Rect2(l, 2.0 * h, w, w)][f]
func _dessiner(f: int) -> void:
	toile = toiles[f]
	if f == 5:
		if pq != "": _plaque()
		return
	for q: Dictionary in L:
		if int(q.f) == f: _coller(q, f, false)
		if q.get("q", false) and [1, 0, 2, 3, 4][int(q.f)] == f: _coller(q, f, true)
func _coller(q: Dictionary, f: int, sym: bool) -> void:
	var z := _zone(f); var x := float(q.x); var y := float(q.y); var r := deg_to_rad(float(q.r)); var s := float(q.s); var e := s * float(q.e); var fx := 1.0; var fy := 1.0; var ecrit: bool = q.t == "texte"
	if sym: r = -r; if f == 2: y = -y; fy = 1.0 if ecrit else -1.0
	if sym and f != 2: x = -x; fx = 1.0 if ecrit else -1.0
	var c := z.size * 0.5 + Vector2(x, -y); var T := Transform2D(r, c * k); var col := Color(String(q.c))
	if ecrit:
		var F := gras(900); var t := String(q.get("txt", "")); var n := clampi(int(s * k * 1.25), 4, 900); var l := F.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, n).x; toile.draw_set_transform_matrix(T * Transform2D(0.0, Vector2(float(q.e), 1.0), 0.0, Vector2.ZERO)); toile.draw_string(F, Vector2(-l * 0.5, n * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, n, col); return
	T = T * Transform2D(0.0, Vector2(e * k * fx, s * k * fy), 0.0, Vector2.ZERO); toile.draw_set_transform_matrix(Transform2D.IDENTITY)
	for P: PackedVector2Array in forme(String(q.t)):
		var O := PackedVector2Array(); for p in P: O.append(T * p)
		if O.size() > 2 and not Geometry2D.triangulate_polygon(O).is_empty(): toile.draw_colored_polygon(O, col); O.append(O[0]); toile.draw_polyline(O, col, 1.0, true) # le trait adoucit le bord
func _plaque() -> void: ## en bas à droite de l'image : la plaque longue, puis la carrée
	var o := Vector2.ZERO; var w := (dim.x + 0.2) * k; toile.draw_set_transform_matrix(Transform2D.IDENTITY)
	for i in 2:
		var R := Rect2(o, Vector2(w, w * 0.25)) if i == 0 else Rect2(o + Vector2(0, w * 0.25 + 0.02 * k), Vector2(w * 0.5, w * 0.375)); var u := R.size.x / (256.0 if i == 0 else 128.0)
		toile.draw_rect(R, Color8(24, 26, 30)); toile.draw_rect(R.grow(-2.5 * u), Color8(232, 234, 231)); var b := Rect2(R.position + Vector2(2.5, 2.5) * u, Vector2((26.0 if i == 0 else 19.0) * u, R.size.y - 5.0 * u)); toile.draw_rect(b, Color8(16, 52, 140)); toile.draw_circle(b.position + b.size * Vector2(0.5, 0.33), 4.0 * u, Color8(246, 196, 60), true, -1.0, true)
		var F := gras(760); toile.draw_string(F, b.position + Vector2(0, b.size.y * 0.80), "PS", HORIZONTAL_ALIGNMENT_CENTER, b.size.x, int(13 * u), Color8(240, 242, 246)); var g := Rect2(b.end.x, R.position.y, R.end.x - b.end.x - 2.5 * u, R.size.y); var lignes: Array = [pq]
		if i == 1 and pq.length() > 4: var c := pq.find(" "); c = c if c > 0 and c < pq.length() - 1 else ceili(pq.length() * 0.5); lignes = [pq.left(c).strip_edges(), pq.substr(c).strip_edges()]
		for j in lignes.size():
			var n := int((50.0 if i == 0 else (38.0 if lignes.size() == 2 else 44.0)) * u); var l := F.get_string_size(lignes[j], HORIZONTAL_ALIGNMENT_LEFT, -1, n).x; var sx := minf(0.86, (g.size.x - 10.0 * u) / maxf(l, 1.0)); var cy := g.position.y + g.size.y * (0.5 if lignes.size() == 1 else (0.29 if j == 0 else 0.71))
			toile.draw_set_transform_matrix(Transform2D(0.0, Vector2(sx, 1.0), 0.0, Vector2(g.get_center().x, cy))); toile.draw_string(F, Vector2(-l * 0.5, n * 0.36), lignes[j], HORIZONTAL_ALIGNMENT_LEFT, -1, n, Color8(16, 18, 24)); toile.draw_set_transform_matrix(Transform2D.IDENTITY)
static var pol := {}
static func gras(w: int) -> Font: ## lettres épaisses : l'épaisseur se demande par son numéro, le nom « wght » est ignoré par Godot
	if not pol.has(w): var f := FontVariation.new(); f.base_font = load("res://assets/fonts/Inter.woff2"); f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): w}; pol[w] = f
	return pol[w]
static var fo := {}
static func forme(n: String) -> Array: ## polygones d'une forme, dans un carré de côté 1 centré, y vers le bas
	if fo.has(n): return fo[n]
	var R: Array = []; var rond := func(c: Vector2, r: float, m := 48, ry := -1.0) -> PackedVector2Array:
		var P := PackedVector2Array(); for i in m: P.append(c + Vector2(cos(TAU * i / m) * r, sin(TAU * i / m) * (r if ry < 0.0 else ry)))
		return P
	var rect := func(x: float, y: float, w: float, h: float) -> PackedVector2Array: return PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)])
	match n:
		"rond": R = [rond.call(Vector2.ZERO, 0.5)]
		"anneau": for i in 48: var a := TAU * i / 48.0; var b := TAU * (i + 1.02) / 48.0; R.append(PackedVector2Array([Vector2.from_angle(a) * 0.5, Vector2.from_angle(b) * 0.5, Vector2.from_angle(b) * 0.38, Vector2.from_angle(a) * 0.38]))
		"carre": R = [rect.call(-0.5, -0.5, 1.0, 1.0)]
		"bande": R = [rect.call(-2.0, -0.12, 4.0, 0.24)]
		"triangle": R = [PackedVector2Array([Vector2(0, -0.5), Vector2(0.5, 0.42), Vector2(-0.5, 0.42)])]
		"etoile": var P := PackedVector2Array(); for i in 10: P.append(Vector2.from_angle(-PI * 0.5 + PI * i / 5.0) * (0.52 if i % 2 == 0 else 0.215)); R = [P]
		"eclair": R = [PackedVector2Array([Vector2(0.10, -0.5), Vector2(-0.30, 0.08), Vector2(-0.03, 0.08), Vector2(-0.12, 0.5), Vector2(0.30, -0.12), Vector2(0.04, -0.12)])]
		"fleche": R = [PackedVector2Array([Vector2(-0.5, -0.13), Vector2(0.08, -0.13), Vector2(0.08, -0.38), Vector2(0.5, 0), Vector2(0.08, 0.38), Vector2(0.08, 0.13), Vector2(-0.5, 0.13)])]
		"chevron": for i in 3: var x := -0.5 + i * 0.32; R.append(PackedVector2Array([Vector2(x, -0.4), Vector2(x + 0.17, -0.4), Vector2(x + 0.37, 0), Vector2(x + 0.17, 0.4), Vector2(x, 0.4), Vector2(x + 0.20, 0)]))
		"flamme": # langues de feu qui partent vers l'arrière : [point, courbe avant, courbe après]
			var c := Curve2D.new(); for q: Array in [[-0.9, 0.0, 0.0, 0.28, 0.0, -0.28], [0.40, -0.50, -0.45, 0.02, -0.25, 0.04], [-0.02, -0.25, 0.0, -0.07, 0.0, 0.06], [0.72, -0.22, -0.3, 0.06, -0.3, 0.04], [0.15, -0.02, 0.0, -0.06, 0.0, 0.06], [0.95, 0.10, -0.35, 0.02, -0.35, 0.06], [0.08, 0.22, 0.0, -0.05, 0.0, 0.05], [0.55, 0.38, -0.2, 0.0, -0.5, 0.14], [-0.9, 0.0, 0.0, 0.40, 0.0, 0.0]]: c.add_point(Vector2(q[0], q[1]), Vector2(q[2], q[3]), Vector2(q[4], q[5]))
			var P := c.tessellate(4, 3.0); P.remove_at(P.size() - 1); R = [P]
		"coeur": var P := PackedVector2Array(); for i in 60: var a := TAU * i / 60.0; P.append(Vector2(16.0 * pow(sin(a), 3.0), -(13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a)) - 2.5) / 33.0); R = [P]
		"couronne": R = [PackedVector2Array([Vector2(-0.42, 0.34), Vector2(-0.5, -0.26), Vector2(-0.23, 0.02), Vector2(0, -0.40), Vector2(0.23, 0.02), Vector2(0.5, -0.26), Vector2(0.42, 0.34)])]; for x: float in [-0.5, 0.0, 0.5]: R.append(rond.call(Vector2(x, -0.31 if x != 0.0 else -0.45), 0.055, 20))
		"patte": R = [rond.call(Vector2(0, 0.20), 0.25, 32, 0.21)]; for q: Array in [[-0.34, -0.04], [-0.13, -0.27], [0.13, -0.27], [0.34, -0.04]]: R.append(rond.call(Vector2(q[0], q[1]), 0.095, 24, 0.135))
		"griffes": for i in 3: var x := -0.34 + i * 0.30; R.append(PackedVector2Array([Vector2(x + 0.18, -0.5 + i * 0.03), Vector2(x + 0.14, -0.1), Vector2(x - 0.12, 0.5 - i * 0.03), Vector2(x + 0.02, -0.12)]))
		"damier": for i in 8: for j in 4: if (i + j) % 2 == 0: R.append(rect.call(-1.0 + i * 0.25, -0.5 + j * 0.25, 0.25, 0.25))
		"points": for i in 11: for j in 7: R.append(rond.call(Vector2(-0.95 + i * 0.19 + (j % 2) * 0.095, -0.45 + j * 0.15), 0.074 * (1.0 - i / 11.5), 14))
		"vitesse": for q: Array in [[-0.9, -0.42, 1.5], [-0.5, -0.22, 1.5], [-1.0, -0.02, 1.7], [-0.3, 0.18, 1.2], [-0.7, 0.38, 1.3]]: R.append(PackedVector2Array([Vector2(q[0], q[1]), Vector2(q[0] + q[2], q[1] + 0.045), Vector2(q[0], q[1] + 0.09)]))
		"vague": var P := PackedVector2Array(); for i in 82: var a := (i if i < 41 else 81 - i) / 40.0; P.append(Vector2(-1.0 + 2.0 * a, sin(a * TAU * 2.0) * 0.16 + (-0.10 if i < 41 else 0.10) * (1.0 - a * 0.9))); if i == 81: R = [P]
		"croissant": R = [Geometry2D.clip_polygons(rond.call(Vector2.ZERO, 0.5), rond.call(Vector2(0.20, -0.06), 0.42))[0]]
		"hexagone": R = [rond.call(Vector2.ZERO, 0.5, 6)]
		"goutte": var P := PackedVector2Array([Vector2(0, -0.5)]); for i in 33: P.append(Vector2(0, 0.20) + Vector2.from_angle(-0.42 + (PI + 0.84) * i / 32.0) * 0.30); R = [P]
	fo[n] = R; return R

# --- créations : partager par un code ---
static func neuf(t: String, f: int, c: String) -> Dictionary: return {"f": f, "t": t, "x": 0.2 if f == 2 else 0.0, "y": 0.0, "s": 0.30, "e": 1.0, "r": 0.0, "c": c, "q": f < 2, "txt": "RATO" if t == "texte" else ""}
static func _n(q: Dictionary, k_: String, a: float, b: float, d: float) -> float:
	var v: Variant = q.get(k_, d); if not (v is float or v is int) or not is_finite(float(v)): return d
	return clampf(float(v), a, b)
static func _teinte(v: Variant, d: String) -> String: var s := String(v) if v is String else ""; return s if s.length() == 6 and s.is_valid_hex_number() else d
static func texte(s: String, n := 14) -> String: ## lettres visibles seulement
	var r := ""; for i in s.length(): if s.unicode_at(i) >= 32 and s.unicode_at(i) != 127 and r.length() < n: r += s[i]
	return r
static func propre(l: Variant) -> Array: ## liste de stickers venue d'ailleurs : tout ce qui est impossible est corrigé ou retiré
	var R: Array = []; if not l is Array: return R
	var noms := FORMES.map(func(a: Array) -> String: return a[0])
	for q: Variant in l:
		if R.size() >= MAX: break
		if not q is Dictionary or not q.get("t") is String or not q.t in noms: continue
		R.append({"f": int(_n(q, "f", 0, 4, 0)), "t": q.t, "x": _n(q, "x", -3.5, 3.5, 0), "y": _n(q, "y", -1.6, 1.6, 0), "s": _n(q, "s", 0.04, 2.0, 0.3), "e": _n(q, "e", 0.3, 4.0, 1), "r": _n(q, "r", -180, 180, 0), "c": _teinte(q.get("c"), "f4f4f4"), "q": q.get("q") is bool and q.q, "txt": texte(q.txt) if q.get("txt") is String else ""})
	return R
static func creation(p: Dictionary, vid: String, nom: String) -> Dictionary: ## garde l'apparence d'une voiture
	var r := {}; for c: String in CLES: if p.has(c): r[c] = p[c].duplicate(true) if p[c] is Array else p[c]
	return {"n": nom, "v": vid, "p": r}
static func lire(o: Variant) -> Dictionary: ## création relue et vérifiée, vide si elle est inutilisable
	if not o is Dictionary or not o.get("p") is Dictionary or not o.get("v") is String or not Catalogue.V.has(o.v): return {}
	var p: Dictionary = o.p; var r := {}
	for c: String in ["c1", "c2", "cjante", "etrier", "sellerie", "neon", "phare"]: if p.has(c) and _teinte(p[c], "") != "": r[c] = p[c]
	for c: String in ["metal", "matte", "nacre", "usure"]: if p.has(c): r[c] = _n(p, c, 0, 1, 0)
	if p.has("motif"): r["motif"] = int(_n(p, "motif", 0, 3, 0))
	if p.has("vitres"): r["vitres"] = int(_n(p, "vitres", 0, 2, 0))
	var l := propre(p.get("deco")); if not l.is_empty(): r["deco"] = l
	return {"n": texte(String(o.n), 24) if o.get("n") is String else "Création", "v": o.v, "p": r}
static func code(o: Dictionary) -> String: ## création en une ligne de texte, à envoyer à un ami : signature, longueur, contenu
	var b := JSON.stringify(o).to_utf8_buffer(); var n := PackedByteArray(); n.resize(4); n.encode_u32(0, b.size())
	var c := Marshalls.raw_to_base64(n + b.compress(FileAccess.COMPRESSION_DEFLATE)).replace("+", "-").replace("/", "_").rstrip("="); return ENTETE + c.md5_text().left(6) + c
static func decoder(s: String) -> Dictionary: ## un code coupé ou abîmé est refusé avant d'être lu : Godot peut se figer en décompressant un texte incomplet
	s = s.strip_edges(); if not s.begins_with(ENTETE) or s.length() > 20000: return {}
	var c := s.substr(ENTETE.length() + 6); if c.length() < 12 or c.md5_text().left(6) != s.substr(ENTETE.length(), 6): return {}
	c = c.replace("-", "+").replace("_", "/"); while c.length() % 4: c += "="
	var b := Marshalls.base64_to_raw(c); if b.size() < 6: return {}
	var n := b.decode_u32(0); if n < 2 or n > 100000: return {}
	b = b.slice(4).decompress(n, FileAccess.COMPRESSION_DEFLATE); var js := JSON.new(); if b.is_empty() or js.parse(b.get_string_from_utf8()) != OK: return {}
	return lire(js.data)
static func appliquer(o: Dictionary, p: Dictionary, vid: String) -> void: ## pose une création sur une voiture, à ses proportions
	for c: String in CLES: p.erase(c)
	var q: Dictionary = o.p.duplicate(true); var A: Dictionary = Modele.data()[o.v]; var B: Dictionary = Modele.data()[vid]; var a := Vector3(A.la, A.h, A.l); var b := Vector3(B.la, B.h, B.l)
	for s: Dictionary in q.get("deco", []): var u := cadre(a, int(s.f)); var w := cadre(b, int(s.f)); s.x = float(s.x) * w.x / u.x; s.y = float(s.y) * w.y / u.y; s.s = float(s.s) * sqrt(w.x * w.y / (u.x * u.y))
	p.merge(q)
