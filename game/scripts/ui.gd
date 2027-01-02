class_name UI
## Boîte à outils d'interface, style « Grand prix » choisi par Livio : plaques penchées noires, blanches et rouges, lettres épaisses et inclinées, aucun arrondi.
const BLANC := Color(1, 1, 1); const GRIS := Color(0.93, 0.94, 0.97, 0.74); const BLEU := Color(0.04, 0.52, 1.0); const VERT := Color(0.19, 0.82, 0.35); const ORANGE := Color(1.0, 0.62, 0.04); const OR := Color(1.0, 0.80, 0.30); const VIOLET := Color(0.75, 0.42, 1.0); const ROUGE := Color(1.0, 0.27, 0.23); const NOIR := Color(0.065, 0.065, 0.07); const ACCENT := Color(0.91, 0.20, 0.06); const GRISP := Color(0.20, 0.21, 0.235) ## rouge des plaques, gris des plaques au repos
const PENTE := 0.2 ## inclinaison des plaques, la même que celle des lettres
const RARE := {3: Color(0.36, 0.66, 1.0), 4: Color(0.74, 0.46, 1.0), 5: Color(1.0, 0.78, 0.30)}
const TEINTE := {"credit": Color(0.19, 0.82, 0.35), "eclat": Color(0.60, 0.82, 1.0)} # monnaies : même couleur partout
static var ic: Texture2D
static var ix := {}
static var pol := {}
static var mv: ShaderMaterial
static func police(w := 500) -> Font:
	if pol.has(w): return pol[w]
	var f := FontVariation.new(); f.base_font = load("res://assets/fonts/ArchivoItalic.woff2"); var se: Array[Font] = [load("res://assets/fonts/Inter.woff2")]; f.fallbacks = se; f.variation_opentype = {"wght": clampi(w + (150 if w >= 600 else 80), 100, 900)}; f.opentype_features = {"tnum": 1}; pol[w] = f; return f
static func texte(t: String, s := 22, w := 500, c := BLANC) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_override("font", police(w)); l.add_theme_font_size_override("font_size", s); l.add_theme_color_override("font_color", c); l.mouse_filter = Control.MOUSE_FILTER_IGNORE; return l
static func ombre(l: Label, a := 0.55, r := 8) -> Label: ## ombre douce : quatre halos superposés, un seul sur téléphone (chaque halo est un dessin de plus)
	var s := LabelSettings.new(); s.font = l.get_theme_font("font"); s.font_size = l.get_theme_font_size("font_size"); var c := l.get_theme_color("font_color"); var g := lerpf(0.62, 1.0, c.a); s.font_color = Color(c.r * g, c.g * g, c.b * g); # opaque : l'ombre ne doit pas transparaître
	var e := minf(float(r), maxf(s.font_size * 0.34, 5.0)); s.stacked_shadow_count = 4
	for i in 4: s.set_stacked_shadow_offset(i, Vector2(0, 1)); s.set_stacked_shadow_color(i, Color(0, 0, 0, a * 0.24)); s.set_stacked_shadow_outline_size(i, int(e * (i + 1) * 0.55))
	if not World.hq: s.stacked_shadow_count = 1; s.set_stacked_shadow_color(0, Color(0, 0, 0, a * 0.55)); s.set_stacked_shadow_outline_size(0, int(e * 1.0))
	l.label_settings = s; return l
static func couleur(l: Label, c: Color) -> void: ## change la couleur d'un texte, ombré ou non
	if l.label_settings: l.label_settings.font_color = c
	else: l.add_theme_color_override("font_color", c)
static func region(n: String) -> AtlasTexture:
	if ic == null: ic = load("res://assets/ui/icones.png"); ix = JSON.parse_string(FileAccess.get_file_as_string("res://assets/ui/icones.json"))
	var a := AtlasTexture.new(); a.atlas = ic; var p: Array = ix.i[n]; a.region = Rect2(p[0], p[1], ix.t, ix.t); return a
static func icone(n: String, t := 28.0, c := BLANC) -> TextureRect:
	var r := TextureRect.new(); r.texture = region(n); r.custom_minimum_size = Vector2(t, t); r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; r.modulate = c; r.mouse_filter = Control.MOUSE_FILTER_IGNORE; r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; r.size_flags_vertical = Control.SIZE_SHRINK_CENTER; r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; return r
