class_name Jeux extends CanvasLayer
## Jeux du casino : machine à sous, roulette, vingt et un, roue du jour, bar, spectacle. On n'y mise que les crédits gagnés en jouant, jamais d'argent réel.
var jeu: Jeu
var inter: Interieur
var a := {} # ce que l'on fait ; vide : rien
var t := 0.0; var etat := "" # attente, tourne, joue
var mise := 100; var choix := 0; var res := {}
var bas: PanelContainer; var info: Label; var sous: Label; var b_jouer: Button; var b_autre: Button; var cartes: Control
var X0 := Transform3D.IDENTITY; var X1 := Transform3D.IDENTITY; var f1 := 50.0; var kx := 0.0
var bille: MeshInstance3D
const NUM := [0, 32, 15, 19, 4, 21, 2, 25, 17, 34, 6, 27, 13, 36, 11, 30, 8, 23, 10, 5, 24, 16, 33, 1, 20, 14, 31, 9, 22, 18, 29, 7, 28, 12, 35, 3, 26]
const ROUGE := [1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36]
const GAIN := [[1, 25.0, 0.005, "Trois sept"], [0, 50.0, 0.002, "Trois soleils"], [2, 12.0, 0.009, "Trois diamants"], [5, 8.0, 0.015, "Trois étoiles"], [3, 5.0, 0.025, "Trois cloches"], [7, 4.0, 0.035, "Trois barres"], [6, 3.0, 0.045, "Trois fleurs"], [4, 2.0, 0.070, "Trois vagues"]] # symbole, gain, chance
const POIDS := [6, 6, 0, 6, 3, 5, 1, 7, 6, 3, 5, 6, 3, 0, 6, 7, 2, 5, 4, 1] # chances de chaque part de la roue du jour
func _ready() -> void: layer = 6
func actif() -> bool: return not a.is_empty()
func commencer(q: Dictionary) -> void:
	if actif(): return
	match q.genre:
		"bar": _bar(); return
		"courses": jeu.menu.ouvrir("courses"); return
	a = q; t = 0.0; etat = "attente"; jeu.main_au_joueur(false); jeu.souris(false); jeu.hud.proposer("", ""); X0 = jeu.cam.global_transform; kx = 0.0; jeu.cam.fixe = true; jeu.joueur.visible = false; Sons.clic(); var O := Interieur.O; var p := O + Vector3(q.p[0], q.p[1], q.p[2])
	match q.genre:
		"machine": var m := O + Vector3(q.m[0], 0, q.m[2]); var d := (p - m).normalized(); d.y = 0.0; X1 = _vers(m + d * 0.98 + Vector3.UP * 1.36, m + Vector3.UP * 1.22); f1 = 58.0; _panneau("Machine à sous", ["100", "500", "1 000"], [], "Jouer")
		"roulette": var c: Array = _mob("cylindre", p); var w: Vector3 = (c[0] as Node3D).global_position; a.mob = c; var l := (p - w); l.y = 0.0; X1 = _vers(w + l.normalized() * 0.75 + Vector3(0, 0.95, 0.35), w + l.normalized() * 0.42); f1 = 60.0; _panneau("Roulette", ["100", "500", "1 000"], ["Rouge", "Noir", "Pair", "Impair", "Zéro"], "Lancer la bille")
		"roue": var c: Array = _mob("roue", p); a.mob = c; var w: Vector3 = (c[0] as Node3D).global_position; var l := p - w; l.y = 0.0; X1 = _vers(w + l.normalized() * 5.6 + Vector3.DOWN * 0.7, w + Vector3.UP * 0.1); f1 = 58.0; _panneau("Roue du jour", [], [], "Tourner la roue"); if not _roue_libre(): _dire("La roue tourne une fois par jour", "Reviens demain"); b_jouer.disabled = true
		"cartes": X1 = _vers(p + Vector3.UP * 1.75, p + (Vector3(q.c[0], 0, q.c[2]) + O - p).normalized() * 2.0 + Vector3.UP * 1.05); f1 = 62.0; _panneau("Vingt et un", ["100", "500", "1 000"], [], "Distribuer")
		"spectacle": a.i = 0; _panneau("", [], [], ""); _plan(0)
func _vers(o: Vector3, c: Vector3) -> Transform3D: return Transform3D(Basis.IDENTITY, o).looking_at(c, Vector3.UP)
func _mob(n: String, p: Vector3) -> Array:
	var b := []; var d := 1e9
	for m: Array in inter.mob: if m[4].piece == n: var e: float = (m[0] as Node3D).global_position.distance_to(p); if e < d: d = e; b = m
	return b
