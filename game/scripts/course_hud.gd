class_name CourseHud extends CanvasLayer
## Affichage de course : place, tours, temps, écarts, feux de départ, messages, résultats.
var courses: Node; var jeu: Node; var R: Control
var place: Label; var sur: Label; var l1: Label; var l2: Label; var liste: VBoxContainer; var rangs: Array = []; var gros: Label; var petit: Label; var feu: PanelContainer; var pts: Array = []; var cart: Control; var env_: PanelContainer; var prog: Control; var bloc: Control; var res: Control; var cible: Control; var tm := 0.0; var tl := 0.0; var asp: Label; var tw: Tween
func _ready() -> void:
	layer = 6; R = UI.plein(Control.new()); R.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(R); R.visible = false
	bloc = Control.new(); bloc.mouse_filter = Control.MOUSE_FILTER_IGNORE; bloc.position = Vector2(30, 20); R.add_child(bloc); var h := UI.ligne(6); bloc.add_child(h); place = UI.ombre(UI.texte("1", 92, 700), 0.45, 12); sur = UI.ombre(UI.texte("/8", 34, 600, Color(1, 1, 1, 0.75))); sur.size_flags_vertical = Control.SIZE_SHRINK_END; h.add_child(place); h.add_child(sur); h.add_child(UI.vide(14)); var c := UI.colonne(0); c.alignment = BoxContainer.ALIGNMENT_CENTER; l1 = UI.ombre(UI.texte("Tour 1/3", 24, 700)); l2 = UI.ombre(UI.texte("0:00.00", 24, 500, Color(1, 1, 1, 0.88))); c.add_child(l1); c.add_child(l2); h.add_child(c)
	liste = UI.colonne(3); liste.position = Vector2(2, 116); bloc.add_child(liste)
	for i in 5:
		var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", UI.marges(UI.boite(Color(0.05, 0.06, 0.08, 0.42), 9), 11, 3)); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; var a := UI.texte("1", 17, 700); a.custom_minimum_size.x = 20; var d := Panel.new(); d.custom_minimum_size = Vector2(9, 9); d.size_flags_vertical = Control.SIZE_SHRINK_CENTER; d.mouse_filter = Control.MOUSE_FILTER_IGNORE; var n := UI.texte("", 17, 600); n.custom_minimum_size.x = 96; var e := UI.texte("", 16, 500, Color(1, 1, 1, 0.75)); e.custom_minimum_size.x = 62; e.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; p.add_child(UI.ligne(8, [a, d, n, e])); p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; liste.add_child(p); rangs.append([p, a, d, n, e])
	gros = UI.ombre(UI.texte("", 74, 700), 0.5, 16); gros.set_anchors_preset(Control.PRESET_CENTER_TOP); gros.grow_horizontal = Control.GROW_DIRECTION_BOTH; gros.offset_top = 150; gros.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; R.add_child(gros); petit = UI.ombre(UI.texte("", 26, 600), 0.5, 10); petit.set_anchors_preset(Control.PRESET_CENTER_TOP); petit.grow_horizontal = Control.GROW_DIRECTION_BOTH; petit.offset_top = 240; petit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; R.add_child(petit)
	feu = UI.verre(30, 22, 16, Color(0.03, 0.03, 0.04, 0.72)); feu.set_anchors_preset(Control.PRESET_CENTER_TOP); feu.grow_horizontal = Control.GROW_DIRECTION_BOTH; feu.offset_top = 64; feu.mouse_filter = Control.MOUSE_FILTER_IGNORE; var L := UI.ligne(16); feu.add_child(L); R.add_child(feu); feu.visible = false
	for i in 4: var q := Panel.new(); q.custom_minimum_size = Vector2(46, 46); q.mouse_filter = Control.MOUSE_FILTER_IGNORE; L.add_child(q); pts.append(q)
	env_ = UI.verre(22, 18, 11, Color(0.60, 0.08, 0.06, 0.78)); env_.set_anchors_preset(Control.PRESET_CENTER_TOP); env_.grow_horizontal = Control.GROW_DIRECTION_BOTH; env_.offset_top = 96; env_.add_child(UI.ligne(12, [UI.icone("reset", 28), UI.texte("Demi-tour", 24, 700)])); env_.visible = false; env_.mouse_filter = Control.MOUSE_FILTER_IGNORE; R.add_child(env_)
	prog = Control.new(); prog.set_anchors_preset(Control.PRESET_CENTER_TOP); prog.offset_left = -230; prog.offset_right = 230; prog.offset_top = 30; prog.offset_bottom = 46; prog.mouse_filter = Control.MOUSE_FILTER_IGNORE; prog.draw.connect(_barre); R.add_child(prog); cible = Control.new(); UI.plein(cible); cible.mouse_filter = Control.MOUSE_FILTER_IGNORE; cible.draw.connect(_vise); R.add_child(cible)
	asp = UI.ombre(UI.texte("Aspiration", 20, 600, Color(0.6, 0.86, 1.0))); asp.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); asp.grow_horizontal = Control.GROW_DIRECTION_BOTH; asp.offset_top = -92; asp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; asp.modulate.a = 0.0; R.add_child(asp)
	if Cmd.tactile: bloc.position = Vector2(226, 10); bloc.scale = Vector2.ONE * 0.66; liste.visible = false; gros.offset_top = 158; petit.offset_top = petit.offset_top - 2; prog.offset_top = 14; prog.offset_bottom = 30; asp.offset_top = -160
