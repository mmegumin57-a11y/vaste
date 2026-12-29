class_name CarteVue extends Control
## Carte (petite ronde ou plein écran) : fond dessiné par shader, trajet, repères et véhicules.
var jeu: Node
var fond: ColorRect
var dessus: Control
var traits: Control # routes et trajet, coupés net au bord du cercle
var centre := Vector2.ZERO
var ech := 620.0
var angle := 0.0
var ronde := true
var mat: ShaderMaterial
func _init() -> void: mouse_filter = Control.MOUSE_FILTER_IGNORE
func _ready() -> void:
	mat = ShaderMaterial.new(); mat.shader = load("res://shaders/carte.gdshader"); fond = ColorRect.new(); fond.material = mat; fond.mouse_filter = Control.MOUSE_FILTER_IGNORE; UI.plein(fond); add_child(fond); traits = Control.new(); traits.mouse_filter = Control.MOUSE_FILTER_IGNORE; UI.plein(traits); add_child(traits); traits.draw.connect(_traits)
	if ronde: var mt := ShaderMaterial.new(); var sh := Shader.new(); sh.code = "shader_type canvas_item; uniform vec2 c; uniform float r = 100.0; varying vec2 v; void vertex() { v = VERTEX; } void fragment() { COLOR.a *= 1.0 - smoothstep(r - 1.0, r, distance(v, c)); }"; mt.shader = sh; traits.material = mt
	dessus = Control.new(); dessus.mouse_filter = Control.MOUSE_FILTER_IGNORE; UI.plein(dessus); add_child(dessus); dessus.draw.connect(_dessine); mat.set_shader_parameter("rond", 1.0 if ronde else 0.0)
func ecran(p: Vector2) -> Vector2: return ((p - centre).rotated(-angle) / ech) * size.y + size * 0.5
func monde(e: Vector2) -> Vector2: return centre + ((e - size * 0.5) / size.y * ech).rotated(angle)
func rafraichir() -> void:
	mat.set_shader_parameter("centre", centre); mat.set_shader_parameter("ech", ech); mat.set_shader_parameter("angle", angle); mat.set_shader_parameter("asp", size.x / maxf(size.y, 1.0)); traits.queue_redraw(); dessus.queue_redraw()
	if ronde and traits.material: traits.material.set_shader_parameter("c", size * 0.5); traits.material.set_shader_parameter("r", size.y * 0.5 - 1.5)
func _pion(n: String, p: Vector2, c: Color, t: float, bord := true) -> void:
	var e := ecran(p); var R := size.y * 0.5 - t * 0.6
	if ronde: var d := e - size * 0.5; if d.length() > R: if not bord: return
	if ronde: var d := e - size * 0.5; if d.length() > R: e = size * 0.5 + d.normalized() * R
	if not ronde and not Rect2(-40, -40, size.x + 80, size.y + 80).has_point(e): return
	dessus.draw_circle(e, t * 0.62, Color(0, 0, 0, 0.35), true, -1.0, true); dessus.draw_circle(e, t * 0.56, c, true, -1.0, true); dessus.draw_texture_rect(UI.region(n), Rect2(e - Vector2.ONE * t * 0.36, Vector2.ONE * t * 0.72), false)
func _traits() -> void:
	if jeu == null: return
	_ponts(); _rues(); var G: PackedVector3Array = jeu.gps
	if G.size() > 1:
		var L := PackedVector2Array(); var R := size.y * 0.5 + 60.0
		for i in G.size():
			var e := ecran(Vector2(G[i].x, G[i].z)); var hors := ronde and (e - size * 0.5).length() > R
			if not hors: L.append(e)
			elif L.size() > 1: _fil(L)
			else: L.clear()
		if L.size() > 1: _fil(L)
func _dessine() -> void:
	if jeu == null: return
	var t := clampf(size.y * 0.115, 20.0, 26.0) if ronde else 34.0; var vers: bool = jeu.but != Vector3.INF
	for r: Dictionary in jeu.reperes:
		if r.has("petit"): _pion(r.i, r.p, r.c, t * (0.8 if ronde else clampf(3400.0 / ech, 0.42, 0.8)), false); continue
		_pion(r.i, r.p, r.c, t, r.get("bord", false) and not vers and not (ronde and jeu.occupe)) # avec un objectif ou en course, plus rien d'autre au bord
	if ronde: _nord()
	if is_instance_valid(jeu.mien) and jeu.mien != jeu.veh: _pion("voiture", Vector2(jeu.mien.global_position.x, jeu.mien.global_position.z), UI.BLEU, t)
	if vers: _pion("epingle", Vector2(jeu.but.x, jeu.but.z), UI.VIOLET, t * 1.35)
	for o: Node3D in jeu.rivaux: if is_instance_valid(o): _rival(ecran(Vector2(o.global_position.x, o.global_position.z)), t)
	var p: Vector3 = jeu.pos(); var e := ecran(Vector2(p.x, p.z)); if ronde: t *= 1.15
	var a: float = jeu.cap() + angle; var F := func(q: Vector2, k: float) -> Vector2: return e + (q * k).rotated(-a)
	for z: Array in [[1.35, Color(0, 0, 0, 0.35)], [1.18, Color.WHITE], [0.86, UI.BLEU]]: var k: float = t * 0.42 * z[0]; dessus.draw_colored_polygon(PackedVector2Array([F.call(Vector2(0, -1.15), k), F.call(Vector2(0.80, 0.85), k), F.call(Vector2(0, 0.45), k), F.call(Vector2(-0.80, 0.85), k)]), z[1])