func finir() -> void:
	if not actif(): return
	if a.has("mob"): (a.mob as Array)[2] = float(a.mob[4].v)
	a = {}; etat = ""; inter.mat.set_shader_parameter("joue_p", Vector4.ZERO); for n: Node in get_children(): n.queue_free()
	bas = null; cartes = null; if is_instance_valid(bille): bille.queue_free()
	jeu.cam.fixe = false; var y := jeu.cam.yaw; var pi := jeu.cam.pit; jeu.cam.enchainer(0.5); jeu.cam.yaw = y; jeu.cam.pit = pi; jeu.joueur.visible = true; jeu.main_au_joueur(true)
# ---------- panneau
func _panneau(titre: String, mises: Array, paris: Array, jouer: String) -> void:
	var R := UI.plein(Control.new()); R.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(R); bas = UI.verre(28, 22, 16); var L := UI.colonne(12)
	info = UI.texte(titre, 25, 700); info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; sous = UI.texte("Crédits du jeu uniquement", 16, 500, Color(1, 1, 1, 0.7)); sous.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if titre != "": L.add_child(UI.colonne(0, [info, sous]))
	if not paris.is_empty(): choix = 0; L.add_child(UI.segments(paris, 0, func(i: int) -> void: if etat == "attente": choix = i, 46.0, 84.0))
	var B := UI.ligne(12); B.alignment = BoxContainer.ALIGNMENT_CENTER; if not mises.is_empty(): mise = 100; B.add_child(UI.segments(mises, 0, func(i: int) -> void: if etat == "attente": mise = [100, 500, 1000][i], 50.0, 66.0))
	if jouer != "": b_jouer = UI.bouton(jouer, "", _jouer, "plein", 54.0); B.add_child(b_jouer); b_autre = UI.bouton("Rester", "", _rester, "verre", 54.0); b_autre.visible = false; B.add_child(b_autre)
	B.add_child(UI.bouton("Quitter", "", finir, "verre", 54.0)); L.add_child(B); bas.add_child(L); bas.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); bas.grow_horizontal = Control.GROW_DIRECTION_BOTH; bas.grow_vertical = Control.GROW_DIRECTION_BEGIN; bas.offset_bottom = -26.0; bas.offset_top = -26.0; R.add_child(bas)
	if b_jouer and jouer != "": b_jouer.grab_focus.call_deferred()
func _dire(s: String, d := "Crédits du jeu uniquement", c := UI.BLANC) -> void: if is_instance_valid(info): UI.couleur(info, c); info.text = s; sous.text = d
func _payer() -> bool:
	if Sauve.payer(mise): return true
	Sons.son("refus", 0.6); _dire("Pas assez de crédits", "Les courses en rapportent", UI.ORANGE); return false
func _solde(g: int, nom := "") -> void: ## fin d'une partie : crédite et annonce
	etat = "attente"; if is_instance_valid(b_jouer): b_jouer.disabled = false
	if g > 0: Sauve.gagner(g); Sons.son("credit", 0.8); _dire("%s · + %s" % [nom, UI.nombre(g)] if nom != "" else "+ %s crédits" % UI.nombre(g), "Il te reste %s crédits" % UI.nombre(int(Sauve.d.credits)), UI.VERT)
	else: _dire(nom if nom != "" else "Perdu", "Il te reste %s crédits" % UI.nombre(int(Sauve.d.credits)))
