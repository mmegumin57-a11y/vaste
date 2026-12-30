class_name Chargement extends CanvasLayer
## Écran de chargement animé (PC) : photos du jeu qui glissent et se succèdent, compteur, barre penchée. main.gd le crée, menu.gd le referme.
const PH := ["lac", "ville", "neige", "desert"] # captures du jeu
var R: Control
var fond: Array[TextureRect] = []
var num: Label
var barre: Panel
var k := 0.0 # avancement demandé
var vu := 0.0 # avancement montré, qui rattrape l'autre en douceur
var t := 0.0
var i := 0
var fini := false
func _ready() -> void:
	layer = 40; process_mode = Node.PROCESS_MODE_ALWAYS; R = UI.plein(Control.new()); R.mouse_filter = Control.MOUSE_FILTER_IGNORE; R.clip_contents = true; add_child(R); var n := ColorRect.new(); n.color = UI.NOIR; UI.plein(n); R.add_child(n); i = randi() % PH.size()
	for q in 2: var f := TextureRect.new(); f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; f.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; UI.plein(f); R.add_child(f); fond.append(f)
	fond[0].texture = _img(i); fond[1].modulate.a = 0.0; R.add_child(UI.fondu_bord(true, 420.0, 0.85)); R.add_child(UI.fondu_bord(false, 300.0, 0.45))
	var l := UI.ombre(UI.texte("VASTE", 170, 850), 0.3, 20); R.add_child(l); UI.ancre(l, Control.PRESET_TOP_LEFT, 64, 34); num = UI.ombre(UI.texte("0", 190, 850), 0.3, 20); num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; R.add_child(num); UI.ancre(num, Control.PRESET_BOTTOM_RIGHT, -70, -26)
	var d := UI.ombre(UI.texte("La grille se prépare", 32, 700)); R.add_child(d); UI.ancre(d, Control.PRESET_BOTTOM_LEFT, 70, -62)
	var s := Panel.new(); s.add_theme_stylebox_override("panel", UI.boite(UI.NOIR, 99)); s.set_anchors_preset(Control.PRESET_BOTTOM_WIDE); s.offset_top = -30; R.add_child(s); barre = Panel.new(); barre.add_theme_stylebox_override("panel", UI.boite(UI.ACCENT, 4)); barre.anchor_bottom = 1.0; barre.offset_left = -20; s.add_child(barre)
func _img(q: int) -> Texture2D: return load("res://assets/ui/charge/%s.jpg" % PH[q % PH.size()])
func avance(v: float) -> void: k = maxf(k, v)
func _process(dt: float) -> void:
	dt = minf(dt, 0.05); t += dt; vu = move_toward(vu, k, dt * (0.35 + (k - vu) * 3.0)); num.text = str(int(vu * 100.0)); barre.anchor_right = vu; var c := fmod(t, 2.6) / 2.6
	for f in 2: var z := 1.05 + 0.03 * (t if f == 0 else c * 2.6); fond[f].pivot_offset = R.size * Vector2(0.65, 0.55); fond[f].scale = Vector2(z, z)
	if t > 2.6: t = 0.0; i += 1; fond[0].texture = _img(i) # la photo suivante est déjà affichée dessus : elle devient le fond
	fond[1].modulate.a = smoothstep(0.78, 1.0, c) if t > 0.0 else 0.0
	if c > 0.6 and fond[1].texture != _img(i + 1): fond[1].texture = _img(i + 1)
	fond[1].scale = Vector2(1.05, 1.05)
	if fini and vu > 0.995: fini = false; set_process(false); _sort()
func finir() -> void: k = 1.0; fini = true
func _sort() -> void: ## l'écran part de côté, comme un rideau penché
	var w := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN); w.tween_property(R, "position:x", -R.size.x * 1.15, 0.45); w.tween_callback(queue_free)
