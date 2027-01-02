class_name Hud extends CanvasLayer
## Affichage en jeu : mini-carte et lieu, vitesse, aide contextuelle, annonces, heure et météo.
var jeu: Node
var racine: Control
var mini: CarteVue
var lieu: Label
var rue: Label
var vit: Label
var unite: Label
var rap: Label
var nitro: Control
var nj: Panel
var bloc_v: Control
var aide: PanelContainer
var aide_t: Label
var aide_k: Label
var pile: VBoxContainer
var heure: Label
var meteo_i: TextureRect
var sous: Label
var argent: Label
var ecl: Label
var bas_g: Control
var t := 0.0
var dl := ""
var voile: ColorRect
var pill: Control
var guide: PanelContainer # prochain virage et distance restante
var g_fl: Control
var g_d: Label
var g_r: Label
var g_sens := 0
var g_ang := 0.0 # flèche libre : vers l'objectif, en vol ou sur l'eau
var tg := 0.0
var regime: Control
var rap_f: Control # plaque derrière le rapport
var kreg := 0.0
const CARTE := Vector2(350, 212) # petite carte ; le lieu et la rue s'écrivent dessous
var c0 := CARTE # taille de la petite carte sur cet écran
var zoom := 1.0 # réglage à la molette, par-dessus le zoom automatique
var grande := false
var tw_c: Tween
var g_dv := 1e9 # distance du prochain virage
static func _halo(p: Vector2, t: Vector2, a := 0.42) -> TextureRect: ## tache sombre très douce derrière un texte, pour le lire même sur la neige
	var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, 0.45, 1.0]); g.colors = PackedColorArray([Color(0, 0, 0, a), Color(0, 0, 0, a * 0.62), Color(0, 0, 0, 0)]); var x := GradientTexture2D.new(); x.gradient = g; x.width = 128; x.height = 128; x.fill = GradientTexture2D.FILL_RADIAL; x.fill_from = Vector2(0.5, 0.5); x.fill_to = Vector2(1.0, 0.5)
	var r := TextureRect.new(); r.texture = x; r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.stretch_mode = TextureRect.STRETCH_SCALE; r.position = p; r.size = t; r.mouse_filter = Control.MOUSE_FILTER_IGNORE; return r