func _jouer() -> void:
	if etat == "joue": _tirer(); return
	if etat != "attente": return
	match a.genre:
		"machine":
			if not _payer(): return
			var x := randf(); var S := [randi() % 8, randi() % 8, randi() % 8]; res = {"g": 0, "n": ""}; var s := 0.0
			for q: Array in GAIN: s += q[2]; if x < s: S = [q[0], q[0], q[0]]; res = {"g": int(mise * float(q[1])), "n": q[3]}; break
			if res.g == 0 and S[0] == S[1] and S[1] == S[2]: S[2] = (S[2] + 1 + randi() % 6) % 8
			res.s = S; etat = "tourne"; t = 0.0; b_jouer.disabled = true; _dire("Bonne chance"); Sons.son("rapport", 0.5)
		"roulette":
			if not _payer(): return
			etat = "tourne"; t = 0.0; res = {"i": randi() % 37, "b": -1}; b_jouer.disabled = true; _dire("Rien ne va plus"); (a.mob as Array)[2] = 0.22
			if not is_instance_valid(bille): bille = MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = 0.013; sp.height = 0.026; bille.mesh = sp; var ma := StandardMaterial3D.new(); ma.albedo_color = Color(0.95, 0.94, 0.9); ma.roughness = 0.15; ma.emission_enabled = true; ma.emission = Color(0.5, 0.48, 0.45); bille.material_override = ma; bille.layers = 1 | (1 << 9); inter.add_child(bille)
		"roue":
			if not _roue_libre(): return
			var n := 0; for p: int in POIDS: n += p
			var x := randi() % n; var i := 0; while x >= POIDS[i]: x -= POIDS[i]; i += 1
			Sauve.d["roue_jour"] = Time.get_date_string_from_system(); Sauve.note(); var m: Array = a.mob; m[2] = 0.0; var but := PI * 0.5 - (PI * 0.5 - i * TAU / 20.0) + randf_range(-0.10, 0.10); res = {"i": i, "de": float(m[3]), "a": fposmod(but, TAU) + TAU * 6.0}; etat = "tourne"; t = 0.0; b_jouer.disabled = true; _dire("La roue tourne")
		"cartes":
			if not _payer(): return
			res = {"p": [], "m": [], "J": _paquet()}; for k in 2: res.m.append(res.J.pop_back()); res.p.append(res.J.pop_back())
			etat = "joue"; b_jouer.text = "Tirer"; b_autre.visible = true; _table(); Sons.son("page", 0.6)
			if _val(res.m) == 21: _rester()
			else: _dire("Tu as %d" % _val(res.m), "Le croupier montre %d" % _val([res.p[0]]))
# ---------- chaque image
func maj(dt: float) -> void:
	if not actif(): return
	if Input.is_action_just_pressed("menu") or Input.is_action_just_pressed("descendre"): finir(); return
	if Input.is_action_just_pressed("action") and kx > 0.3 and is_instance_valid(b_jouer) and not b_jouer.disabled and b_jouer.visible: _jouer()
	t += dt; kx = minf(kx + dt / 0.55, 1.0); var w := kx * kx * (3.0 - 2.0 * kx); jeu.cam.global_transform = X0.orthonormalized().interpolate_with(X1.orthonormalized(), w); jeu.cam.fov = lerpf(60.0, f1, w); jeu.cam.near = 0.05
	match a.genre:
		"machine":
			if etat == "tourne" or res.has("s"):
				var S: Array = res.s; inter.mat.set_shader_parameter("joue_p", Vector4(a.m[0], 0, a.m[2], 1.0)); inter.mat.set_shader_parameter("joue_r", Vector4(S[0], S[1], S[2], t))
				if etat == "tourne": for k in 3: var ar := 1.6 + k * 0.75; if t >= ar and t - dt < ar: Sons.son("clic", 0.8, 0.8 + 0.1 * k)
				if etat == "tourne" and t > 3.35: _solde(res.g, res.n); if res.g >= mise * 8: Sons.son("ovation", 0.7)
		"roulette": if etat == "tourne" or res.has("i"): _bille(dt)
		"roue":
			if etat == "tourne":
				var k := clampf(t / 6.5, 0.0, 1.0); var e := 1.0 - pow(1.0 - k, 3.2); var m: Array = a.mob; var av := int(float(m[3]) / (TAU / 20.0)); m[3] = lerpf(res.de, res.a, e); (m[0] as Node3D).rotation.z = m[3]; if int(float(m[3]) / (TAU / 20.0)) != av: Sons.son("clic", 0.5, 1.2)
				if k >= 1.0: m[3] = fposmod(float(m[3]), TAU); _lot(int(res.i))
		"spectacle":
			if t > 9.0: t = 0.0; a.i = (int(a.i) + 1) % 4; _plan(a.i)
			else: X1.origin += X1.basis.x * dt * 0.35
