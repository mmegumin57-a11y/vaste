class_name Scenario extends Node
## Banc d'essai du jeu complet : --jeu=fichier.json, étapes rejouées comme un joueur. {"k":"avancer","v":1}, {"tap":"action"}, {"w":2}, {"shot":"nom"}, {"e":"jeu.livrer('aurion')"}, {"p":"jeu.veh.vit"}
var file := ""
var jeu: Jeu
var main: Node3D
func _ready() -> void: _isoler(); _run.call_deferred()
func _isoler() -> void: ## la partie rejouée ne prend ni le clavier, ni la souris, ni la manette de la personne qui utilise l'ordinateur
	if OS.has_feature("web"): return
	get_window().set_flag(Window.FLAG_NO_FOCUS, true); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for a in InputMap.get_actions(): for e in InputMap.action_get_events(a): if e is InputEventJoypadButton or e is InputEventJoypadMotion: InputMap.action_erase_event(a, e)
func _run() -> void:
	if file == "pont": await _pont(); return
	var D: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file)); var W := OS.get_environment("WIN").split("x"); get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(int(W[0]), int(W[1])) if W.size() == 2 else Vector2i(1280, 720); main.atmos.speed = 0.0; RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true); var S: Array = D.s
	for s: Dictionary in S: await _pas(s, D.out)
	get_tree().quit()
var num := 0
func _pas(s: Dictionary, out: String) -> void:
	if s.has("k"):
		if s.v > 0.0: Input.action_press(s.k, s.v)
		else: Input.action_release(s.k)
	if s.has("tap"): await get_tree().process_frame; Input.action_press(s.tap); await get_tree().process_frame; await get_tree().process_frame; Input.action_release(s.tap); await get_tree().process_frame
	if s.has("e"): _eval(s.e)
	if s.has("code"): await _code(s.code)
	if s.has("ab"): # effet d'un réglage sur la durée d'une image, en alternant vite les deux états : {"ab":"code sans","off":"code normal","n":nom,"r":10}
		var T := [0.0, 0.0]; var N := [0, 0]
		for r in int(s.get("r", 10)) * 2:
			var k := r & 1; await _code(s.ab if k == 1 else s.off)
			for i in 5: await get_tree().process_frame
			var t0 := Time.get_ticks_usec()
			for i in 15: await get_tree().process_frame
			T[k] += Time.get_ticks_usec() - t0; N[k] += 15
		await _code(s.off); print("AB %-22s normal %5.1f ms, sans %5.1f ms : coût %.1f ms" % [s.n, T[0] / N[0] / 1e3, T[1] / N[1] / 1e3, (T[0] / N[0] - T[1] / N[1]) / 1e3])
	if s.has("p"): print("  %s = %s" % [s.p, _eval(s.p)])
	if s.has("tod"): main.atmos.tod = s.tod
	if s.has("saison"): main.meteo.saison = int(s.saison); main.meteo.update(main.cam.global_position, 0.1, true)
	if s.has("meteo"): main.meteo.imposer(s.meteo); main.meteo.brusque()
	if s.has("tp"):
		var q := Vector3(s.tp[0], 0, s.tp[1]); q.y = maxf(World.height(q.x, q.z), World.water_y(q.x, q.z)) + s.get("h", 0.3); main.sol.force(q); await get_tree().physics_frame
		var rh := main.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 3.0, q + Vector3.DOWN * 4.0, 1 | 16)); if not rh.is_empty(): q.y = maxf(q.y, rh.position.y + s.get("h", 0.3))
		if jeu.veh: jeu.veh.poser(q, s.get("yaw", 0.0))
		else: jeu.joueur.placer(q, s.get("yaw", 0.0))
		jeu.cam.coupe = true; main.bati.update(q, true); main.veg.update(q, true)
	if s.has("doigt"): # [numéro, x, y (fractions d'écran), "bas" | "glisse" | "haut"]
		var dq: Array = s.doigt; var tl := Vector2(get_window().size); var pq := Vector2(float(dq[1]), float(dq[2])) * tl; var ev: InputEvent
		if dq[3] == "glisse":
			var g0 := InputEventScreenDrag.new(); g0.relative = pq - get_meta("dg%d" % int(dq[0]), pq); ev = g0
		else: var g1 := InputEventScreenTouch.new(); g1.pressed = dq[3] == "bas"; ev = g1
		set_meta("dg%d" % int(dq[0]), pq); ev.index = int(dq[0]); ev.position = pq; Input.parse_input_event(ev); await get_tree().process_frame
	if s.has("clic"): _clic(s.clic); await get_tree().process_frame
	if s.has("vclic"): await _vclic(str(s.vclic))
	if s.has("vdoigt"): await _vclic(str(s.vdoigt), true)
	if s.has("touche"): # vraie touche du clavier, par son nom (E, M, Escape, Space…) ; "t" : durée d'appui
		for d: bool in [true, false]:
			var ke := InputEventKey.new(); ke.physical_keycode = OS.find_keycode_from_string(s.touche); ke.keycode = ke.physical_keycode; ke.pressed = d; Input.parse_input_event(ke); await get_tree().process_frame; await get_tree().process_frame
			if d and s.has("t"): await get_tree().create_timer(float(s.t)).timeout
	if s.has("vpt"):
		for d: bool in [true, false]: var me := InputEventMouseButton.new(); me.button_index = MOUSE_BUTTON_LEFT; me.pressed = d; me.position = Vector2(s.vpt[0], s.vpt[1]) * Vector2(get_window().size); me.global_position = me.position; Input.parse_input_event(me); await get_tree().process_frame; await get_tree().process_frame
	if s.has("boutons"): print("BOUTONS ", s.boutons, " : ", _boutons(get_tree().root, []))
	if s.has("w"):
		var t := 0.0
		while t < s.w: await get_tree().physics_frame; t += 1.0 / Engine.physics_ticks_per_second
	if s.has("inv"): await _inv(s.inv)
	if s.has("rec"): _rec(s.rec, out)
	if s.has("perf"): await _perf(str(s.get("n", "")), s.perf)
	if s.has("shot"):
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [out, num, s.shot]); num += 1; var r := get_viewport().get_viewport_rid(); print("%s : gpu %.2f ms cpu %.1f, dessins %d, tri %.1f M, proc %.1f ms, phys %.1f ms, %s" % [s.shot, RenderingServer.viewport_get_measured_render_time_gpu(r), RenderingServer.viewport_get_measured_render_time_cpu(r), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, ("%d km/h" % int(jeu.veh.vit * 3.6)) if jeu.veh else "à pied"])
var recus: Array = []; var faits := 0; var pont_: JavaScriptObject
func _pont() -> void: ## version web : étapes reçues de la page, window.vaste('[{"w":1}]') ; window.vasteFaits compte celles qui sont finies
	if not OS.has_feature("web"): return
	main.atmos.speed = 0.0; pont_ = JavaScriptBridge.create_callback(func(a: Array) -> void: recus.append_array(JSON.parse_string(str(a[0])))); JavaScriptBridge.get_interface("window").vaste = pont_
	while true:
		await get_tree().process_frame
		while not recus.is_empty(): await _pas(recus.pop_front(), "/tmp"); faits += 1; JavaScriptBridge.eval("window.vasteFaits=%d" % faits)
