class_name Services extends Jeux
## Ce que l'on fait dans les magasins : se changer devant le miroir, manger, acheter un souvenir, écouter un disque, poser pour une photo, jouer à la borne d'arcade, remettre son véhicule à neuf.
const PLATS := {"cafe": [["Café crème", "Café des Cimes", "Cappuccino du Port", "Chocolat viennois"], 15], "pain": [["Croissant au beurre", "Pain au chocolat", "Brioche dorée", "Chausson aux pommes"], 12], "glace": [["Glace à la mangue", "Sorbet framboise", "Glace à la pistache", "Vanille des îles"], 15], "burger": [["Burger de la Route", "Frites et sauce fumée", "Milk-shake à la fraise"], 30], "chocolat": [["Chocolat chaud des Cimes", "Tarte aux myrtilles", "Soupe du berger"], 20], "sandwich": [["Sandwich du Port", "Wrap aux légumes", "Beignets de courgette"], 20], "boisson": [["Limonade des Dunes", "Eau pétillante du Val", "Jus de mangue de la Sylve"], 10]}
const RAYONS := {"livres": [["Atlas de Vaste", 250], ["Contes du Val", 180], ["Histoire de la Couronne", 220], ["Maquette du léviathan", 900], ["Carte ancienne", 600]]} # boutique du musée
const HABITS := [["Tête", "tete", [["Rien", ""], ["Casquette", "casquette"], ["Bonnet", "bonnet"], ["Casque", "casque"], ["Audio", "audio"]]], ["Yeux", "yeux", [["Rien", ""], ["Lunettes", "lunettes"]]], ["Hauts", "haut", []], ["Bas", "bas", []], ["Pieds", "pieds", []], ["Gants", "gants", []], ["Pelage", "7", []]]
var essai := "" # vêtement essayé, pas encore à lui
const POILS := ["6a5a4e", "2a2622", "a08a74", "c8bca8", "4a4a50", "8a5a34"]
var rang: HFlowContainer; var cat := 0; var tirage: TextureRect
var ob: Array = []; var voie := 1; var px := 1.0; var pts := 0.0; var vit := 5.0; var tc := 0.0; var der := -1 # borne d'arcade
func commencer(q: Dictionary) -> void:
	if actif(): return
	match q.genre:
		"repas": _repas(q)
		"radio": Sons.I.station(1)
		"gps": jeu.menu.ouvrir("carte")
		"plein": _plein()
		"spectacle_ici": var r := q.duplicate(); r.genre = "spectacle"; r["opera"] = true; super.commencer(r)
		"achat", "tenue", "photo", "arcade": _debut(q)
		_: super(q)
func _debut(q: Dictionary) -> void:
	a = q; t = 0.0; etat = "attente"; jeu.main_au_joueur(false); jeu.souris(false); jeu.hud.proposer("", ""); X0 = jeu.cam.global_transform; kx = 0.0; jeu.cam.fixe = true; Sons.clic(); var j: Node3D = jeu.joueur; var O := Interieur.O; var p := j.global_position; j.visible = q.genre in ["tenue", "photo"]
	match q.genre:
		"tenue", "photo": # la caméra vient se placer devant Rato
			if q.genre == "tenue": p = O + Vector3(0, 0.05, -2.1) # devant la vitrine, en pleine lumière
			var f := Vector3(-sin(jeu.cam.yaw), 0, -cos(jeu.cam.yaw)); var d := (Vector3(O.x, p.y, O.z - (4.0 if q.genre == "photo" else 0.0)) - p); d.y = 0.0; if d.length() < 0.5: d = -f
			d = _degage(p, d.normalized()); jeu.joueur.placer(p, atan2(-d.x, -d.z)); var c := Vector3(d.z, 0, -d.x); X1 = _vers(p + d * 2.35 + Vector3.UP * 1.35, p + Vector3.UP * 0.92 + (c * -0.42 if q.genre == "tenue" and World.hq else Vector3.ZERO)); f1 = 46.0
			if q.genre == "tenue": _habits()
			else: _panneau("Studio photo", [], [], "Prendre la photo"); _dire("Regarde l'objectif", "Une photo, 30 crédits")
		"achat": X1 = _vers(p + Vector3.UP * 1.55, p + Vector3(0, 1.0, -1.3)); f1 = 56.0; _rayon()
		"arcade": var m := O + Vector3(q.m[0], 0, q.m[2]); var d := p - m; d.y = 0.0; X1 = _vers(m + d.normalized() * 1.15 + Vector3.UP * 1.46, m + Vector3.UP * 1.34); f1 = 50.0; _panneau("Route de nuit", [], [], "Jouer · 20 crédits"); _dire("Route de nuit", "Évite les voitures : gauche et droite")