func _bille(dt: float) -> void: ## la bille tourne à contresens, ralentit, tombe et reste dans sa case
	var m: Array = a.mob; var c: Vector3 = (m[0] as Node3D).global_position - Interieur.O; var th: float = m[3]; var fin: float = -PI * 0.5 + int(res.i) * TAU / 37.0 - th; var T := 5.2; var an := fin; var r := 0.245; var y := 0.045
	if t < T: var u := t / T; var e := 1.0 - u; an = fin - (e * e * 21.0 + e * 5.0); var ch := smoothstep(0.62, 0.97, u); r = lerpf(0.50, 0.245, ch); y = lerpf(0.105, 0.045, ch) + absf(sin(u * 46.0)) * 0.035 * ch * (1.0 - ch) * 4.0; if int(t * 7.0) != int((t - dt) * 7.0) and ch > 0.02 and ch < 0.98: Sons.son("clic", 0.35, 1.5)
	bille.position = c + Vector3(cos(an) * r, y, sin(an) * r)
	if etat == "tourne" and t > T + 0.5:
		var n: int = NUM[res.i]; var ro := n in ROUGE; var ok: bool = [ro, n > 0 and not ro, n > 0 and n % 2 == 0, n % 2 == 1, n == 0][choix]; _solde(mise * (36 if choix == 4 else 2) if ok else 0, "%d %s" % [n, "vert" if n == 0 else "rouge" if ro else "noir"]); (m as Array)[2] = 0.10
func _roue_libre() -> bool: return str(Sauve.d.get("roue_jour", "")) != Time.get_date_string_from_system()
func _lot(i: int) -> void:
	var L: Array = JSON.parse_string(FileAccess.get_file_as_string(Interieur.D + "roue.json")); var s: String = L[i]; etat = "fini"; Sons.son("victoire", 0.7)
	if s == "RATÉ": _dire("Raté", "Reviens demain")
	elif s == "REJOUE": Sauve.d["roue_jour"] = ""; Sauve.note(); etat = "attente"; b_jouer.disabled = false; _dire("Tu peux rejouer", "")
	elif s == "GROS LOT":
		var v := Interieur.vedette(); if Sauve.d.poss.has(v): Sauve.gagner(15000); _dire("Gros lot · + 15 000", "Tu possèdes déjà cette voiture", UI.OR)
		else: Sauve.d.poss[v] = {}; _dire("Gros lot · %s" % Catalogue.fiche(v).nom, "La voiture t’attend au garage", UI.OR); Sons.son("ovation", 0.9)
	elif s.ends_with("ÉCLATS"): Sauve.gagner(0, int(s)); _dire("+ %s" % s.to_lower(), "Reviens demain", UI.VERT)
	else: Sauve.gagner(int(s.replace(" ", "")), 0); _dire("+ %s crédits" % s, "Reviens demain", UI.VERT)
	Sauve.ecrire()
# ---------- vingt et un
func _paquet() -> Array: var J := range(52); J.shuffle(); return J
func _val(L: Array) -> int:
	var s := 0; var n := 0
	for k: int in L: var v := k % 13 + 1; s += mini(v, 10); if v == 1: n += 1
	return s + 10 if n > 0 and s <= 11 else s
func _tirer() -> void:
	res.m.append(res.J.pop_back()); Sons.son("page", 0.6); _table(); var v := _val(res.m)
	if v > 21: _fin_cartes("Dépassé, %d" % v, 0)
	elif v == 21: _rester()
	else: _dire("Tu as %d" % v, "Le croupier montre %d" % _val([res.p[0]]))
func _rester() -> void:
	if etat != "joue": return
	etat = "croupier"; b_autre.visible = false; b_jouer.disabled = true; var m := _val(res.m); var nat: bool = m == 21 and res.m.size() == 2; _table(true)
	while _val(res.p) < 17 and not nat:
		await get_tree().create_timer(0.7).timeout
		if not actif(): return
		res.p.append(res.J.pop_back()); Sons.son("page", 0.6); _table(true)
	await get_tree().create_timer(0.6).timeout
	if not actif(): return
	var p := _val(res.p); if nat and not (p == 21 and res.p.size() == 2): _fin_cartes("Vingt et un", int(mise * 2.5))
	elif p > 21 or m > p: _fin_cartes("%d contre %d" % [m, p], mise * 2)
	elif m == p: _fin_cartes("Égalité, %d" % m, mise)
	else: _fin_cartes("%d contre %d" % [m, p], 0)
func _fin_cartes(s: String, g: int) -> void: _table(true); _solde(g, s); b_jouer.text = "Rejouer"; b_autre.visible = false
func _table(tout := false) -> void: ## cartes dessinées au centre de l'écran : le croupier en haut, le joueur en bas
	if not is_instance_valid(cartes): cartes = UI.plein(Control.new()); cartes.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(cartes); move_child(cartes, 0); cartes.draw.connect(_dessine)
	res.tout = tout; cartes.queue_redraw()