static func boite(c: Color, r := 22.0, bord := 0.0, cb := Color(1, 1, 1, 0.14)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = c; s.anti_aliasing_size = 1.0; if r <= 16.0: s.skew.x = PENTE # les petites pièces sont penchées, les grands panneaux restent droits
	if bord > 0.0: s.set_border_width_all(int(bord)); s.border_color = cb; s.border_blend = false
	return s
static func marges(s: StyleBox, x: float, y: float) -> StyleBox: s.content_margin_left = x; s.content_margin_right = x; s.content_margin_top = y; s.content_margin_bottom = y; return s
static func flou() -> ShaderMaterial:
	if mv == null: mv = ShaderMaterial.new(); mv.shader = load("res://shaders/verre_ui.gdshader")
	return mv
static func verre(r := 26.0, mx := 20.0, my := 16.0, c := Color(0.065, 0.065, 0.07, 0.80)) -> PanelContainer: ## panneau noir ; penché comme une plaque quand il est bas
	var p := PanelContainer.new(); var s := boite(c, 99.0); marges(s, mx + 2.0, my); p.resized.connect(func() -> void: s.skew.x = PENTE if p.size.y < 92.0 else 0.0); p.add_theme_stylebox_override("panel", s); p.mouse_filter = Control.MOUSE_FILTER_STOP; if World.hq: p.material = flou()
	elif c.v < 0.5: s.bg_color.a = lerpf(c.a, 1.0, 0.30) # téléphone : verre fumé, sans relire l'écran
	return p
static func vide(x := 0.0, y := 0.0) -> Control: var c := Control.new(); c.custom_minimum_size = Vector2(x, y); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; return c
static func pousse() -> Control: var c := vide(); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; c.size_flags_vertical = Control.SIZE_EXPAND_FILL; return c
static func ligne(e := 12, enfants: Array = []) -> HBoxContainer:
	var b := HBoxContainer.new(); b.add_theme_constant_override("separation", e); b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for n: Control in enfants: b.add_child(n)
	return b
static func colonne(e := 10, enfants: Array = []) -> VBoxContainer:
	var b := VBoxContainer.new(); b.add_theme_constant_override("separation", e); b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for n: Control in enfants: b.add_child(n)
	return b
static func plein(c: Control) -> Control: c.set_anchors_preset(Control.PRESET_FULL_RECT); return c
static func bouton(t: String, i := "", f := Callable(), genre := "verre", h := 58.0) -> Button: ## genre : plein (action principale), verre, nu, danger
	var b := Button.new(); b.focus_mode = Control.FOCUS_ALL; b.custom_minimum_size = Vector2(h, h); var c: Color = {"plein": ACCENT, "verre": Color(0.065, 0.065, 0.07, 0.86), "nu": Color(1, 1, 1, 0.0), "danger": Color(0.72, 0.08, 0.05), "nuit": Color(0.065, 0.065, 0.07, 0.86), "or": Color(1.0, 0.76, 0.16)}[genre]; var tc := NOIR if genre == "or" else BLANC
	for e: Array in [["normal", c], ["hover", BLANC], ["pressed", Color(0.82, 0.82, 0.84)], ["disabled", Color(c, c.a * 0.4)]]: b.add_theme_stylebox_override(e[0], marges(boite(e[1], 4.0), 24 if t != "" else 10, 6)) # au survol : plaque blanche, lettres noires
	var fo := boite(Color(0, 0, 0, 0), 4.0, 3.0, BLANC); fo.draw_center = false; fo.set_expand_margin_all(4.0); b.add_theme_stylebox_override("focus", fo); b.text = t; b.add_theme_font_override("font", police(700)); b.add_theme_font_size_override("font_size", int(h * 0.37)); for k: String in ["font_color", "font_focus_color", "icon_normal_color", "icon_focus_color"]: b.add_theme_color_override(k, tc)
	for k: String in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color", "icon_hover_color", "icon_pressed_color", "icon_hover_pressed_color"]: b.add_theme_color_override(k, NOIR)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.4)); if i != "": b.icon = region(i); b.expand_icon = true; b.add_theme_constant_override("icon_max_width", int(h * 0.50)); b.add_theme_constant_override("h_separation", 12); b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER if t == "" else HORIZONTAL_ALIGNMENT_LEFT; b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if i != "" and t != "": # icône et texte forment un groupe centré
		var w := police(700).get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(h * 0.37)).x + h * 0.50 + 12.0; b.custom_minimum_size.x = w + 52.0; b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.resized.connect(func() -> void: for k: String in ["normal", "hover", "pressed", "disabled"]: b.get_theme_stylebox(k).content_margin_left = maxf((b.size.x - w) * 0.5, 20.0))
	b.mouse_entered.connect(func() -> void: if not b.disabled: Sons.son("survol", 0.5))
	b.pressed.connect(func() -> void: Sons.clic()); if f.is_valid(): b.pressed.connect(f)
	b.button_down.connect(func() -> void: b.pivot_offset = b.size * 0.5; b.create_tween().tween_property(b, "scale", Vector2.ONE * 0.95, 0.07)); b.button_up.connect(func() -> void: b.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(b, "scale", Vector2.ONE, 0.22)); return b