var h_lieu: TextureRect
var h_vit: TextureRect
func _ready() -> void:
	layer = 5; racine = UI.plein(Control.new()); racine.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(racine); var S := 24.0
	bas_g = Control.new(); bas_g.mouse_filter = Control.MOUSE_FILTER_IGNORE; bas_g.set_anchors_preset(Control.PRESET_BOTTOM_LEFT); bas_g.offset_left = S; bas_g.offset_top = -S - CARTE.y - 56.0; bas_g.offset_right = 700; bas_g.offset_bottom = -S; racine.add_child(bas_g)
	mini = CarteVue.new(); mini.jeu = jeu; mini.position = Vector2.ZERO; mini.size = CARTE; h_lieu = _halo(Vector2(-60, CARTE.y - 34.0), Vector2(440, 130)); bas_g.add_child(h_lieu); bas_g.add_child(mini)
	lieu = UI.ombre(UI.texte("", 27, 700)); lieu.position = Vector2(8, CARTE.y - 7.0); bas_g.add_child(lieu); rue = UI.ombre(UI.texte("", 19, 500, Color(1, 1, 1, 0.86))); rue.position = Vector2(9, CARTE.y + 26.0); bas_g.add_child(rue)
	bloc_v = Control.new(); bloc_v.mouse_filter = Control.MOUSE_FILTER_IGNORE; bloc_v.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT); bloc_v.offset_left = -330; bloc_v.offset_top = -S - 150; bloc_v.offset_right = -S - 6; bloc_v.offset_bottom = -S; racine.add_child(bloc_v)
	h_vit = _halo(Vector2(-60, -40), Vector2(420, 240), 0.36); bloc_v.add_child(h_vit)
	vit = UI.ombre(UI.texte("0", 96, 700), 0.45, 12); vit.set_anchors_preset(Control.PRESET_FULL_RECT); vit.offset_right = -76; vit.offset_bottom = -30; vit.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; vit.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM; bloc_v.add_child(vit)
	unite = UI.ombre(UI.texte("km/h", 21, 600, Color(1, 1, 1, 0.80))); unite.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT); unite.offset_left = -66; unite.offset_top = -78; unite.offset_right = 0; unite.offset_bottom = -48; bloc_v.add_child(unite); rap = UI.ombre(UI.texte("1", 34, 700)); rap.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT); rap.offset_left = -66; rap.offset_top = -124; rap.offset_right = 0; rap.offset_bottom = -82; rap_f = Control.new(); rap_f.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT); rap_f.mouse_filter = Control.MOUSE_FILTER_IGNORE; rap_f.draw.connect(_rapport); bloc_v.add_child(rap_f); bloc_v.add_child(rap)
	nitro = Panel.new(); nitro.add_theme_stylebox_override("panel", UI.boite(Color(0, 0, 0, 0.35), 4)); nitro.set_anchors_preset(Control.PRESET_BOTTOM_WIDE); nitro.offset_top = -8; nitro.offset_left = 34; nitro.mouse_filter = Control.MOUSE_FILTER_IGNORE; bloc_v.add_child(nitro); nj = Panel.new(); nj.add_theme_stylebox_override("panel", UI.boite(Color(0.30, 0.72, 1.0), 4)); nj.anchor_bottom = 1.0; nj.mouse_filter = Control.MOUSE_FILTER_IGNORE; nitro.add_child(nj)
	jauge = UI.ligne(7, [UI.icone("pompe", 24), UI.ombre(UI.texte("", 21, 700))]); jauge.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT); jauge.grow_horizontal = Control.GROW_DIRECTION_BEGIN; jauge.offset_left = -66; jauge.offset_right = 0; jauge.offset_top = -152; jauge.offset_bottom = -122; jauge.visible = false; bloc_v.add_child(jauge)
	regime = Control.new(); regime.set_anchors_preset(Control.PRESET_BOTTOM_WIDE); regime.offset_top = -30; regime.offset_bottom = -14; regime.offset_left = 34; regime.mouse_filter = Control.MOUSE_FILTER_IGNORE; regime.draw.connect(_regime); bloc_v.add_child(regime)
	gaz_t = UI.ombre(UI.texte("GAZ", 17, 700)); gaz_t.set_anchors_preset(Control.PRESET_BOTTOM_LEFT); gaz_t.grow_horizontal = Control.GROW_DIRECTION_BEGIN; gaz_t.offset_left = 24; gaz_t.offset_right = 24; gaz_t.offset_top = -34; gaz_t.offset_bottom = -11; gaz_t.visible = false; bloc_v.add_child(gaz_t)
	guide = UI.verre(20, 14, 9); guide.position = Vector2(0, -74); guide.mouse_filter = Control.MOUSE_FILTER_IGNORE; g_fl = UI.vide(34, 38); g_fl.draw.connect(_fleche); g_d = UI.texte("", 23, 700); g_r = UI.texte("", 16, 500, Color(1, 1, 1, 0.75)); guide.add_child(UI.ligne(12, [g_fl, UI.colonne(-2, [g_d, g_r]), UI.vide(4)])); guide.visible = false; bas_g.add_child(guide)
	aide = PanelContainer.new(); aide.add_theme_stylebox_override("panel", StyleBoxEmpty.new()); aide.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT); aide.grow_horizontal = Control.GROW_DIRECTION_BEGIN; aide.grow_vertical = Control.GROW_DIRECTION_BEGIN; aide.offset_right = -40; aide.offset_left = -40; aide.offset_bottom = -40; aide.offset_top = -40; aide.mouse_filter = Control.MOUSE_FILTER_IGNORE; var kb := PanelContainer.new(); kb.add_theme_stylebox_override("panel", UI.marges(UI.boite(UI.ACCENT, 4), 24, 13)); aide_k = UI.texte("E", 31, 800); kb.add_child(aide_k); var kt := PanelContainer.new(); kt.add_theme_stylebox_override("panel", UI.marges(UI.boite(UI.BLANC, 4), 26, 15)); aide_t = UI.texte("", 26, 700, UI.NOIR); kt.add_child(aide_t); for q: Control in [kb, kt]: q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aide.add_child(UI.ligne(0, [kb, kt])); aide.visible = false; racine.add_child(aide)
	pile = UI.colonne(10); pile.set_anchors_preset(Control.PRESET_CENTER_TOP); pile.grow_horizontal = Control.GROW_DIRECTION_BOTH; pile.offset_top = 22; pile.alignment = BoxContainer.ALIGNMENT_BEGIN; racine.add_child(pile)
	var h := UI.verre(20, 16, 7); h.set_anchors_preset(Control.PRESET_TOP_RIGHT); h.grow_horizontal = Control.GROW_DIRECTION_BEGIN; h.offset_right = -S; h.offset_left = -S; h.offset_top = 20; h.mouse_filter = Control.MOUSE_FILTER_IGNORE; heure = UI.texte("10:00", 20, 600); meteo_i = UI.icone("soleil", 24, UI.OR); argent = UI.texte("0", 20, 600); ecl = UI.texte("0", 20, 600); h.add_child(UI.ligne(9, [UI.icone("credit", 22, UI.VERT), argent, UI.vide(4), UI.icone("eclat", 22, Color(0.5, 0.85, 1.0)), ecl, UI.vide(8), meteo_i, heure])); racine.add_child(h); pill = h
	sous = UI.ombre(UI.texte("", 26, 600), 0.6, 10); sous.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); sous.grow_horizontal = Control.GROW_DIRECTION_BOTH; sous.offset_top = -150; sous.offset_bottom = -110; sous.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; racine.add_child(sous)
	voile = ColorRect.new(); voile.color = Color(0, 0, 0, 0); voile.mouse_filter = Control.MOUSE_FILTER_IGNORE; UI.plein(voile); add_child(voile); if Cmd.tactile: _tel()
