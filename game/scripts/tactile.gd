class_name Tactile extends CanvasLayer
## Commandes à l'écran : volant ou manche au pouce gauche, pédales au pouce droit, caméra en glissant ailleurs. Gère plusieurs doigts.
var jeu: Node
var R: Control
var B := {}
var doigts := {}
var socle: Panel
var rail: StyleBoxFlat
var manche: Panel
var mode := ""
var course_pied := false
var repos := Vector2(170, 400)
var ancre := Vector2.ZERO
var k_aide := ""
const BORD := 44.0 # marge latérale : encoche et arrondis de l'écran
func _ready() -> void:
	layer = 6; R = UI.plein(Control.new()); R.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(R)
	socle = _panneau(Color(0.05, 0.06, 0.08, 0.30), 40.0, 1.5, Color(1, 1, 1, 0.30)); rail = socle.get_theme_stylebox("panel"); manche = _panneau(Color(1, 1, 1, 0.82), 34.0, 0.0, Color.WHITE); manche.size = Vector2(68, 68)
	# nom : [icône, commande tactile, action, largeur, hauteur, x depuis la droite, y depuis le bas]
	for e: Array in [["gaz", "haut", "gaz", "", 108, 158, 78, 112], ["frein", "frein", "frein", "", 96, 104, 192, 85], ["main", "fmain", "main", "", 70, 70, 192, 190], ["turbo", "eclair", "turbo", "", 84, 84, 78, 250], ["monter", "haut", "monte+", "", 104, 104, 78, 200], ["baisser", "bas", "monte-", "", 104, 104, 78, 84], ["sortir", "sortir", "", "action", 58, 58, 286, 62], ["reset", "reset", "", "reset", 58, 58, 286, 62], ["camera", "camera", "", "camera", 54, 54, 40, 424], ["klaxon", "klaxon", "", "klaxon", 54, 54, 106, 424], ["phares", "phares", "", "phares", 54, 54, 172, 424], ["repare", "reset", "", "reset", 62, 62, 286, 142], ["voler", "helico", "", "voler", 70, 70, 286, 140], ["saut", "sauter", "monte+", "saut", 98, 98, 82, 92], ["courir", "courir", "", "", 74, 74, 184, 74], ["plonger", "bas", "monte-", "", 74, 74, 184, 166], ["pause", "pause", "", "menu", 54, 54, 40, 498]]:
		var p := _panneau(Color(0.05, 0.06, 0.08, 0.34), minf(e[4], e[5]) * 0.5, 1.5, Color(1, 1, 1, 0.26)); p.size = Vector2(e[4], e[5]); p.pivot_offset = p.size * 0.5; var t := minf(e[4], e[5]) * 0.48; var i := UI.icone(e[1], t); i.position = (p.size - Vector2(t, t)) * 0.5; i.size = Vector2(t, t); p.add_child(i)
		B[e[0]] = {n = p, tact = e[2], act = e[3], d = Vector2(e[6], e[7]), s = p.get_theme_stylebox("panel"), i = i, on = false}
	R.resized.connect(_placer); _placer(); visible = false
func _panneau(c: Color, r: float, b: float, cb: Color) -> Panel:
	var p := Panel.new(); var s := UI.boite(c, 99.0, 0.0, cb); s.set_corner_radius_all(int(r)); s.corner_detail = 14 # sous le pouce, les boutons restent ronds
	if b > 0.0: s.set_border_width_all(int(ceilf(b))); s.border_color = cb
	p.add_theme_stylebox_override("panel", s); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; R.add_child(p); return p
func _placer() -> void:
	for k: String in B: var b: Dictionary = B[k]; b.n.position = Vector2(R.size.x - BORD - b.d.x, R.size.y - b.d.y) - b.n.size * 0.5
	repos = Vector2(BORD + 132, R.size.y - 118); if not _doigt("dir"): _socle(repos, Vector2.ZERO)
func _doigt(k: String) -> bool:
	for i: int in doigts: if doigts[i].k == k: return true
	return false