static func etoiles(n: int, t := 20.0) -> HBoxContainer:
	var l := ligne(3)
	for i in n: l.add_child(icone("etoile", t, RARE[n]))
	return l
static func jauge(v: float, c := BLANC, l := 150.0, h := 7.0) -> Control: ## barre fine penchée
	var f := Panel.new(); f.custom_minimum_size = Vector2(l, h); f.add_theme_stylebox_override("panel", boite(Color(1, 1, 1, 0.16), h * 0.5)); f.mouse_filter = Control.MOUSE_FILTER_IGNORE; f.size_flags_vertical = Control.SIZE_SHRINK_CENTER; var g := Panel.new(); g.add_theme_stylebox_override("panel", boite(c, h * 0.5)); g.mouse_filter = Control.MOUSE_FILTER_IGNORE; g.anchor_right = clampf(v, 0.02, 1.0); g.anchor_bottom = 1.0; f.add_child(g); return f
static func nombre(n: int) -> String: # 12 345
	var s := str(absi(n)); var r := ""; while s.length() > 3: r = " " + s.right(3) + r; s = s.left(-3)
	return ("-" if n < 0 else "") + s + r
static func vitesse(kmh: float) -> String: ## vitesse dans l'unité choisie aux réglages
	var mph: bool = Sauve.d.reglages.unite == "mph"; return "%s %s" % [nombre(roundi(kmh * (0.621371 if mph else 1.0))), "mph" if mph else "km/h"]
static func chrono(t: float) -> String: return "%d:%05.2f" % [int(t) / 60, fmod(t, 60.0)]
static func apparait(c: Control, dy := 18.0, r := 0.0) -> void: ## entrée douce
	c.modulate.a = 0.0; var t := c.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT); t.tween_property(c, "modulate:a", 1.0, 0.28).set_delay(r); if dy != 0.0 and not c.get_parent() is Container: var y := c.position.y; c.position.y = y + dy; t.tween_property(c, "position:y", y, 0.34).set_delay(r)
# --- composants des menus ---
static func entree(t: String, f: Callable, h := 54.0) -> Button: ## ligne d'un grand menu : texte posé sur l'image, plaque blanche quand on la vise
	var b := Button.new(); b.text = t; b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.focus_mode = Control.FOCUS_ALL; b.custom_minimum_size = Vector2(0, h); b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; b.add_theme_font_override("font", police(700)); b.add_theme_font_size_override("font_size", int(h * 0.56))
	b.add_theme_stylebox_override("normal", marges(boite(Color(0, 0, 0, 0.0), 4.0), 20, 0)); for e: String in ["hover", "focus"]: b.add_theme_stylebox_override(e, marges(boite(BLANC, 4.0), 20, 0)); b.add_theme_stylebox_override("pressed", marges(boite(ACCENT, 4.0), 20, 0)); b.add_theme_stylebox_override("hover_pressed", marges(boite(ACCENT, 4.0), 20, 0))
	(b.get_theme_stylebox("focus") as StyleBoxFlat).draw_center = false; b.add_theme_color_override("font_color", BLANC); b.add_theme_color_override("font_pressed_color", BLANC); b.add_theme_color_override("font_hover_pressed_color", BLANC); b.add_theme_color_override("font_hover_color", NOIR); b.add_theme_color_override("font_focus_color", BLANC)
	b.focus_entered.connect(func() -> void: b.add_theme_stylebox_override("normal", b.get_theme_stylebox("hover")); b.add_theme_color_override("font_focus_color", NOIR)); b.focus_exited.connect(func() -> void: b.add_theme_stylebox_override("normal", marges(boite(Color(0, 0, 0, 0.0), 4.0), 20, 0)); b.add_theme_color_override("font_focus_color", BLANC)); b.mouse_entered.connect(b.grab_focus)
	b.pressed.connect(func() -> void: Sons.clic()); b.pressed.connect(f); return b