func _tel() -> void: ## disposition téléphone : carte en haut à gauche, vitesse au centre, le bas des côtés reste aux pouces
	bas_g.set_anchors_preset(Control.PRESET_TOP_LEFT); bas_g.offset_left = 44; bas_g.offset_top = 14; bas_g.offset_right = 600; bas_g.offset_bottom = 170; c0 = Vector2(232, 148); mini.size = c0; h_lieu.position = Vector2(170, -30); h_lieu.size = Vector2(330, 130); guide.position = Vector2(240, 72); lieu.position = Vector2(240, 8); lieu.label_settings.font_size = 24; rue.position = Vector2(241, 40); rue.label_settings.font_size = 16
	bloc_v.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); bloc_v.offset_left = -170; bloc_v.offset_right = 130; bloc_v.offset_top = -118; bloc_v.offset_bottom = -14; vit.label_settings.font_size = 62; vit.offset_bottom = -17; unite.label_settings.font_size = 16; unite.offset_top = -50; unite.offset_bottom = -24; rap.label_settings.font_size = 24; rap.offset_top = -82; rap.offset_bottom = -52; nitro.offset_left = 96; nitro.offset_top = -6; regime.offset_left = 96; regime.offset_top = -21; regime.offset_bottom = -10; gaz_t.offset_left = 88; gaz_t.offset_right = 88; gaz_t.offset_top = -26; gaz_t.offset_bottom = -5; gaz_t.label_settings.font_size = 14; jauge.offset_top = -112; jauge.offset_bottom = -82; h_vit.position = Vector2(20, -30); h_vit.size = Vector2(330, 190)
	pill.pivot_offset = Vector2(pill.size.x, 0); pill.scale = Vector2.ONE * 0.86; pill.offset_right = -120; pill.offset_left = -120; pill.offset_top = 22; aide.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); aide.grow_horizontal = Control.GROW_DIRECTION_BOTH; aide.offset_left = 0; aide.offset_right = 0; aide.offset_bottom = -128; aide.offset_top = -128; aide_t.add_theme_font_size_override("font_size", 20); aide_k.get_parent().visible = false; sous.offset_top = -190; sous.offset_bottom = -160