func debut() -> void: R.visible = true; bloc.visible = false; _vide(); envers(false); feu.visible = false; prog.visible = false; gros.text = ""; petit.text = ""; asp.modulate.a = 0.0
func fin() -> void: R.visible = false; _vide(); courses.jeu.hud.visible = true
func _vide() -> void:
	for c: Control in [cart, res]: if is_instance_valid(c): c.queue_free()
	cart = null; res = null
func carton(t: String, l: String, d: String) -> void:
	_vide(); cart = Control.new(); cart.set_anchors_preset(Control.PRESET_BOTTOM_LEFT); cart.offset_left = 64; cart.offset_top = -232; cart.mouse_filter = Control.MOUSE_FILTER_IGNORE; R.add_child(cart); var c := UI.colonne(2, [UI.ombre(UI.texte(l, 24, 600, Color(1, 1, 1, 0.85))), UI.ombre(UI.texte(t, 64, 700), 0.5, 14), UI.ombre(UI.texte(d, 24, 500, Color(1, 1, 1, 0.85)))]); cart.add_child(c); UI.apparait(c, 24.0)
func feux(n: int) -> void:
	if n == 0: _vide(); bloc.visible = true; prog.visible = courses.tours == 0; feu.visible = true; feu.modulate.a = 1.0
	for i in 4: var on := i < n; var c := (Color(0.22, 0.95, 0.40) if n == 9 else Color(1.0, 0.16, 0.10)) if on else Color(1, 1, 1, 0.10); var b := UI.boite(c, 23); b.set_corner_radius_all(23); b.shadow_color = Color(c, 0.5 if on else 0.0); b.shadow_size = 14 if on else 0; (pts[i] as Panel).add_theme_stylebox_override("panel", b)
	if n == 9: dire("Partez !", "", 0.9); var w := create_tween(); w.tween_interval(0.8); w.tween_property(feu, "modulate:a", 0.0, 0.3); w.tween_callback(func() -> void: feu.visible = false)
func dire(a: String, b := "", d := 1.6, c := Color.WHITE) -> void:
	gros.text = a; petit.text = b; UI.couleur(gros, c); gros.reset_size(); gros.pivot_offset = gros.size * 0.5; if tw: tw.kill()
	tw = create_tween(); gros.modulate.a = 1.0; petit.modulate.a = 1.0; gros.scale = Vector2.ONE * 1.25; tw.tween_property(gros, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT); tw.tween_interval(d); tw.tween_property(gros, "modulate:a", 0.0, 0.3); tw.parallel().tween_property(petit, "modulate:a", 0.0, 0.3)