func _deux_axes() -> bool: return mode in ["pied", "avion", "vol"]
func _socle(o: Vector2, d: Vector2) -> void: ## capsule du volant ou cercle du manche
	ancre = o; var z := Vector2(150, 150) if _deux_axes() else Vector2(236, 78); rail.set_corner_radius_all(int(z.y * 0.5)); socle.size = z; socle.position = o - z * 0.5; manche.position = o + d - manche.size * 0.5
func _vues() -> Array: ## boutons utiles maintenant
	if mode == "pied": return ["saut", "courir", "plonger", "pause", "camera"]
	if jeu.courses.etat == "feux": return ["gaz", "frein"] # au feu rouge : le pouce se place déjà sur les gaz
	var v: Vehicule = jeu.veh; var L := ["pause", "camera", "klaxon", "phares"]; L.append("reset" if jeu.courses.etat != "" else "sortir")
	if mode == "vol": L.append_array(["monter", "baisser"])
	else: L.append_array(["gaz", "frein"])
	if mode == "route" and v.genre in ["voiture", "quad", "moto", "traineau", "vis"]: L.append("main")
	if v.a_nitro and v.genre != "sousmarin" and (mode != "vol" or v.genre in Engin.VOLE): L.append("turbo")
	if v.c.vol and v.genre != "motovolante" and jeu.courses.etat == "": L.append("voler")
	if jeu.courses.etat == "" and _abimee(v): L.append("repare")
	return L
func _abimee(v: Vehicule) -> bool: return v.abime or v.feu > 0.0 or v.degats > 0.45 ## le bouton pour réparer apparaît
func maj() -> void:
	var o: bool = (jeu.libre or jeu.courses.etat == "feux") and not jeu.menu.ouvert and not jeu.hud.t_sobre
	if o != visible: visible = o; _lacher_tout()
	if not o: return
	var v: Vehicule = jeu.veh; var m := "pied" if v == null else ("avion" if v.genre == "avion" else ("vol" if v.genre in ["helico", "motovolante", "sousmarin"] or v.genre in Engin.MANCHE or v.en_vol else "route"))
	if m != mode: mode = m; _lacher_tout(); _socle(repos, Vector2.ZERO)
	var L := _vues()
	for k: String in B: B[k].n.visible = k in L
	var tp := Vector2(198, 142) if mode == "vol" else Vector2(78, 250) # en vol, la nitro passe à gauche des flèches
	if B.turbo.d != tp: B.turbo.d = tp; _placer()
	var rp := Vector2(286, 222) if B.voler.n.visible else Vector2(286, 142)
	if B.repare.d != rp: B.repare.d = rp; _placer()
	_peindre("courir", course_pied); var d := _doigt("dir"); socle.modulate.a = move_toward(socle.modulate.a, 1.0 if d else 0.55, 0.08); manche.modulate.a = move_toward(manche.modulate.a, 1.0 if d else 0.45, 0.08); Cmd.tact.turbo = 1.0 if B.turbo.on or mode == "pied" and course_pied else 0.0
func _peindre(k: String, o: bool) -> void:
	var b: Dictionary = B[k]
	if b.on == o: return
	b.on = o; b.s.bg_color = Color(1, 1, 1, 0.80) if o else Color(0.05, 0.06, 0.08, 0.34); b.i.modulate = UI.NOIR if o else UI.BLANC; var w: Tween = b.n.create_tween(); w.tween_property(b.n, "scale", Vector2.ONE * (0.93 if o else 1.0), 0.07)
func _presser(k: String, o: bool) -> void:
	var b: Dictionary = B[k]; if k != "courir": _peindre(k, o)
	match b.tact:
		"": pass
		"monte+": Cmd.tact.monte = 1.0 if o else 0.0
		"monte-": Cmd.tact.monte = -1.0 if o else 0.0
		_: Cmd.tact[b.tact] = 1.0 if o else 0.0
	if k == "courir" and o: course_pied = not course_pied
	if b.act != "": _action(b.act, o)