func course(o: bool) -> void: pill.visible = not o; lieu.visible = not o; rue.visible = not o; h_lieu.visible = not o; guide.visible = false; aide.visible = false; t_course = o; if o: agrandir(false) ## affichage allégé en course
var t_course := false
var jauge: Control # carburant, montré seulement quand il baisse
var t_sobre := false
func sobre(o: bool) -> void: t_sobre = o; bas_g.visible = not o; bloc_v.visible = not o; pile.visible = not o ## présentation : plus rien à l'écran que l'image
func fondu(a: float, dt := 0.25) -> void: var w := create_tween(); w.tween_property(voile, "color:a", a, dt); await w.finished
func annonce(titre: String, detail := "", ico := "info", c := UI.ACCENT, dur := 3.6) -> void: ## bannière en haut de l'écran
	while pile.get_child_count() > (1 if Cmd.tactile else 2): var o := pile.get_child(0); pile.remove_child(o); o.queue_free()
	var p := UI.verre(26, 16, 11); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; var r := PanelContainer.new(); r.add_theme_stylebox_override("panel", UI.marges(UI.boite(c, 11), 8, 8)); r.add_child(UI.icone(ico, 26)); r.size_flags_vertical = Control.SIZE_SHRINK_CENTER; var col := UI.colonne(0, [UI.texte(titre, 21, 700)]); col.alignment = BoxContainer.ALIGNMENT_CENTER; if detail != "": col.add_child(UI.texte(detail, 17, 500, UI.GRIS))
	if Cmd.tactile: # téléphone : le texte passe à la ligne pour tenir entre la mini-carte et les boutons
		for t: Label in col.get_children(): if t.get_minimum_size().x > 366.0: t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; t.custom_minimum_size.x = 366.0
	p.add_child(UI.ligne(14, [r, col, UI.vide(6)])); pile.add_child(p); p.modulate.a = 0.0; var w := p.create_tween(); w.tween_property(p, "modulate:a", 1.0, 0.25); w.tween_interval(dur); w.tween_property(p, "modulate:a", 0.0, 0.4); w.tween_callback(p.queue_free); _ecarter()
func _ecarter() -> void: ## la bannière passe sous le compteur de crédits quand les deux se toucheraient (petits écrans)
	await get_tree().process_frame; var l := 0.0; for c: Control in pile.get_children(): l = maxf(l, c.get_combined_minimum_size().x)
	var g := pill.get_global_rect(); pile.offset_top = 22.0 if not pill.is_visible_in_tree() or racine.size.x * 0.5 + l * 0.5 + 14.0 < g.position.x else g.end.y + 10.0
	if Cmd.tactile and lieu.visible: pile.offset_top = maxf(pile.offset_top, 84.0) # sous le nom du lieu
func proposer(k: String, s: String) -> void:
	if s == "": aide.visible = false; return
	var neuf := not aide.visible; if not Cmd.tactile: var y := -214.0 if bloc_v.visible else -40.0; aide.offset_bottom = y; aide.offset_top = y # au-dessus du compteur quand on conduit
	aide.visible = not t_course; if Cmd.tactile and jeu.tactile: jeu.tactile.k_aide = k
	if aide_t.text != s or aide_k.text != k: aide_t.text = s; aide_k.text = k; aide.reset_size(); neuf = true
	if neuf and aide.visible: aide.modulate.a = 0.0; aide.pivot_offset = Vector2(aide.size.x, aide.size.y * 0.5); aide.scale = Vector2(0.86, 1.0); var w := aide.create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); w.tween_property(aide, "scale", Vector2.ONE, 0.20); w.tween_property(aide, "modulate:a", 1.0, 0.12)