func _perf(nom: String, d: float) -> void: ## images par seconde réelles (temps d'horloge)
	Mes.raz(); var T: Array[float] = []; var g := 0.0; var c := 0.0; var rv := get_viewport().get_viewport_rid(); var t0 := Time.get_ticks_usec(); var fin := t0 + int(d * 1e6); var p := t0; var pr := 0.0; var ph := 0.0
	while p < fin:
		await get_tree().process_frame; var n := Time.get_ticks_usec(); T.append((n - p) / 1000.0); p = n; g += RenderingServer.viewport_get_measured_render_time_gpu(rv); c += RenderingServer.viewport_get_measured_render_time_cpu(rv) + RenderingServer.get_frame_setup_time_cpu()
		pr += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0; ph += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	T.sort(); var k := T.size(); var m := 0.0
	for x in T: m += x
	print("PERF %s : %.0f images/s (moy %.1f ms, 1%% pires %.1f ms, max %.0f) gpu %.2f ms, cpu rendu %.1f ms, process %.1f, physique %.1f, dessins %d, tri %.1f M" % [nom, 1000.0 * k / m, m / k, T[int(k * 0.99)], T[-1], g / k, c / k, pr / k, ph / k, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6]); print("   ", Mes.bilan()); Mes.on = false
func _code(c: String) -> void: ## petit programme d'essai
	var g := GDScript.new(); g.source_code = "extends RefCounted\nfunc f(main, jeu, menu):\n\t" + c.replace("\n", "\n\t") + "\n"
	if g.reload() != OK: print("ERREUR code ", c); return
	@warning_ignore("unsafe_method_access") await g.new().f(main, jeu, jeu.menu)
var rec_: AudioEffectRecord
func _rec(nom: String, d: String) -> void: ## enregistre le son du jeu : "" démarre, un nom arrête et sauve
	if rec_ == null: rec_ = AudioEffectRecord.new(); AudioServer.add_bus_effect(0, rec_)
	if nom == "": rec_.set_recording_active(true); return
	var w := rec_.get_recording(); rec_.set_recording_active(false); if w: w.save_to_wav("%s/%s.wav" % [d, nom])