func _degage(p: Vector3, d: Vector3) -> Vector3: ## direction la plus libre pour reculer la caméra, au plus près de celle voulue
	var w := jeu.main.get_world_3d().direct_space_state; var best := d; var bs := -9.0
	for i in 12:
		var e := d.rotated(Vector3.UP, TAU * i / 12.0); var h := w.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.3, p + Vector3.UP * 1.3 + e * 2.9, 1)); var l := 2.9 if h.is_empty() else (h.position as Vector3).distance_to(p + Vector3.UP * 1.3); var s := l + e.dot(d) * 0.35
		if s > bs: bs = s; best = e
	return best
# ---------- cafés et stations
func _repas(q: Dictionary) -> void:
	var P: Array = PLATS.get(q.get("plat", "cafe"), PLATS.cafe)
	if not Sauve.payer(P[1]): Sons.son("refus", 0.6); jeu.hud.annonce("Pas assez de crédits", "", "credit", UI.ORANGE); return
	Sons.son("verre", 0.18, 2.2); jeu.hud.annonce(P[0][randi() % (P[0] as Array).size()], "− %d crédits" % P[1], "credit", UI.VERT)
func _plein() -> void:
	var v: Vehicule = jeu.veh if jeu.veh else jeu.mien
	if v == null or not is_instance_valid(v): jeu.hud.annonce("Gare ton véhicule devant", "Il sera remis à neuf", "voiture", UI.ORANGE); return
	v.reparer(); Sons.son("credit", 0.6); jeu.hud.annonce("Véhicule comme neuf", "Carrosserie, vitres et pneus", "voiture", UI.VERT)
# ---------- souvenirs
func _souvenirs() -> Dictionary:
	if not Sauve.d.has("souvenirs"): Sauve.d["souvenirs"] = {}
	return Sauve.d.souvenirs
func _total() -> int:
	var n := 0
	for k: String in RAYONS: n += (RAYONS[k] as Array).size()
	return n
func _rayon() -> void:
	var L: Array = RAYONS.get(a.get("rayon", ""), RAYONS.livres); var N: Array = []; for q: Array in L: N.append(q[0])
	_panneau("Souvenirs", [], N, "Acheter"); choix = 0; _etiquette()
func _etiquette() -> void:
	var q: Array = RAYONS.get(a.get("rayon", ""), RAYONS.livres)[choix]; var S := _souvenirs(); _dire(q[0], "Déjà dans ta collection (%d sur %d)" % [S.size(), _total()] if S.has(q[0]) else "%s crédits · collection : %d sur %d" % [UI.nombre(q[1]), S.size(), _total()]); if is_instance_valid(b_jouer): b_jouer.disabled = S.has(q[0])
	der = choix
# ---------- cabine d'essayage
func _habits() -> void:
	var R := UI.plein(Control.new()); R.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(R); bas = UI.verre(28, 22, 16); var L := UI.colonne(12); var N: Array = []; for q: Array in HABITS: N.append(q[0])
	L.add_child(UI.segments(N, 0, func(i: int) -> void: cat = i; _reposer(); _choix(), 48.0)); rang = HFlowContainer.new(); rang.add_theme_constant_override("h_separation", 8); rang.add_theme_constant_override("v_separation", 8); rang.alignment = FlowContainer.ALIGNMENT_CENTER; rang.custom_minimum_size = Vector2(760, 56); L.add_child(rang); var B := UI.ligne(12); B.alignment = BoxContainer.ALIGNMENT_CENTER; B.add_child(UI.bouton("C'est bon", "", func() -> void: _reposer(); finir(), "plein", 54.0)); L.add_child(B)
	bas.add_child(L); bas.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); bas.grow_horizontal = Control.GROW_DIRECTION_BOTH; bas.grow_vertical = Control.GROW_DIRECTION_BEGIN; bas.offset_bottom = -26.0; bas.offset_top = -26.0; R.add_child(bas); cat = 0; _choix()