var gaz_t: Label # avion : la barre montre les gaz, qui restent où on les a mis
const CRANS := 18
static func _plaque(n: Control, x: float, l: float, h: float, c: Color) -> void: var d := h * UI.PENTE; n.draw_colored_polygon(PackedVector2Array([Vector2(x + d, 0), Vector2(x + l + d, 0), Vector2(x + l, h), Vector2(x, h)]), c)
func _regime() -> void: ## compte-tours : des crans blancs, les derniers rouges ; tout clignote quand il faut changer de rapport
	var z := regime.size; var h := z.y; var pas := (z.x - h * UI.PENTE) / CRANS; var sec := kreg > 0.955 and not gaz_t.visible and fmod(t, 0.14) < 0.07
	_plaque(regime, -6.0, z.x - h * UI.PENTE + 10.0, h, Color(0, 0, 0, 0.42))
	for i in CRANS:
		var k := (i + 0.5) / CRANS; var al := kreg >= k; var ro := k > 0.80 and not gaz_t.visible
		_plaque(regime, i * pas, pas - 3.0, h, (Color(1, 1, 1) if sec else (Color(1.0, 0.20, 0.10) if ro else Color(1, 1, 1))) if al else (Color(1.0, 0.25, 0.15, 0.30) if ro else Color(1, 1, 1, 0.16)))
func _rapport() -> void: ## le rapport engagé, noir sur plaque blanche ; rouge au moment de monter
	if rap.text.length() < 3 and rap.text != "": var z := rap.size; rap_f.draw_set_transform(Vector2(-3, 0)); _plaque(rap_f, 0.0, z.x * 0.80, z.y, UI.ACCENT if kreg > 0.93 and regime.visible else Color(1, 1, 1, 0.95))
func _fleche() -> void:
	var c := g_fl.size * 0.5; g_fl.draw_set_transform(c, g_ang); c = Vector2.ZERO; var P := PackedVector2Array([Vector2(0, 14), Vector2(0, -14)]) if g_sens == 0 else PackedVector2Array([Vector2(-7, 15), Vector2(-7, -1), Vector2(-5, -6), Vector2(0, -8), Vector2(11, -8)])
	if absi(g_sens) == 2: P = PackedVector2Array([Vector2(-8, 15), Vector2(-8, -6), Vector2(-5, -12), Vector2(1, -14), Vector2(7, -12), Vector2(10, -6), Vector2(10, 6)])
	var b := P[-1]; var d := (b - P[-2]).normalized(); if absi(g_sens) == 2: d = Vector2(0, 1)
	var m := -1.0 if g_sens < 0 else 1.0; var Q := PackedVector2Array(); for q in P: Q.append(c + Vector2(q.x * m, q.y))
	var n := d.orthogonal(); g_fl.draw_polyline(Q, Color.WHITE, 5.0, true); var T := PackedVector2Array(); for q: Vector2 in [b + d * 9.0, b + n * 9.0 - d * 3.0, b - n * 9.0 - d * 3.0]: T.append(c + Vector2(q.x * m, q.y))
	g_fl.draw_colored_polygon(T, Color.WHITE)
