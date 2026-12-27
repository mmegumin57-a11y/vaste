extends SceneTree
# Pointes de calcul du décor pendant une traversée à 250 km/h : combien d'images dépassent 2, 4, 8 ms
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	for i in 90: await process_frame
	m.set_process(false); var W: Node = root.get_node("World"); var sol: Node = m.get("sol"); sol.set_physics_process(false); m.jeu.set_process(false); m.jeu.set_physics_process(false); m.jeu.trafic.actif = false
	var f := Node3D.new(); m.add_child(f); sol.foyers.clear(); sol.foyers.append(f)
	var route: PackedVector3Array = load("res://scripts/reseau.gd").chemin(Vector3(100, 112, 380), Vector3(600, 6, 2500)); var r2: PackedVector3Array = load("res://scripts/reseau.gd").chemin(Vector3(100, 112, 380), Vector3(-2300, 60, 2200)); var r3: PackedVector3Array = load("res://scripts/reseau.gd").chemin(Vector3(100, 112, 380), Vector3(-600, 400, -2600))
	for e: Array in [["garage-ville", route], ["garage-jungle", r2], ["garage-plateau", r3]]:
		var P: PackedVector3Array = e[1]; var T := {"vegetation": [], "sol": [], "batiments": [], "terrain": [], "total": []}; var pas := 1.157; var i := 0; var u := 0.0; var p := P[0]; var c := p + Vector3(0, 2, 0); m.veg.update(c, true); m.bati.update(c, true); sol.force(p); var v := Vector3.ZERO
		while i < P.size() - 2:
			var L := P[i].distance_to(P[i + 1]); u += pas
			while i < P.size() - 2 and u > L: u -= L; i += 1; L = P[i].distance_to(P[i + 1])
			var q := P[i].lerp(P[i + 1], clampf(u / maxf(L, 0.01), 0.0, 1.0)); f.global_position = q; c = q + Vector3(0, 2, 0); var s := 0.0
			for k: String in ["terrain", "vegetation", "batiments", "sol"]:
				var t0 := Time.get_ticks_usec()
				match k:
					"terrain": m.terrain.update(c)
					"vegetation": m.veg.update(c)
					"batiments": m.bati.update(c)
					"sol": sol._m_physics_process(1.0 / 60.0)
				var d := (Time.get_ticks_usec() - t0) * 0.001; T[k].append(d); s += d
			T.total.append(s); if T.total.size() % 240 == 0: await process_frame
		print("TRAJET %s : %d images" % [e[0], T.total.size()])
		for k: String in T: var A: Array = T[k]; var n := A.size(); var B := A.duplicate(); B.sort(); print("   %-11s moy %.2f  p95 %.2f  p99 %.2f  max %.1f ms | >2 ms : %.1f %%  >4 ms : %.1f %%  >8 ms : %.1f %%" % [k, A.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / n, B[int(n * 0.95)], B[int(n * 0.99)], B[-1], 100.0 * B.filter(func(x: float) -> bool: return x > 2.0).size() / n, 100.0 * B.filter(func(x: float) -> bool: return x > 4.0).size() / n, 100.0 * B.filter(func(x: float) -> bool: return x > 8.0).size() / n])
	quit()
