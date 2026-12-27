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
func _ready() -> void:
	layer = 5; racine = UI.plein(Control.new()); racine.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(racine); var S := 24.0
	bas_g = Control.new(); bas_g.mouse_filter = Control.MOUSE_FILTER_IGNORE; bas_g.set_anchors_preset(Control.PRESET_BOTTOM_LEFT); bas_g.offset_left = S; bas_g.offset_top = -S - 208; bas_g.offset_right = 700; bas_g.offset_bottom = -S; racine.add_child(bas_g)
	mini = CarteVue.new(); mini.jeu = jeu; mini.position = Vector2.ZERO; mini.size = Vector2(208, 208); bas_g.add_child(mini)
	lieu = UI.ombre(UI.texte("", 34, 700)); lieu.position = Vector2(226, 122); bas_g.add_child(lieu); rue = UI.ombre(UI.texte("", 20, 500, Color(1, 1, 1, 0.82))); rue.position = Vector2(227, 166); bas_g.add_child(rue)
	bloc_v = Control.new(); bloc_v.mouse_filter = Control.MOUSE_FILTER_IGNORE; bloc_v.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT); bloc_v.offset_left = -330; bloc_v.offset_top = -S - 150; bloc_v.offset_right = -S - 6; bloc_v.offset_bottom = -S; racine.add_child(bloc_v)
	vit = UI.ombre(UI.texte("0", 96, 700), 0.45, 12); vit.set_anchors_preset(Control.PRESET_FULL_RECT); vit.offset_right = -76; vit.offset_bottom = -22; vit.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; vit.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM; bloc_v.add_child(vit)
	unite = UI.ombre(UI.texte("km/h", 21, 600, Color(1, 1, 1, 0.80))); unite.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT); unite.offset_left = -66; unite.offset_top = -74; unite.offset_right = 0; unite.offset_bottom = -44; bloc_v.add_child(unite); rap = UI.ombre(UI.texte("1", 34, 700)); rap.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT); rap.offset_left = -66; rap.offset_top = -118; rap.offset_right = 0; rap.offset_bottom = -74; bloc_v.add_child(rap)
	nitro = Panel.new(); nitro.add_theme_stylebox_override("panel", UI.boite(Color(0, 0, 0, 0.35), 4)); nitro.set_anchors_preset(Control.PRESET_BOTTOM_WIDE); nitro.offset_top = -9; nitro.offset_left = 74; nitro.mouse_filter = Control.MOUSE_FILTER_IGNORE; bloc_v.add_child(nitro); nj = Panel.new(); nj.add_theme_stylebox_override("panel", UI.boite(Color(0.30, 0.72, 1.0), 4)); nj.anchor_bottom = 1.0; nj.mouse_filter = Control.MOUSE_FILTER_IGNORE; nitro.add_child(nj)
	aide = UI.verre(24, 14, 9); aide.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); aide.grow_horizontal = Control.GROW_DIRECTION_BOTH; aide.grow_vertical = Control.GROW_DIRECTION_BEGIN; aide.offset_bottom = -44; aide.offset_top = -44; aide.mouse_filter = Control.MOUSE_FILTER_IGNORE; var kb := PanelContainer.new(); kb.add_theme_stylebox_override("panel", UI.marges(UI.boite(UI.BLANC, 9), 12, 3)); aide_k = UI.texte("E", 20, 700, UI.NOIR); kb.add_child(aide_k); aide_t = UI.texte("", 21, 600); aide.add_child(UI.ligne(12, [kb, aide_t, UI.vide(4)])); aide.visible = false; racine.add_child(aide)
	pile = UI.colonne(10); pile.set_anchors_preset(Control.PRESET_CENTER_TOP); pile.grow_horizontal = Control.GROW_DIRECTION_BOTH; pile.offset_top = 22; pile.alignment = BoxContainer.ALIGNMENT_BEGIN; racine.add_child(pile)
	var h := UI.verre(20, 16, 7); h.set_anchors_preset(Control.PRESET_TOP_RIGHT); h.grow_horizontal = Control.GROW_DIRECTION_BEGIN; h.offset_right = -S; h.offset_left = -S; h.offset_top = 20; h.mouse_filter = Control.MOUSE_FILTER_IGNORE; heure = UI.texte("10:00", 20, 600); meteo_i = UI.icone("soleil", 24, UI.OR); argent = UI.texte("0", 20, 600); ecl = UI.texte("0", 20, 600); h.add_child(UI.ligne(9, [UI.icone("credit", 22, UI.VERT), argent, UI.vide(4), UI.icone("eclat", 22, Color(0.5, 0.85, 1.0)), ecl, UI.vide(8), meteo_i, heure])); racine.add_child(h); pill = h
	sous = UI.ombre(UI.texte("", 26, 600), 0.6, 10); sous.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); sous.grow_horizontal = Control.GROW_DIRECTION_BOTH; sous.offset_top = -150; sous.offset_bottom = -110; sous.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; racine.add_child(sous)
	voile = ColorRect.new(); voile.color = Color(0, 0, 0, 0); voile.mouse_filter = Control.MOUSE_FILTER_IGNORE; UI.plein(voile); add_child(voile); if Cmd.tactile: _tel()