static func dist(m: float) -> String: return "%s km" % ("%.1f" % (m / 1000.0)).replace(".", ",") if m >= 950.0 else "%d m" % (int(m / 50.0 + 0.5) * 50 if m > 200.0 else maxi(int(m / 10.0 + 0.5) * 10, 10))
func _guide(p: Vector3) -> void: ## prochain changement de direction sur l'itinéraire
	var v: Vehicule = jeu.veh; var direct := v != null and (v.en_vol or not v.genre in ["voiture", "quad", "moto"]); var G: PackedVector3Array = jeu.gps; var ok: bool = jeu.but != Vector3.INF and (direct or G.size() > 1) and not t_course; guide.visible = ok; if not ok: g_dv = 1e9; return
	if direct: # pas de route à suivre : cap direct
		var o := Vector2(jeu.but.x - p.x, jeu.but.z - p.z); var c: float = jeu.cap(); g_sens = 0; g_ang = Vector2(-sin(c), -cos(c)).angle_to(o); g_d.text = dist(o.length()); g_r.text = "En ligne droite"; g_fl.queue_redraw(); guide.reset_size(); return
	if g_ang != 0.0: g_ang = 0.0; g_fl.queue_redraw()
	var k := 0; var dm := 1e18
	for i in mini(G.size(), 60): var e := Vector2(G[i].x - p.x, G[i].z - p.z).length_squared(); if e < dm: dm = e; k = i
	var S := PackedVector2Array([Vector2(p.x, p.z)]); for i in range(k + 1, G.size()): S.append(Vector2(G[i].x, G[i].z))
	S.append(Vector2(jeu.but.x, jeu.but.z)); var tot := 0.0; g_dv = 1e9; for i in S.size() - 1: tot += S[i].distance_to(S[i + 1])
	var Q := PackedVector2Array(); var r := 0.0 # points tous les 8 m sur 1,6 km
	for i in S.size() - 1:
		var l := S[i].distance_to(S[i + 1]); while r < l and Q.size() < 200: Q.append(S[i].lerp(S[i + 1], r / l)); r += 8.0
		r -= l; if Q.size() >= 200: break
	var sens := 0; var dv := 0.0; var a0: float = jeu.cap() if v else jeu.cap_cam(); var f := Vector2(-sin(a0), -cos(a0))
	if Q.size() > 4 and f.angle_to(Q[3] - Q[0]) != 0.0 and absf(f.angle_to(Q[3] - Q[0])) > 2.3: sens = 2
	else:
		for i in range(3, Q.size() - 3): # un virage net en moins de 48 m : un croisement, pas une courbe
			var an := (Q[i] - Q[i - 3]).angle_to(Q[i + 3] - Q[i]); if absf(an) > 0.80: sens = 1 if an > 0.0 else -1; dv = i * 8.0; g_dv = dv; break
	if sens != g_sens: g_sens = sens; g_fl.queue_redraw()
	g_d.text = "Demi-tour" if absi(sens) == 2 else (dist(dv) if sens != 0 else "Tout droit"); g_r.text = "Arrivée à " + dist(tot); guide.reset_size()
# --- score de dérapage : angle × vitesse, multiplié à chaque changement de côté ; un choc fait tout perdre
var d_pts := 0.0; var d_mult := 1; var d_cote := 0.0; var d_fin := 0.0; var d_bloc: VBoxContainer; var d_n: Label; var d_t: Label
func _derapage(v: Vehicule, dt: float) -> void:
	if v == null or not v.genre in ["voiture", "quad"] or v.en_vol: _d_vide(); return
	if d_bloc == null:
		d_n = UI.ombre(UI.texte("", 44, 800), 0.5, 12); d_t = UI.ombre(UI.texte("", 19, 600, Color(1, 1, 1, 0.85))); for l: Label in [d_n, d_t]: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		d_bloc = UI.colonne(-4, [d_t, d_n]); d_bloc.set_anchors_preset(Control.PRESET_CENTER_TOP); d_bloc.grow_horizontal = Control.GROW_DIRECTION_BOTH; d_bloc.offset_top = 104; d_bloc.modulate.a = 0.0; racine.add_child(d_bloc)
	var ad := absf(v.derive); var on := ad > 0.17 and ad < 1.6 and v.vit > 8.0 and v.au_sol > 1 and (v.derape > 0.25 or v.glisse > 0.5) and v.sonne <= 0.0
	if v.sonne > 0.0: # vrai choc : le dérapage en cours est perdu
		if d_pts > 60.0: d_t.text = "Dérapage perdu"; d_n.modulate = Color(1, 0.45, 0.4); d_pts = 0.0; d_fin = 9.0
	if on:
		if d_fin >= 9.0: d_pts = 0.0; d_mult = 1; d_cote = 0.0; d_n.modulate = Color.WHITE
		d_fin = 0.0; var s := signf(v.derive); if s != d_cote and ad > 0.24: if d_cote != 0.0: d_mult = mini(d_mult + 1, 5)
		if ad > 0.24: d_cote = s
		d_pts += dt * ad * v.vit * 22.0 * d_mult
	elif d_pts > 0.0 and d_fin < 9.0:
		d_fin += dt; if d_fin > 1.3: # validé
			var n := int(d_pts); d_fin = 9.0
			if n >= 150 and not jeu.piste.actif: var g := mini(n / 40, 250); Sauve.gagner(g); d_t.text = "Dérapage  +%d crédits" % g; var re := n > int(Sauve.d.stats.derapage); if re: Sauve.d.stats.derapage = n; d_t.text = "Record  +%d crédits" % g
			d_pts = 0.0; d_mult = 1; d_cote = 0.0
	if d_pts > 60.0: d_n.text = UI.nombre(int(d_pts / 10.0) * 10); d_t.text = "Dérapage" + ("  ×%d" % d_mult if d_mult > 1 else "")
	d_bloc.modulate.a = move_toward(d_bloc.modulate.a, 1.0 if d_pts > 60.0 and not t_sobre else 0.0, dt * (5.0 if d_pts > 60.0 else 0.7))