func _rival(e: Vector2, t: float) -> void:
	if ronde and e.distance_to(size * 0.5) > size.y * 0.5 - 6.0: return
	dessus.draw_circle(e, t * 0.30, Color(1, 1, 1, 0.9), true, -1.0, true); dessus.draw_circle(e, t * 0.22, UI.ROUGE, true, -1.0, true)
func _nord() -> void: ## petit N sur le bord
	var d := Vector2(0, -1).rotated(-angle); var e := size * 0.5 + d * (size.y * 0.5 - 11.0); var f := UI.police(700); dessus.draw_circle(e, 9.5, Color(0.04, 0.05, 0.07, 0.85), true, -1.0, true); dessus.draw_string(f, e + Vector2(-9.5, 4.6), "N", HORIZONTAL_ALIGNMENT_CENTER, 19, 13, Color(1, 1, 1, 0.92))
func _ponts() -> void: # ponts, digues et tunnels : même trait que les routes dessinées par le shader
	var k := size.y / ech; var O := size * 0.5; var R := size.y * 0.5 - 5.0; var rv := ech * (0.5 if ronde else 0.5 * Vector2(size.x / maxf(size.y, 1.0), 1.0).length()); var S: Array = []
	for o: Array in Reseau.ponts:
		if centre.distance_to(o[3]) > rv + o[4]: continue
		var L := PackedVector2Array()
		for q: Vector2 in o[0]:
			var e := ecran(q); if not ronde or e.distance_to(O) < R + 140.0: L.append(e)
		if L.size() > 1: S.append([L, o[1] * k + 2.0 * maxf((1.0 if ronde else 0.55) - 0.5 * k, 0.0), Color(0.78, 0.66, 0.48) if o[2] else Color(0.93, 0.94, 0.96)])
	for s: Array in S: traits.draw_polyline(s[0], Color(0.05, 0.06, 0.08, 0.75), s[1] + 2.0, true)
	for s: Array in S: traits.draw_polyline(s[0], s[2], s[1], true)
func _rues() -> void: # rues de Port-Solane
	if Reseau.V.is_empty() or ech > 6000.0: return
	var k := size.y / ech; var R := size.y * 0.5 + 24.0; var O := size * 0.5; var S: Array = []; var rv := ech * (0.55 if ronde else 0.95)
	for e: Array in Reseau.V.edges:
		var a := Reseau.N[int(e[0])]; var b := Reseau.N[int(e[1])]; if absf((a.x + b.x) * 0.5 - centre.x) > rv + 90.0 or absf((a.z + b.z) * 0.5 - centre.y) > rv + 90.0: continue
		var p := ecran(Vector2(a.x, a.z)); var q := ecran(Vector2(b.x, b.z))
		if ronde: # découpe au cercle
			var d := q - p; var f := p - O; var A := d.length_squared(); var B := f.dot(d); var C := f.length_squared() - R * R; var D := B * B - A * C; if D <= 0.0 or A < 0.01: continue
			var s := sqrt(D); var t0 := maxf((-B - s) / A, 0.0); var t1 := minf((-B + s) / A, 1.0); if t0 >= t1: continue
			q = p + d * t1; p = p + d * t0
		S.append([p, q, maxf(float(e[2]) * k * 0.8, 1.6)])
	for s: Array in S: traits.draw_line(s[0], s[1], Color(0.09, 0.10, 0.12, 0.9), s[2] + 2.0, true)
	for s: Array in S: traits.draw_line(s[0], s[1], Color(0.80, 0.82, 0.86), s[2], true)
func _fil(L: PackedVector2Array) -> void: traits.draw_polyline(L, Color(0.02, 0.10, 0.28, 0.8), 9.5 if ronde else 8.0, true); traits.draw_polyline(L, Color(0.25, 0.66, 1.0), 6.0 if ronde else 5.0, true); L.clear()