func _tel() -> void: ## disposition téléphone : carte en haut à gauche, vitesse au centre, le bas des côtés reste aux pouces
	bas_g.set_anchors_preset(Control.PRESET_TOP_LEFT); bas_g.offset_left = 44; bas_g.offset_top = 14; bas_g.offset_right = 600; bas_g.offset_bottom = 170; mini.size = Vector2(144, 144); lieu.position = Vector2(160, 6); lieu.label_settings.font_size = 24; rue.position = Vector2(161, 38); rue.label_settings.font_size = 16
	bloc_v.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); bloc_v.offset_left = -170; bloc_v.offset_right = 130; bloc_v.offset_top = -118; bloc_v.offset_bottom = -14; vit.label_settings.font_size = 62; vit.offset_bottom = -12; unite.label_settings.font_size = 16; unite.offset_top = -48; unite.offset_bottom = -20; rap.label_settings.font_size = 24; rap.offset_top = -80; rap.offset_bottom = -46; nitro.offset_left = 130; nitro.offset_top = -7
	pill.pivot_offset = Vector2(pill.size.x, 0); pill.scale = Vector2.ONE * 0.86; pill.offset_right = -120; pill.offset_left = -120; pill.offset_top = 22; aide.offset_bottom = -128; aide.offset_top = -128; aide_k.get_parent().visible = false; sous.offset_top = -190; sous.offset_bottom = -160
func course(o: bool) -> void: pill.visible = not o; lieu.visible = not o; rue.visible = not o; aide.visible = false; t_course = o ## affichage allégé en course
var t_course := false
var t_sobre := false
func sobre(o: bool) -> void: t_sobre = o; bas_g.visible = not o; bloc_v.visible = not o; pile.visible = not o ## présentation : plus rien à l'écran que l'image
func fondu(a: float, dt := 0.25) -> void: var w := create_tween(); w.tween_property(voile, "color:a", a, dt); await w.finished
func annonce(titre: String, detail := "", ico := "info", c := UI.BLEU, dur := 3.6) -> void: ## bannière en haut de l'écran
	while pile.get_child_count() > 2: var o := pile.get_child(0); pile.remove_child(o); o.queue_free()
	var p := UI.verre(26, 16, 11); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; var r := PanelContainer.new(); r.add_theme_stylebox_override("panel", UI.marges(UI.boite(c, 11), 8, 8)); r.add_child(UI.icone(ico, 26)); r.size_flags_vertical = Control.SIZE_SHRINK_CENTER; var col := UI.colonne(0, [UI.texte(titre, 21, 700)]); col.alignment = BoxContainer.ALIGNMENT_CENTER; if detail != "": col.add_child(UI.texte(detail, 17, 500, UI.GRIS))
	p.add_child(UI.ligne(14, [r, col, UI.vide(6)])); pile.add_child(p); p.modulate.a = 0.0; var w := p.create_tween(); w.tween_property(p, "modulate:a", 1.0, 0.25); w.tween_interval(dur); w.tween_property(p, "modulate:a", 0.0, 0.4); w.tween_callback(p.queue_free)
func proposer(k: String, s: String) -> void:
	if s == "": aide.visible = false; return
	aide.visible = not t_course; if Cmd.tactile and jeu.tactile: jeu.tactile.k_aide = k
	if aide_t.text != s or aide_k.text != k: aide_t.text = s; aide_k.text = k; aide.reset_size()
func maj(dt: float) -> void:
	var v: Vehicule = jeu.veh; t += dt; bloc_v.visible = v != null and not t_sobre
	if v:
		var k := absf(v.vit) if v.genre != "avion" else v.linear_velocity.length(); var mph: bool = Sauve.d.reglages.unite == "mph"; vit.text = str(int(k * (2.2369 if mph else 3.6) + 0.4)); unite.text = "mph" if mph else "km/h"; rap.text = "R" if v.vit < -0.8 else (str(v.rapport) if v.ratios.size() > 1 else ("%d m" % int(v.global_position.y - maxf(World.height(v.global_position.x, v.global_position.z), World.water_y(v.global_position.x, v.global_position.z))) if v.genre in ["avion", "helico"] or v.en_vol else "D")); rap.add_theme_font_size_override("font_size", 34 if rap.text.length() < 3 else 21); nj.anchor_right = v.nitro; nj.modulate = Color(1.6, 1.3, 0.8) if v.pousse else Color.WHITE
	var p: Vector3 = jeu.pos(); mini.centre = Vector2(p.x, p.z); var s: float = v.linear_velocity.length() if v else 0.0; mini.ech = lerpf(mini.ech, 380.0 + minf(s, 90.0) * 9.0, 1.0 - exp(-dt * 1.5)); mini.angle = lerp_angle(mini.angle, -jeu.cap_cam(), 1.0 - exp(-dt * 8.0)); mini.rafraichir()
	if fmod(t, 0.3) < dt:
		var at: Atmos = jeu.main.atmos; heure.text = "%02d:%02d" % [int(at.tod), int(fmod(at.tod, 1.0) * 60.0)]; argent.text = UI.nombre(Sauve.d.credits); ecl.text = UI.nombre(Sauve.d.eclats); var n: String = jeu.temps_icone(); if n != str(meteo_i.get_meta("n", "")): meteo_i.set_meta("n", n); meteo_i.texture = UI.region(n); meteo_i.modulate = {"soleil": UI.OR, "lune": Color(0.80, 0.86, 1.0)}.get(n, Color(0.86, 0.91, 1.0))
		var L: Array = Lieux.ou(p); if L[0] != dl: dl = L[0]; lieu.text = dl; UI.apparait(lieu, 0.0)
		rue.text = L[1]