func eclat(s: String, c := Color.WHITE) -> void: petit.text = s; UI.couleur(petit, c); petit.modulate.a = 1.0; var w := create_tween(); w.tween_interval(1.0); w.tween_property(petit, "modulate:a", 0.0, 0.35); w.tween_callback(func() -> void: petit.add_theme_color_override("font_color", Color.WHITE))
func tour(n: int, t: float, rec: bool) -> void: dire("Dernier tour" if n == courses.tours else "Tour %d" % n, UI.chrono(t) + ("  meilleur tour" if rec else ""), 1.5)
func doublee(_p: int) -> void: place.pivot_offset = place.size * 0.5; var w := place.create_tween(); place.scale = Vector2.ONE * 1.3; w.tween_property(place, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
func envers(o: bool) -> void: env_.visible = o
static func rang(n: int) -> String: return "1er" if n == 1 else "%de" % n
func arrivee(p: int, n: int) -> void: feu.visible = false; dire(rang(p) if p > 1 else "Victoire !", "sur %d · %s" % [n, UI.chrono(courses.moi.fin)], 2.2, UI.OR if p == 1 else Color.WHITE); bloc.visible = false; prog.visible = false; envers(false)
func maj(dt: float) -> void:
	if not R.visible or courses.moi == null: return
	var M: Courses.Pil = courses.moi; place.text = str(M.place); sur.text = "/%d" % courses.pilotes.size(); l1.text = "Tour %d/%d" % [clampi(M.tour + 1, 1, courses.tours), courses.tours] if courses.tours > 1 else ("%.1f km" % (maxf(float(courses.T.f if not courses.T.b else courses.T.n) - M.k, 0.0) * 0.004)); l2.text = UI.chrono(courses.t); asp.modulate.a = move_toward(asp.modulate.a, 1.0 if courses.aspi > 0.25 else 0.0, dt * 4.0); tl -= dt
	if prog.visible: prog.queue_redraw()
	cible.queue_redraw()
	if tl < 0.0:
		tl = 0.25; var L: Array = courses.classement(); var a := clampi(M.place - 3, 0, maxi(L.size() - 5, 0))
		for i in 5:
			var r: Array = rangs[i]; var ok := a + i < L.size(); r[0].visible = ok; if not ok: continue
			var P: Courses.Pil = L[a + i]; r[1].text = str(P.place); r[3].text = P.nom; r[0].get_theme_stylebox("panel").bg_color = Color(UI.ACCENT, 0.85) if P.joueur else Color(0.05, 0.06, 0.08, 0.42); r[2].add_theme_stylebox_override("panel", UI.boite(P.c if not P.joueur else Color.WHITE, 5)); var e: float = (P.s - M.s) * 4.0 / maxf(M.v.linear_velocity.length() if is_instance_valid(M.v) else 20.0, 14.0); r[4].text = "" if P.joueur else ("%+.1f" % -e if absf(e) < 60.0 else "")
func _barre() -> void: ## avancement d'un sprint
	var w := prog.size.x; var f := float(courses.T.f); var d := float(courses.T.d); prog.draw_style_box(UI.boite(Color(0, 0, 0, 0.35), 4), Rect2(0, 5, w, 7)); if courses.moi == null: return
	var x := func(P: Courses.Pil) -> float: return clampf((P.s - d) / maxf(f - d, 1.0), 0.0, 1.0) * w
	prog.draw_style_box(UI.boite(Color(1, 1, 1, 0.55), 4), Rect2(0, 5, maxf(x.call(courses.moi), 7.0), 7))
	for P: Courses.Pil in courses.pilotes: if not P.joueur: prog.draw_circle(Vector2(x.call(P), 8.5), 6.0, Color(0, 0, 0, 0.5), true, -1.0, true); prog.draw_circle(Vector2(x.call(P), 8.5), 4.6, P.c, true, -1.0, true)
	prog.draw_circle(Vector2(x.call(courses.moi), 8.5), 10.0, Color.WHITE, true, -1.0, true); prog.draw_circle(Vector2(x.call(courses.moi), 8.5), 7.0, UI.ACCENT, true, -1.0, true)
func _vise() -> void: ## repère de la prochaine porte (mer et air)
	if courses.moi == null or courses.T.is_empty() or courses.T.g == "route" or not courses.etat in ["course", "feux"]: return
	var cam: Camera3D = get_viewport().get_camera_3d(); var p: Vector3 = courses.pt(courses.porte_suivante()) + Vector3.UP * (4.0 if courses.T.g == "mer" else 0.0); var z := cible.size; var c := z * 0.5; var e := c
	if cam.is_position_behind(p): var l := cam.global_transform.affine_inverse() * p; e = c + Vector2(l.x, -l.y + 0.01).normalized() * z.length()
	else: e = cam.unproject_position(p)
	var m := Vector2(90, 90); var hors := not Rect2(m, z - m * 2.0).has_point(e); if hors: var d := e - c; var k := minf((c.x - m.x) / maxf(absf(d.x), 0.1), (c.y - m.y) / maxf(absf(d.y), 0.1)); e = c + d * minf(k, 1.0)
	var t := 15.0; cible.draw_colored_polygon(PackedVector2Array([e + Vector2(0, -t), e + Vector2(t, 0), e + Vector2(0, t), e + Vector2(-t, 0)]), Color(1.0, 0.72, 0.22, 0.95)); cible.draw_polyline(PackedVector2Array([e + Vector2(0, -t - 5), e + Vector2(t + 5, 0), e + Vector2(0, t + 5), e + Vector2(-t - 5, 0), e + Vector2(0, -t - 5)]), Color(0, 0, 0, 0.45), 2.5, true); var s := "%d m" % int(cam.global_position.distance_to(p)); var f := UI.police(600); cible.draw_string_outline(f, e + Vector2(-40, 44), s, HORIZONTAL_ALIGNMENT_CENTER, 80, 19, 8, Color(0, 0, 0, 0.5)); cible.draw_string(f, e + Vector2(-40, 44), s, HORIZONTAL_ALIGNMENT_CENTER, 80, 19)
func resultats() -> void:
	_vide(); courses.jeu.hud.visible = false; var r: Dictionary = courses.resultat; var M: Courses.Pil = courses.moi; res = UI.plein(Control.new()); R.add_child(res); var omb := ColorRect.new(); UI.plein(omb); omb.color = Color(0, 0, 0, 0.18); omb.mouse_filter = Control.MOUSE_FILTER_IGNORE; res.add_child(omb); var p := UI.verre(34, 34, 28, Color(0.06, 0.07, 0.095, 0.74)); p.set_anchors_preset(Control.PRESET_CENTER_LEFT); p.grow_vertical = Control.GROW_DIRECTION_BOTH; p.offset_left = 64; p.custom_minimum_size.x = 640; res.add_child(p); var c := UI.colonne(8); p.add_child(c)
	var ti := UI.ligne(16); var g := UI.texte(rang(M.place), 72, 700, UI.OR if M.place == 1 else (Color(0.86, 0.89, 0.94) if M.place == 2 else (Color(0.86, 0.56, 0.34) if M.place == 3 else Color.WHITE))); ti.add_child(g); var tc := UI.colonne(0, [UI.texte(courses.C[courses.id].nom, 27, 700), UI.texte("%s · %s" % [Courses.NIV[courses.niv][0], UI.chrono(M.fin)], 20, 500, UI.GRIS)]); tc.alignment = BoxContainer.ALIGNMENT_CENTER; ti.add_child(tc); c.add_child(ti); c.add_child(UI.vide(0, 4))
	for P: Courses.Pil in courses.classement():
		var q := PanelContainer.new(); q.add_theme_stylebox_override("panel", UI.marges(UI.boite(Color(UI.ACCENT, 0.85) if P.joueur else Color(1, 1, 1, 0.055), 13), 16, 7)); q.mouse_filter = Control.MOUSE_FILTER_IGNORE; var a := UI.texte(str(P.place), 20, 700); a.custom_minimum_size.x = 26; var n := UI.texte(P.nom, 20, 600); n.custom_minimum_size.x = 120; var v := UI.texte(P.v.c.nom if is_instance_valid(P.v) else "", 18, 500, Color(1, 1, 1, 0.66)); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; var t := UI.texte(UI.chrono(courses.temps_final(P)), 19, 600); q.add_child(UI.ligne(12, [a, n, v, t])); c.add_child(q)
	c.add_child(UI.vide(0, 6)); var ga := UI.ligne(14, [_puce("credit", "+ " + UI.nombre(int(r.credits)), UI.VERT)]); if int(r.eclats) > 0: ga.add_child(_puce("eclat", "+ %d" % int(r.eclats), Color(0.5, 0.85, 1.0)))
	if r.record: ga.add_child(_puce("chrono", "Record", UI.OR))
	c.add_child(ga); c.add_child(UI.vide(0, 6)); var bt := UI.bouton("Continuer", "", func() -> void: courses.quitter(), "plein"); bt.size_flags_horizontal = Control.SIZE_EXPAND_FILL; var b2 := UI.bouton("Recommencer", "reset", func() -> void: courses.recommencer()); c.add_child(UI.ligne(12, [bt, b2])); UI.apparait(p, 0.0); bt.grab_focus()
func _puce(i: String, s: String, c: Color) -> Control: var q := PanelContainer.new(); q.add_theme_stylebox_override("panel", UI.marges(UI.boite(Color(1, 1, 1, 0.09), 16), 16, 8)); q.mouse_filter = Control.MOUSE_FILTER_IGNORE; q.add_child(UI.ligne(9, [UI.icone(i, 25, c), UI.texte(s, 21, 700)])); return q