func _choix() -> void:
	for n in rang.get_children(): n.queue_free()
	var q: Array = HABITS[cat]; var r: Dictionary = Sauve.d.rato; if not r.has("c"): r["c"] = {}
	if not (q[2] as Array).is_empty():
		for o: Array in q[2]: rang.add_child(UI.bouton(o[0], "", func() -> void: r[q[1]] = o[1]; _porter(), "plein" if r.get(q[1], "") == o[1] else "verre", 48))
		return
	if q[1] != "7": # vêtements : porter, essayer ou acheter
		var L := Garderobe.rayon(q[1]); if q[1] == "gants": L.push_front("")
		for id: String in L:
			var a_ := Garderobe.a_moi(id); var f: Dictionary = Garderobe.A.get(id, {}); var tx := "Rien" if id == "" else String(f.nom); if not a_: tx += "  ·  " + ("à gagner" if f.has("gain") else UI.nombre(f.prix))
			rang.add_child(UI.bouton(tx, "", func() -> void:
				if a_: essai = ""; Garderobe.mettre(r, id, q[1]); _porter(); return
				essai = id; var e: Dictionary = r.duplicate(true); Garderobe.mettre(e, id); Garderobe.habiller(jeu.joueur.p, e); _choix(), "plein" if (essai == id if essai != "" else Garderobe.porte(r, q[1]) == id) else "verre", 44))
		if essai != "":
			var f: Dictionary = Garderobe.A[essai]; var id := essai
			if f.has("gain"): rang.add_child(UI.texte("Se gagne : " + Garderobe.condition(id), 18, 600, UI.OR))
			else: rang.add_child(UI.bouton("Acheter  ·  %s" % UI.nombre(f.prix), "credit", func() -> void:
				if not Sauve.payer(f.prix): _dire("Pas assez de crédits", "Il manque %s" % UI.nombre(int(f.prix) - int(Sauve.d.credits)), UI.ORANGE); return
				Sons.son("credit", 0.6); Garderobe.prendre(id); Garderobe.mettre(r, id); essai = ""; _porter(); Sauve.ecrire(), "or", 48))
		return
	for k: String in POILS:
		var b := Button.new(); b.custom_minimum_size = Vector2(46, 46); var on: bool = r.c.get(q[1], "") == k
		for e: String in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(e, UI.boite(Color(k), 23.0, 4.0 if on else 1.0, UI.BLANC if on else Color(1, 1, 1, 0.25)))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new()); b.pressed.connect(func() -> void: Sons.clic(); r.c[q[1]] = k; _porter()); rang.add_child(b)
func _reposer() -> void: if essai != "": essai = ""; jeu.habiller_rato(jeu.joueur.p)
func _porter() -> void:
	Sauve.note(); jeu.habiller_rato(jeu.joueur.p); if jeu.cond: jeu.habiller_rato(jeu.cond)
	_choix()