static func segments(noms: Array, i: int, f: Callable, h := 46.0, l := 0.0) -> PanelContainer: ## sélecteur segmenté
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", marges(boite(Color(0, 0, 0, 0.0), 99.0), 4, 4)); var L := ligne(4); p.add_child(L); var B: Array = []
	var peindre := func(k: int) -> void:
		for q in B.size(): var on := q == k; for e: String in ["normal", "hover", "pressed"]: (B[q] as Button).add_theme_stylebox_override(e, marges(boite(BLANC if on else (GRISP if e == "normal" else GRISP.lightened(0.16)), 4.0), 18 if h > 42.0 else 11, 2))
		for q in B.size(): var c := Color(0.06, 0.07, 0.09) if q == k else BLANC; for e: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: (B[q] as Button).add_theme_color_override(e, c)
	for q in noms.size():
		var b := Button.new(); b.text = noms[q]; b.focus_mode = Control.FOCUS_ALL; b.add_theme_stylebox_override("focus", StyleBoxEmpty.new()); b.custom_minimum_size = Vector2(l, h - 8); b.add_theme_font_override("font", police(700)); b.add_theme_font_size_override("font_size", int(h * 0.38)); L.add_child(b); B.append(b); b.pressed.connect(func() -> void: Sons.clic(); peindre.call(q); f.call(q))
	peindre.call(i); return p
static func bascule(o: bool, f: Callable) -> Button: ## interrupteur : plaque rouge « Oui », grise « Non »
	var b := Button.new(); b.toggle_mode = true; b.button_pressed = o; b.text = "Oui" if o else "Non"; b.focus_mode = Control.FOCUS_ALL; b.custom_minimum_size = Vector2(88, 42); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; b.add_theme_font_override("font", police(700)); b.add_theme_font_size_override("font_size", 18)
	for e: Array in [["normal", GRISP], ["hover", GRISP.lightened(0.16)], ["pressed", ACCENT], ["hover_pressed", ACCENT.lightened(0.12)]]: b.add_theme_stylebox_override(e[0], boite(e[1], 4.0))
	for k: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]: b.add_theme_color_override(k, BLANC)
	var fo := boite(Color(0, 0, 0, 0), 4.0, 2.0, BLANC); fo.draw_center = false; fo.set_expand_margin_all(3.0); b.add_theme_stylebox_override("focus", fo)
	b.toggled.connect(func(x: bool) -> void: Sons.clic(); b.text = "Oui" if x else "Non"; f.call(x)); return b
static func curseur(v: float, a: float, b: float, f: Callable, l := 260.0) -> HSlider:
	var s := HSlider.new(); s.min_value = a; s.max_value = b; s.step = (b - a) / 100.0; s.value = v; s.custom_minimum_size = Vector2(l, 40); s.size_flags_vertical = Control.SIZE_SHRINK_CENTER; var fo := boite(GRISP, 4); fo.content_margin_top = 9; fo.content_margin_bottom = 9; s.add_theme_stylebox_override("slider", fo); var pl := boite(ACCENT, 4); pl.content_margin_top = 9; pl.content_margin_bottom = 9
	for e: String in ["grabber_area", "grabber_area_highlight"]: s.add_theme_stylebox_override(e, pl)
	for e: String in ["grabber", "grabber_highlight", "grabber_disabled"]: s.add_theme_icon_override(e, _rond())
	s.value_changed.connect(f); return s