func _mes() -> Vector2:
	for i in 4: await get_tree().process_frame
	return Vector2(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
func _inv(nom: String) -> void: ## part de chaque élément dans les triangles et les dessins
	var b: Vector2 = await _mes(); var o := "INV %s : total %.1f M / %d" % [nom, b.x, b.y]; var G := {}
	for n: Node in main.get_children(): if n is Node3D and n.visible and not n is Camera3D: G[n.get_script().get_global_name() if n.get_script() else n.name] = [n]
	G["couvert"] = []; for L: Dictionary in main.veg.cover: G["couvert"].append_array(L.live.values())
	for i: int in main.veg.cover.size(): G["c%d" % i] = main.veg.cover[i].live.values()
	for l in 3: G["bati%d" % l] = []; for i: int in main.bati.live: if main.bati.E[i][0] == l: G["bati%d" % l].append(main.bati.live[i])
	for k: String in G:
		for n: Node3D in G[k]: n.visible = false
		var q: Vector2 = await _mes()
		for n: Node3D in G[k]: n.visible = true
		if b.x - q.x > 0.05 or b.y - q.y > 12: o += " | %s %.1f M / %d" % [k, b.x - q.x, b.y - q.y]
	main.atmos.sun.shadow_enabled = false; var s: Vector2 = await _mes(); main.atmos.sun.shadow_enabled = true; print(o + " | OMBRES %.1f M / %d" % [b.x - s.x, b.y - s.y])
func _eval(x: String) -> Variant:
	var e := Expression.new()
	if e.parse(x, ["jeu", "main", "sauve"]) != OK: print("ERREUR expression ", x, " ", e.get_error_text()); return null
	var r: Variant = e.execute([jeu, main, Sauve.d], self)
	if e.has_execute_failed(): print("ERREUR ", x, " ", e.get_error_text())
	return r
func _clic(t: String) -> void: ## appuie sur le bouton qui porte ce texte (ou ce nom)
	for b: Node in get_tree().root.find_children("*", "BaseButton", true, false):
		if b is Button and b.is_visible_in_tree() and not b.disabled and (b.text.begins_with(t) or b.name == t or str(b.get_meta("n", "")) == t): b.pressed.emit(); return
	print("BOUTON INTROUVABLE : ", t)

func _boutons(n: Node, L: Array) -> Array:
	if n is Control and not (n as Control).is_visible_in_tree(): return L
	if n is BaseButton or (n is Control and (n as Control).mouse_filter == Control.MOUSE_FILTER_STOP and (n as Control).gui_input.get_connections().size() > 0):
		var t := _texte(n); var r := (n as Control).get_global_rect(); L.append("%s @%d,%d%s" % [t if t != "" else n.get_class(), r.get_center().x, r.get_center().y, " (grisé)" if n is BaseButton and n.disabled else ""])
	for c in n.get_children(): _boutons(c, L)
	return L
func _texte(n: Node) -> String:
	if n is Button and n.text != "": return n.text
	if n is Label: return n.text
	for c in n.get_children(): var t := _texte(c); if t != "": return t
	return ""

func _vclic(t: String, doigt := false) -> void: ## vrai clic de souris au centre du bouton : signale s'il est introuvable, hors écran ou recouvert
	var c: Control = null; var sc: Array[Control] = []
	for b: Node in get_tree().root.find_children("*", "Control", true, false):
		if (b as Control).is_visible_in_tree() and (b is BaseButton or (b.mouse_filter == Control.MOUSE_FILTER_STOP and b.gui_input.get_connections().size() > 0)) and (_texte(b).begins_with(t) or str(b.name) == t or str(b.get_meta("n", "")) == t): c = b
	if c == null: print("CLIC INTROUVABLE : ", t); return
	var p := c.get_parent()
	while p: 
		if p is ScrollContainer: p.ensure_control_visible(c); sc.append(p)
		p = p.get_parent()
	if not sc.is_empty(): await get_tree().process_frame; await get_tree().process_frame
	var r := c.get_global_rect(); var ok := [false]; var f := func(_a: Variant = null) -> void: ok[0] = true
	if c is BaseButton: c.pressed.connect(f)
	else: c.gui_input.connect(f)
	var q: Vector2 = c.get_viewport().get_screen_transform() * r.get_center(); var W := Vector2(get_window().size)
	if q.x < 0 or q.y < 0 or q.x > W.x or q.y > W.y: print("CLIC HORS ECRAN : ", t, " ", q)
	if doigt: # vrai toucher : appui, court maintien, relâchement
		for d: bool in [true, false]:
			var g := InputEventScreenTouch.new(); g.index = 0; g.pressed = d; g.position = q; Input.parse_input_event(g); for i in 4: await get_tree().process_frame
		if not ok[0]: print("TOUCHER BLOQUE : ", t, " ", q)
		return
	var m := InputEventMouseMotion.new(); m.position = q; m.global_position = q; Input.parse_input_event(m); await get_tree().process_frame
	for d: bool in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = d; e.position = q; e.global_position = q; Input.parse_input_event(e); await get_tree().process_frame; await get_tree().process_frame
	if not ok[0]: print("CLIC BLOQUE : ", t, " en ", q)