func _action(a: String, o: bool) -> void:
	if o: Input.action_press(a)
	else: Input.action_release(a)
func _lacher_tout() -> void:
	for i: int in doigts.keys(): _fin(i)
	doigts.clear(); for k: String in ["x", "y", "gaz", "frein", "main", "turbo", "monte"]: Cmd.tact[k] = 0.0
func _fin(i: int) -> void:
	var d: Dictionary = doigts[i]; doigts.erase(i)
	if d.k == "b": _presser(d.id, false)
	elif d.k == "aide": _action(d.id, false)
	elif d.k == "dir":
		for k: String in ["x", "y"]: Cmd.tact[k] = 0.0
		if mode == "vol": Cmd.tact.gaz = 0.0; Cmd.tact.frein = 0.0
		_socle(repos, Vector2.ZERO)
func _input(e: InputEvent) -> void:
	if not visible: return
	if e is InputEventScreenTouch:
		if not e.pressed: if doigts.has(e.index): _fin(e.index)
		if not e.pressed: return
		if doigts.has(e.index): _fin(e.index)
		var p: Vector2 = e.position; var mieux := ""; var dm := 16.0 # tolérance autour des boutons
		for k: String in B:
			var n: Panel = B[k].n; if not n.visible: continue
			var r := n.get_global_rect(); var q := p.clamp(r.position, r.end).distance_to(p); if q < dm: dm = q; mieux = k
		if mieux != "": doigts[e.index] = {k = "b", id = mieux, o = p}; _presser(mieux, true); return
		var a: Control = jeu.hud.aide; if a.visible and a.get_global_rect().grow(18.0).has_point(p): var ac: String = {"E": "action", "F": "voler", "T": "service"}.get(k_aide, "action"); doigts[e.index] = {k = "aide", id = ac, o = p}; _action(ac, true); return
		if jeu.piste.actif and jeu.piste.panneau.get_global_rect().grow(6.0).has_point(p): jeu.piste.basculer(); return
		if jeu.hud.mini.is_visible_in_tree() and jeu.hud.mini.get_global_rect().has_point(p): _action("carte", true); doigts[e.index] = {k = "aide", id = "carte", o = p}; return
		if p.x < R.size.x * 0.45 and not _doigt("dir"): doigts[e.index] = {k = "dir", id = "", o = p}; _socle(Vector2(maxf(p.x, 90.0), minf(p.y, R.size.y - 56.0)), Vector2.ZERO); return
		doigts[e.index] = {k = "cam", id = "", o = p}
	elif e is InputEventScreenDrag and doigts.has(e.index):
		var d: Dictionary = doigts[e.index]
		if d.k == "cam": Cmd.regard += e.relative * 0.0052 * float(Sauve.d.reglages.sensi)
		elif d.k == "dir": _diriger(e.position - ancre)
func _diriger(v: Vector2) -> void:
	if _deux_axes():
		var q := v.limit_length(62.0) / 62.0; var z := q.normalized() * maxf(q.length() - 0.12, 0.0) / 0.88; Cmd.tact.x = z.x; _socle(ancre, v.limit_length(62.0))
		if mode == "vol": Cmd.tact.gaz = maxf(-z.y, 0.0); Cmd.tact.frein = maxf(z.y, 0.0)
		else: Cmd.tact.y = z.y
	else: var x := clampf(v.x / 80.0, -1.0, 1.0); Cmd.tact.x = signf(x) * maxf(absf(x) - 0.05, 0.0) / 0.95; var mo: bool = jeu.veh != null and jeu.veh.genre == "moto"; Cmd.tact.y = signf(v.y) * clampf((absf(v.y) - 50.0) / 40.0, 0.0, 1.0) if mo else 0.0; _socle(ancre, Vector2(x * 80.0, clampf(v.y, -26.0, 26.0) * float(mo and absf(v.y) > 50.0)))