func _dessine() -> void:
	var c := cartes.size * 0.5; var k := clampf(cartes.size.y / 900.0, 0.55, 1.4)
	for r in 2:
		var L: Array = res.p if r == 0 else res.m; var y := c.y - (300.0 if r == 0 else 90.0) * k
		for i in L.size(): _carte(Vector2(c.x + (i - (L.size() - 1) * 0.5) * 108.0 * k - 50.0 * k, y), k, L[i], r == 0 and i == 1 and not res.tout)
func _carte(p: Vector2, k: float, n: int, dos: bool) -> void:
	var t2 := Vector2(100, 144) * k; cartes.draw_style_box(UI.boite(Color(0, 0, 0, 0.35), 12.0 * k), Rect2(p + Vector2(2, 4) * k, t2)); cartes.draw_style_box(UI.boite(Color(0.97, 0.96, 0.93), 11.0 * k), Rect2(p, t2))
	if dos: cartes.draw_style_box(UI.boite(Color(0.50, 0.07, 0.10), 8.0 * k), Rect2(p + Vector2(7, 7) * k, t2 - Vector2(14, 14) * k)); for i in 5: cartes.draw_arc(p + t2 * 0.5, (8.0 + i * 7.0) * k, 0, TAU, 32, Color(0.92, 0.72, 0.36), 1.6 * k, true)
	if dos: return
	var co := Color(0.72, 0.06, 0.09) if floori(n / 13.0) in [1, 2] else Color(0.06, 0.06, 0.08); var s: String = ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "V", "D", "R"][n % 13]
	cartes.draw_string(UI.police(700), p + Vector2(9, 32) * k, s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(29 * k), co); _signe(p + Vector2(20, 50) * k, 9.0 * k, floori(n / 13.0), co); _signe(p + Vector2(56, 90) * k, 25.0 * k, floori(n / 13.0), co)
func _signe(c: Vector2, r: float, f: int, co: Color) -> void: ## pique, cœur, carreau, trèfle
	if f == 2: cartes.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 1.1), c + Vector2(r * 0.8, 0), c + Vector2(0, r * 1.1), c + Vector2(-r * 0.8, 0)]), co); return
	if f == 3:
		for q: Vector2 in [Vector2(0, -0.5), Vector2(-0.5, 0.25), Vector2(0.5, 0.25)]: cartes.draw_circle(c + q * r, r * 0.46, co, true, -1.0, true)
	else:
		var s := 1.0 if f == 1 else -1.0; for x: float in [-0.44, 0.44]: cartes.draw_circle(c + Vector2(x * r, -0.28 * r * s), r * 0.50, co, true, -1.0, true)
		cartes.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.90 * r, -0.08 * r * s), c + Vector2(0.90 * r, -0.08 * r * s), c + Vector2(0, 1.05 * r * s)]), co)
	if f != 1: cartes.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -0.1 * r), c + Vector2(r * 0.34, r * 1.05), c + Vector2(-r * 0.34, r * 1.05)]), co)
# ---------- bar et spectacle
func _bar() -> void:
	if not Sauve.payer(20): Sons.son("refus", 0.6); jeu.hud.annonce("Pas assez de crédits", "", "credit", UI.ORANGE); return
	Sons.son("verre", 0.18, 2.4); jeu.hud.annonce(["Jus de mangue de la Sylve", "Limonade des Dunes", "Thé glacé du Val", "Citronnade du Port", "Sirop des Cimes"][randi() % 5], "− 20 crédits", "credit", UI.VERT)
func _plan(i: int) -> void: ## la caméra passe d'une place à l'autre dans la salle du spectacle
	var V := [[Vector3(-5, 2.6, -119), Vector3(0, 3.4, -140)], [Vector3(10, 2.2, -126), Vector3(-1, 2.6, -138)], [Vector3(-9, 3.4, -130), Vector3(1, 2.4, -138)], [Vector3(0, 6.2, -117.5), Vector3(0, 4.0, -140)]]; X0 = _vers(Interieur.O + V[i][0], Interieur.O + V[i][1]) if i > 0 or kx >= 1.0 else X0; X1 = _vers(Interieur.O + V[i][0], Interieur.O + V[i][1]); f1 = [58.0, 46.0, 50.0, 64.0][i]