func _d_vide() -> void: d_pts = 0.0; d_mult = 1; d_fin = 9.0; if d_bloc: d_bloc.modulate.a = 0.0
var im := 0
func maj(dt: float) -> void:
	var v: Vehicule = jeu.veh; t += dt; bloc_v.visible = v != null and not t_sobre; _derapage(v, dt)
	if v:
		var cour := rap.text.length() < 3 and rap.text != ""; UI.couleur(rap, UI.NOIR if cour and not (kreg > 0.93 and regime.visible) else Color.WHITE); rap.label_settings.stacked_shadow_count = 0 if cour else (4 if World.hq else 1); rap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if cour else HORIZONTAL_ALIGNMENT_LEFT; rap.offset_right = -14 if cour else 0; rap_f.position = rap.position; rap_f.queue_redraw()
		var k := absf(v.vit) if v.genre != "avion" else v.linear_velocity.length(); var mph: bool = Sauve.d.reglages.unite == "mph"; vit.text = str(int(k * (2.2369 if mph else 3.6) + 0.4)); unite.text = "mph" if mph else "km/h"; rap.text = "R" if v.vit < -0.8 else (str(v.rapport) if v.ratios.size() > 1 else ("%d m" % int(v.global_position.y - maxf(World.height(v.global_position.x, v.global_position.z), World.water_y(v.global_position.x, v.global_position.z))) if v.genre in ["avion", "helico", "jetpack", "soucoupe"] or v.en_vol else ("%d m" % int(v.global_position.y - 0.5) if v.genre == "sousmarin" and v.global_position.y < -2.0 else ("D" if v.genre != "marcheur" else "")))); rap.label_settings.font_size = (24 if Cmd.tactile else 34) if rap.text.length() < 3 else (15 if Cmd.tactile else 20); gaz_t.visible = v.genre == "avion"; kreg = lerpf(kreg, v.spool if gaz_t.visible else v.regime, 1.0 - exp(-dt * 18.0)); regime.visible = gaz_t.visible or v.ratios.size() > 1 and not v.en_vol; if regime.visible: regime.queue_redraw()
		jauge.visible = Entretien.roule(v) and not t_course and (v.ess < 0.25 or jeu.ent.tache == "plein")
		if jauge.visible: (jauge.get_child(1) as Label).text = "%d %%" % int(ceilf(v.ess * 100.0)); jauge.modulate = Color.WHITE if v.ess >= Entretien.RESERVE else Color(1.0, 0.62, 0.30)
		nitro.visible = v.a_nitro; nj.anchor_right = v.nitro; nj.modulate = Color(1.6, 1.3, 0.8) if v.pousse else Color.WHITE
	var da: bool = jeu.inter.actif; if bas_g.visible == da and not t_sobre: bas_g.visible = not da # pas de carte dans une salle
	if da:
		if fmod(t, 0.3) < dt: heure.text = "%02d:%02d" % [int(jeu.main.atmos.tod), int(fmod(jeu.main.atmos.tod, 1.0) * 60.0)]; argent.text = UI.nombre(Sauve.d.credits); ecl.text = UI.nombre(Sauve.d.eclats)
		return
	var p: Vector3 = jeu.pos(); var s: float = v.linear_velocity.length() if v else 0.0; var vol := v != null and (v.en_vol or v.genre in ["avion", "helico", "jetpack", "soucoupe"]); var ce := (380.0 if v else 260.0) + minf(s, 90.0) * (11.5 if not vol else 24.0); if g_dv < 260.0 and s > 4.0: ce *= lerpf(0.66, 1.0, clampf(g_dv / 260.0 * 1.4 - 0.4, 0.0, 1.0)) # large en ligne droite, serrée avant un virage
	if t_course and not vol: ce *= 0.62 # en course : assez près pour distinguer les adversaires
	mini.ech = lerpf(mini.ech, clampf(ce * zoom * lerpf(1.0, 1.75, mini.grande), 140.0, 9000.0), 1.0 - exp(-dt * (6.0 if t_mol > 0.0 else 1.6))); t_mol -= dt; mini.pente = lerpf(mini.pente, clampf(lerpf(0.97, 0.90, mini.grande) + minf(s, 40.0) * 0.0012, 0.0, 1.05), 1.0 - exp(-dt * 3.0)); mini.angle = lerp_angle(mini.angle, -jeu.cap_cam(), 1.0 - exp(-dt * 8.0)); mini.centre = Vector2(p.x, p.z) + Vector2(0, -0.17 * mini.ech).rotated(mini.angle); im += 1; if World.hq or im & 1: mini.rafraichir() # décalée vers l'avant : on voit mieux ce qui arrive
	tg -= dt; if tg < 0.0: tg = 0.3; _guide(p)
	if fmod(t, 0.3) < dt:
		var at: Atmos = jeu.main.atmos; heure.text = "%02d:%02d" % [int(at.tod), int(fmod(at.tod, 1.0) * 60.0)]; argent.text = Sauve.montant("credits"); ecl.text = Sauve.montant("eclats"); var n: String = jeu.temps_icone(); if n != str(meteo_i.get_meta("n", "")): meteo_i.set_meta("n", n); meteo_i.texture = UI.region(n); meteo_i.modulate = {"soleil": UI.OR, "lune": Color(0.80, 0.86, 1.0)}.get(n, Color(0.86, 0.91, 1.0))
		var L: Array = Lieux.ou(p); if L[0] != dl: dl = L[0]; lieu.text = dl; UI.apparait(lieu, 0.0)
		rue.text = L[1] if L[1] != L[0] else ""; var fo := World.water_y(p.x, p.z) - p.y; if at.under > 0.5 and fo > 2.5: rue.text = "%d m sous la surface" % int(fo + 0.5)