# ---------- photo et arcade
func _jouer() -> void:
	match a.get("genre", ""):
		"photo": _photo()
		"achat":
			var q: Array = RAYONS.get(a.get("rayon", ""), RAYONS.livres)[choix]; var S := _souvenirs()
			if S.has(q[0]): return
			if not Sauve.payer(q[1]): Sons.son("refus", 0.6); _dire("Pas assez de crédits", "Les courses en rapportent", UI.ORANGE); return
			S[q[0]] = 1; Sauve.note(); Sons.son("credit", 0.7); _etiquette()
			if S.size() == _total() and not Sauve.d.get("collection", false): Sauve.d["collection"] = true; Sauve.gagner(10000); Sons.son("ovation", 0.7); _dire("Collection complète !", "+ 10 000 crédits", UI.VERT)
		"arcade":
			if etat == "joue": return
			if not Sauve.payer(20): Sons.son("refus", 0.6); _dire("Pas assez de crédits", "Les courses en rapportent", UI.ORANGE); return
			etat = "joue"; t = 0.0; ob.clear(); voie = 1; px = 1.0; pts = 0.0; vit = 1.0; tc = 0.4; b_jouer.disabled = true
			if cartes == null or not is_instance_valid(cartes): cartes = Control.new(); cartes.set_anchors_preset(Control.PRESET_FULL_RECT); cartes.mouse_filter = Control.MOUSE_FILTER_IGNORE; cartes.draw.connect(_ecran); add_child(cartes); move_child(cartes, 0)
		_: super()
func _photo() -> void:
	if etat == "pose" or not Sauve.payer(30): Sons.son("refus", 0.5); return
	etat = "pose"; bas.visible = false; if is_instance_valid(tirage): tirage.get_parent().queue_free()
	await get_tree().create_timer(0.35).timeout; await RenderingServer.frame_post_draw; if not actif(): return
	var im := get_viewport().get_texture().get_image(); var s := im.get_size(); var l := int(s.y * 0.92); im = im.get_region(Rect2i((s.x - l) / 2, int(s.y * 0.04), l, l)); im.resize(420, 420); Sons.son("clic", 0.9)
	var ec := ColorRect.new(); ec.color = Color(1, 1, 1, 0.95); ec.set_anchors_preset(Control.PRESET_FULL_RECT); ec.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(ec); create_tween().tween_property(ec, "modulate:a", 0.0, 0.55); var ca := PanelContainer.new(); var bo := UI.boite(Color(0.97, 0.96, 0.93), 6.0); ca.add_theme_stylebox_override("panel", UI.marges(bo, 16, 16)); tirage = TextureRect.new(); tirage.texture = ImageTexture.create_from_image(im); ca.add_child(tirage); ca.rotation_degrees = -4.0; ca.position = Vector2(60, 70); ca.scale = Vector2.ONE * 0.62; add_child(ca)
	bas.visible = true; etat = "attente"; _dire("Bien joué", "Une photo, 30 crédits", UI.VERT)
func maj(dt: float) -> void:
	if not actif(): return
	super(dt)
	if not actif(): return
	if a.genre == "achat" and choix != der: _etiquette()
	if a.genre == "arcade" and etat == "joue": _course(dt)
func _course(dt: float) -> void: ## trois voies, des voitures à éviter, de plus en plus vite
	if Input.is_action_just_pressed("gauche"): voie = maxi(voie - 1, 0); Sons.son("clic", 0.3, 1.3)
	if Input.is_action_just_pressed("droite"): voie = mini(voie + 1, 2); Sons.son("clic", 0.3, 1.3)
	px = lerpf(px, float(voie), 1.0 - exp(-dt * 16.0)); vit = 1.0 + t * 0.045; pts += dt * vit * 10.0; tc -= dt * vit
	if tc < 0.0: tc = randf_range(0.42, 0.75); var v := randi() % 3; ob.append([v, -0.15, randi() % 5]); if t > 9.0 and randf() < 0.45: ob.append([(v + 1 + randi() % 2) % 3, -0.15 - randf() * 0.12, randi() % 5])
	for o: Array in ob: o[1] += dt * 0.62 * vit
	ob = ob.filter(func(o: Array) -> bool: return o[1] < 1.2)
	for o: Array in ob:
		if absf(float(o[0]) - px) < 0.62 and o[1] > 0.735 and o[1] < 0.955:
			etat = "attente"; b_jouer.disabled = false; var g := mini(int(pts * 0.45), 150); var rec := int(Sauve.d.get("arcade", 0)); Sons.son("choc1", 0.5)
			if int(pts) > rec: Sauve.d["arcade"] = int(pts); Sauve.note()
			Sauve.gagner(g); _dire("%d points · + %d crédits" % [int(pts), g], "Nouveau record !" if int(pts) > rec else "Record : %d points" % rec, UI.VERT); cartes.queue_redraw(); return
	if is_instance_valid(info): info.text = "%d points" % int(pts)
	cartes.queue_redraw()