static var rd: Texture2D
static func _rond() -> Texture2D:
	if rd == null:
		var im := Image.create(22, 38, false, Image.FORMAT_RGBA8); for y in 38: for x in 22: im.set_pixel(x, y, Color(1, 1, 1, clampf(6.0 - absf(x - 10.5 - (18.5 - y) * PENTE), 0.0, 1.0))) # plaque blanche penchée
		rd = ImageTexture.create_from_image(im)
	return rd
static var vg: Texture2D
static var vj := {}
static func vignette(id: String, l := 176.0, c := BLANC) -> TextureRect: ## photo d'un véhicule
	if vg == null: vg = load("res://assets/ui/vignettes.png"); vj = JSON.parse_string(FileAccess.get_file_as_string("res://assets/ui/vignettes.json"))
	var t := TextureRect.new(); var a := AtlasTexture.new(); a.atlas = vg; var q: Array = vj.i[id]; a.region = Rect2(q[0], q[1], vj.w, vj.h); t.texture = a; t.custom_minimum_size = Vector2(l, l * vj.h / vj.w); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; t.modulate = c; t.mouse_filter = Control.MOUSE_FILTER_IGNORE; return t
static func defile(c: Control, horizontal := false) -> ScrollContainer: ## zone défilante, barre masquée
	var s := ScrollContainer.new(); s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER if horizontal else ScrollContainer.SCROLL_MODE_DISABLED; s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED if horizontal else ScrollContainer.SCROLL_MODE_SHOW_NEVER; s.follow_focus = true; s.add_child(c); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; return s
static func ancre(c: Control, p: Control.LayoutPreset, x := 0.0, y := 0.0) -> Control: ## ancre un panneau à un bord et le laisse grandir vers l'intérieur
	c.set_anchors_preset(p); var ax := c.anchor_left; var ay := c.anchor_top; c.grow_horizontal = Control.GROW_DIRECTION_END if ax == 0.0 else (Control.GROW_DIRECTION_BEGIN if ax == 1.0 else Control.GROW_DIRECTION_BOTH); c.grow_vertical = Control.GROW_DIRECTION_END if ay == 0.0 else (Control.GROW_DIRECTION_BEGIN if ay == 1.0 else Control.GROW_DIRECTION_BOTH); c.offset_left = x; c.offset_right = x; c.offset_top = y; c.offset_bottom = y; return c
static func fondu_bord(bas: bool, h: float, a := 0.55) -> TextureRect: ## dégradé sombre en haut ou en bas de l'écran, pour porter le texte
	var g := Gradient.new(); g.set_color(0, Color(0.01, 0.012, 0.02, 0.0 if bas else a)); g.set_color(1, Color(0.01, 0.012, 0.02, a if bas else 0.0)); g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC; var t := GradientTexture2D.new(); t.gradient = g; t.fill_from = Vector2(0, 0); t.fill_to = Vector2(0, 1); t.width = 4; t.height = 128
	var r := TextureRect.new(); r.texture = t; r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.stretch_mode = TextureRect.STRETCH_SCALE; r.mouse_filter = Control.MOUSE_FILTER_IGNORE; r.set_anchors_preset(Control.PRESET_BOTTOM_WIDE if bas else Control.PRESET_TOP_WIDE); r.offset_top = -h if bas else 0.0; r.offset_bottom = 0.0 if bas else h; return r
static func photo(chemin: String, t: Vector2, o := 1.0) -> TextureRect: ## image de lieu à coins arrondis
	var r := TextureRect.new(); r.texture = load(chemin); r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; r.mouse_filter = Control.MOUSE_FILTER_IGNORE; r.custom_minimum_size = t; var m := ShaderMaterial.new(); m.shader = load("res://shaders/photo.gdshader"); m.set_shader_parameter("ombre", o); r.material = m; r.resized.connect(func() -> void: m.set_shader_parameter("taille", r.size)); return r
static func long(t: String, s := 22, w := 500, c := BLANC) -> Label: ## texte à la ligne
	var l := texte(t, s, w, c); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; return l
static func coupe(l: Label) -> Label: l.clip_text = true; l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; return l