# --- zoom et taille de la mini-carte
var t_mol := 0.0
func agrandir(o: bool) -> void:
	if o == grande: return
	grande = o; var d := (c0 * (1.9 if World.hq else 1.75)).round() if o else c0; var de := mini.size; var bas := not Cmd.tactile; if tw_c: tw_c.kill()
	tw_c = create_tween(); tw_c.tween_method(func(k: float) -> void:
		mini.size = de.lerp(d, k); mini.grande = clampf((mini.size.x - c0.x) / (c0.x * 1.15), 0.0, 1.0); if bas: mini.position.y = c0.y - mini.size.y; guide.position.y = mini.position.y - 74.0, 0.0, 1.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
func carte() -> void: ## touche carte : petite, agrandie, plein écran
	if Cmd.tactile or grande or t_course: ouvrir_carte()
	else: agrandir(true)
func ouvrir_carte() -> void: jeu.menu.ouvrir("carte"); agrandir(false); zoom = 1.0
func molette(k: float) -> void: ## dézoomer assez loin agrandit la carte, puis l'ouvre en plein écran
	zoom = clampf(zoom * k, 0.45, 9.0); t_mol = 0.6
	if not grande and zoom > 2.4 and not t_course: agrandir(true); zoom = 1.6
	elif grande and zoom > 4.6: ouvrir_carte()
	elif grande and zoom < 0.62: agrandir(false); zoom = 0.8
	if t_course: zoom = minf(zoom, 3.0)
func _unhandled_input(e: InputEvent) -> void:
	if not visible or not bas_g.visible or get_tree().paused or jeu.menu.ouvert: return
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: molette(0.86 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.16)
	elif e is InputEventMagnifyGesture: molette(1.0 / e.factor)