func _unhandled_input(e: InputEvent) -> void: ## au doigt : toucher la moitié gauche ou droite de l'écran
	if a.get("genre", "") != "arcade" or etat != "joue": return
	if e is InputEventScreenTouch and e.pressed: voie = clampi(voie + (-1 if e.position.x < get_viewport().get_visible_rect().size.x * 0.5 else 1), 0, 2)
func _ecran() -> void:
	var s := cartes.size; var h := s.y * 0.66; var w := h * 0.72; var o := Vector2(s.x * 0.5 - w * 0.5, s.y * 0.05); var R := Rect2(o, Vector2(w, h)); cartes.draw_rect(R.grow(10), Color(0.03, 0.03, 0.05, 0.96)); cartes.draw_rect(R, Color(0.05, 0.04, 0.13)); var N := [Color(1.0, 0.25, 0.6), Color(0.25, 0.75, 1.0), Color(1.0, 0.7, 0.2), Color(0.55, 0.4, 1.0), Color(0.3, 0.95, 0.65)]
	var lx := w * 0.86 / 3.0; var x0 := o.x + w * 0.07; cartes.draw_rect(Rect2(x0, o.y, lx * 3.0, h), Color(0.09, 0.09, 0.15))
	for k in [0, 3]: cartes.draw_rect(Rect2(x0 + lx * k - 3.0, o.y, 6.0, h), N[0 if k == 0 else 1])
	for k in [1, 2]: for i in 9: var y := fposmod(i / 8.0 + pts * 0.062, 1.125) - 0.0625; if y > 0.0 and y < 0.94: cartes.draw_rect(Rect2(x0 + lx * k - 2.5, o.y + y * h, 5.0, h * 0.06), Color(1, 1, 1, 0.55))
	for q: Array in ob: if q[1] > 0.06 and q[1] < 0.95: _auto(Vector2(x0 + lx * (q[0] + 0.5), o.y + q[1] * h), lx * 0.52, N[q[2]], false)
	_auto(Vector2(x0 + lx * (px + 0.5), o.y + h * 0.85), lx * 0.52, UI.BLANC, true)
func _auto(c: Vector2, l: float, co: Color, moi: bool) -> void:
	var h := l * 1.75; cartes.draw_style_box(UI.boite(co, l * 0.26), Rect2(c - Vector2(l, h) * 0.5, Vector2(l, h))); cartes.draw_style_box(UI.boite(Color(0.05, 0.06, 0.12), l * 0.14), Rect2(c + Vector2(-l * 0.36, -h * (0.24 if moi else 0.02)), Vector2(l * 0.72, h * 0.24))); var y := -h * 0.5 if moi else h * 0.5 - 5.0
	for s: float in [-0.34, 0.34]: cartes.draw_rect(Rect2(c + Vector2(l * s - l * 0.10, y), Vector2(l * 0.2, 5)), Color(1, 0.95, 0.7)); cartes.draw_rect(Rect2(c + Vector2(l * s - l * 0.10, -y - 5.0), Vector2(l * 0.2, 5)), Color(1, 0.15, 0.15))
func _plan(i: int) -> void: ## à l'opéra : loge, orchestre, balcon, face à la scène
	if not a.has("opera"): super(i); return
	var V := [[Vector3(-3, 2.4, -14), Vector3(0, 3.2, -31)], [Vector3(9.4, 6.0, -17), Vector3(-1, 3.0, -31)], [Vector3(-4.5, 2.2, -24), Vector3(1, 2.4, -32)], [Vector3(0, 7.4, -7), Vector3(0, 4.4, -31)]]; var c := _vers(Interieur.O + V[i][0], Interieur.O + V[i][1]); X0 = c if i > 0 or kx >= 1.0 else X0; X1 = c; f1 = [56.0, 46.0, 50.0, 62.0][i]
