class_name EssaiSols
## Essais de conduite par nature de sol, sur un plateau plat ou penché : sols:mistral,nomade (chaque sol, sec et mouillé), pente:nomade (côtes), saut:mistral (réceptions), niveaux:mistral (effet mesuré de chaque niveau d'amélioration), nature (sol trouvé le long des routes).
var E: Essai
const CAS := [["route sèche", 0, 0.0], ["route mouillée", 0, 1.0], ["pavés", 5, 0.0], ["piste sèche", 4, 0.0], ["piste boueuse", 4, 1.0], ["herbe", 1, 0.0], ["herbe mouillée", 1, 1.0], ["sable", 2, 0.0], ["neige", 3, 0.0]]
func lancer(e: Essai, q: String) -> void:
	E = e; var ids := q.get_slice(":", 1).split(",")
	if q.begins_with("sols"): for id in ids: await _sols(id)
	elif q.begins_with("pente:"): for id in ids: await _pente(id)
	elif q.begins_with("modes"): for id in ids: await _modes(id)
	elif q.begins_with("niveaux"): for id in ids: await _niveaux(id)
	elif q.begins_with("fins"): for id in ids: await _fins(id, q.begins_with("fins4"))
	elif q.begins_with("pentevraie"): await _vraie(ids[0])
	elif q.begins_with("saut"): for id in ids: await _saut(id)
	elif q.begins_with("virage"): for id in ids: await _virage(id)
	else: _nature()
func _sol(k: float) -> StaticBody3D: ## plateau en l'air, incliné de k radians
	var b := StaticBody3D.new(); b.collision_layer = 17; var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = Vector3(900, 4, 3000); c.shape = x; b.add_child(c); E.main.add_child(b); b.global_transform = Transform3D(Basis(Vector3.RIGHT, k), Vector3(0, 2500, 0)); return b
func _pose(v: Vehicule, b: StaticBody3D, v0 := 0.0) -> void: v.gaz = 0.0; v.frein = 0.0; v.dir = 0.0; v.main = 0.0; v.poser(b.global_transform * Vector3(0, 2.6, 0), 0.0); v.global_basis = b.global_basis; v.linear_velocity = -b.global_basis.z * v0
func _v(id: String, t: int) -> Vehicule:
	var v := Vehicule.neuf(id); E.main.add_child(v); v.joueur = true; v.aide = Conduite.AIDE_CONTRE[Conduite.pilotage]; v.sol_essai = t; return v
func _niveaux(id: String) -> void: ## moteur, freins et pneus montés ensemble, niveau par niveau : ce que le joueur gagne vraiment
	var b := _sol(0.0)
	for n in 4:
		var v := _v(id, 0); v.regler({"moteur": n, "freins": n, "pneus": 0}); _pose(v, b); await E._att(1.0); v.gaz = 1.0; var t := 0.0
		while v.vit < 27.78 and t < 25.0: await E.get_tree().physics_frame; t += 1.0 / 120.0
		_pose(v, b, 27.78); await E._att(0.4); var p0 := v.global_position; v.frein = 1.0; var tf := 0.0
		while v.vit > 0.6 and tf < 12.0: await E.get_tree().physics_frame; tf += 1.0 / 120.0
		var df := v.global_position.distance_to(p0); v.queue_free(); v = _v(id, 0); v.regler({"pneus": n}); _pose(v, b, 22.0); v.gaz = 0.4; await E._att(0.4); v.dir = 1.0; var gm := 0.0; var l0 := v.linear_velocity; var k := 0
		for i in 240:
			await E.get_tree().physics_frame; v.gaz = clampf((22.0 - v.linear_velocity.length()) * 0.5 + 0.2, 0.0, 1.0)
			if i > 80: gm += absf(l0.signed_angle_to(v.linear_velocity, Vector3.UP)) * 120.0 * v.linear_velocity.length() / 9.81; k += 1
			l0 = v.linear_velocity
		print("%-9s niveau %d | 0-100 %.2f s | 100-0 %.1f m | virage %.2f g" % [id, n, t, df, gm / k]); v.queue_free(); await E._att(0.05)
	b.queue_free()
func _fins(id: String, ids4: bool) -> void: ## réglages fins : les quatre tout prêts puis chaque curseur à fond (fins:mistral ; fins4:mistral, les tout prêts seulement), sur route et sur terre
	var b := _sol(0.0); var L := []; for q: Array in Reglages.TOUT_PRETS: L.append([q[0], q[1]])
	if ids4: L.resize(4)
	else: for q: Array in Reglages.CURSEURS: for x: int in [-5, 5]: L.append(["%s %+d" % [q[0], x], {q[0]: x}])
	for c: Array in L:
		var r := ""
		for s: int in [0, 4]:
			var v := _v(id, s); v.regler({"fin": c[1]}); _pose(v, b); await E._att(0.8); v.gaz = 1.0; var t := 0.0; var vm := 0.0
			while v.vit < 27.78 and t < 25.0: await E.get_tree().physics_frame; t += 1.0 / 120.0
			if s == 0: _pose(v, b, v.vtop * 0.97); v.gaz = 1.0; await E._att(5.0); vm = v.vit * 3.6
			_pose(v, b, 27.78); await E._att(0.4); var p0 := v.global_position; v.frein = 1.0; var tf := 0.0
			while v.vit > 0.6 and tf < 12.0: await E.get_tree().physics_frame; tf += 1.0 / 120.0
			var df := v.global_position.distance_to(p0); _pose(v, b, 22.0); v.gaz = 0.4; await E._att(0.4); v.dir = 1.0; var gm := 0.0; var l0 := v.linear_velocity; var k := 0; var ro := 0.0
			for i in 200:
				await E.get_tree().physics_frame; v.gaz = clampf((22.0 - v.linear_velocity.length()) * 0.5 + 0.2, 0.0, 1.0); if i > 80: gm += absf(l0.signed_angle_to(v.linear_velocity, Vector3.UP)) * 120.0 * v.linear_velocity.length() / 9.81; k += 1
				l0 = v.linear_velocity; ro = maxf(ro, absf(rad_to_deg(asin(clampf(v.global_basis.x.y, -1.0, 1.0)))))
			_pose(v, b, 21.8 * sqrt(float(v.c.grip))); v.gaz = 0.6; await E._att(0.4); v.dir = 1.0; v.frein = 0.6; await E._att(0.35); v.frein = 0.0; v.gaz = 1.0; var de := 0.0; for i in 200: await E.get_tree().physics_frame; de = maxf(de, absf(v.derive)) # premier virage : freiner en tournant, puis plein gaz
			r += " | %s 0-100 %4.1f s, frein %4.1f m, virage %.2f g, roulis %.1f°, premier virage %2.0f° de glisse%s" % ["route" if s == 0 else "terre", t, df, gm / k, ro, rad_to_deg(de), ", %3.0f km/h" % vm if s == 0 else ""]; v.queue_free(); await E._att(0.05)
		print("%-8s %-9s%s" % [id, c[0], r])
	b.queue_free()
func _sols(id: String) -> void:
	var b := _sol(0.0)
	for c: Array in CAS:
		Sols.hum = c[2]; var v := _v(id, c[1]); _pose(v, b); await E._att(1.0); v.gaz = 1.0; var t := 0.0
		while v.vit < 27.78 and t < 25.0: await E.get_tree().physics_frame; t += 1.0 / 120.0
		_pose(v, b, 27.78); await E._att(0.4); var p0 := v.global_position; v.frein = 1.0; var tf := 0.0
		while v.vit > 0.6 and tf < 12.0: await E.get_tree().physics_frame; tf += 1.0 / 120.0
		var df := v.global_position.distance_to(p0); _pose(v, b, 22.0); v.gaz = 0.4; await E._att(0.4); v.dir = 1.0; var gm := 0.0; var dm := 0.0; var l0 := v.linear_velocity; var n := 0
		for i in 240:
			await E.get_tree().physics_frame; v.gaz = clampf((22.0 - v.linear_velocity.length()) * 0.5 + 0.2, 0.0, 1.0); dm = maxf(dm, absf(v.derive))
			if i > 80: gm += absf(l0.signed_angle_to(v.linear_velocity, Vector3.UP)) * 120.0 * v.linear_velocity.length() / 9.81; n += 1
			l0 = v.linear_velocity
		var ret := v.global_basis.y.y; var vv := v.vit * 3.6; _pose(v, b, 30.0); await E._att(0.3); var se := 0.0; for i in 360: await E.get_tree().physics_frame; if i > 90: se = maxf(se, absf(v.linear_velocity.y))
		print("%-9s %-15s 0-100 %s | frein %3.0f m | virage %.2f g, dérive %2.0f°, %3.0f km/h, droit %.2f | roue libre 3 s : %3.0f km/h | secousse %.2f m/s" % [id, c[0], "%4.1f s" % t if t < 25.0 else "%3.0f km/h max" % (v.get_meta("vm", 0.0)), df, gm / n, rad_to_deg(dm), vv, ret, v.vit * 3.6, se]); v.queue_free(); await E._att(0.05)
	b.queue_free(); Sols.hum = 0.0
func _pente(id: String) -> void:
	for t: int in [0, 1, 4, 3]:
		var r := ""
		for a: float in [15.0, 25.0, 32.0, 38.0]:
			var b := _sol(deg_to_rad(a)); var v := _v(id, t); await E._att(0.05); _pose(v, b); v.frein = 0.0; await E._att(0.8); var p0 := v.global_position; v.gaz = 1.0; await E._att(5.0); var d := (v.global_position - p0).dot(-b.global_basis.z); var pa := 0.0; for x in v.pat: pa = maxf(pa, x)
			r += " | %2.0f° : %4.0f m, %3.0f km/h, patine %.1f" % [a, d, v.vit * 3.6, pa]; v.queue_free(); b.queue_free(); await E._att(0.05)
		print("%-9s %-6s%s" % [id, ["route", "herbe", "sable", "neige", "piste"][t], r])
func _saut(id: String) -> void:
	var b := _sol(0.0)
	for h: float in [0.6, 1.5, 3.0]:
		var v := _v(id, 0); _pose(v, b, 20.0); await E._att(1.2); var y0 := v.global_position.y; v.set_meta("cmax", 0.0); v.choc.connect(func(f: float, _q: Vector3) -> void: v.set_meta("cmax", maxf(v.get_meta("cmax"), f))); v.linear_velocity.y = sqrt(2.0 * 9.81 * h); await E._att(0.1); var bas := 0.0; var reb := 0.0; var t := 0.0; var pose := -1.0; var calme := 0.0; var pit := 0.0
		while t < 4.0:
			await E.get_tree().physics_frame; t += 1.0 / 120.0; if pose < 0.0 and v.au_sol > 2: pose = t
			if pose < 0.0: continue
			var y := v.global_position.y - y0; bas = minf(bas, y); if t > pose + 0.25: reb = maxf(reb, y)
			pit = maxf(pit, absf(rad_to_deg(asin(clampf(v.global_basis.z.y, -1.0, 1.0))))); if absf(v.linear_velocity.y) > 0.08: calme = t - pose
		print("%-9s saut de %.1f m : écrase %.2f m, rebond %.2f m, calme en %.1f s, tangage %.1f°, choc %.1f, dégâts %.2f, %d km/h" % [id, h, -bas, reb, calme, pit, v.get_meta("cmax"), v.degats, v.vit * 3.6]); v.queue_free(); await E._att(0.05)
	b.queue_free()
func _nature() -> void:
	var t0 := Time.get_ticks_usec(); Sols._p.clear(); Sols.init(); print("préparation %.0f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	for ty: String in ["dirt", "road", "hwy", "pave", "track"]:
		var N := {}; var nt := 0; var ng := 0; var tot := 0
		for id: String in Reseau.R:
			if Reseau.R[id].t != ty: continue
			for i in Reseau.R[id].p.size(): if Reseau.R[id].o[i] == 0: var k := Sols.lire(Reseau.R[id].p[i], ty != "dirt", 0.0); N[k] = N.get(k, 0) + 1; tot += 1; nt += int(Sols.neige > 0.5); ng += int(World.verglas(Reseau.R[id].p[i]) > 0.3)
		print("%-5s %5d points : natures %s, neige tassée %d, verglas %d" % [ty, tot, N, nt, ng])
	t0 = Time.get_ticks_usec(); Sols.hum = 1.0; var f := 0; for i in 20000: Sols.lire(Vector3(700.0 + i * 0.05, 6.0, 2000.0), true, 0.2); f += int(Sols.flaque > 0.5)
	print("lecture : %.2f µs, flaques sur %.0f %% d'une route détrempée" % [(Time.get_ticks_usec() - t0) / 20000.0, f / 200.0]); Sols.hum = 0.0
func _vraie(id: String) -> void: ## côte naturelle où le Nomade restait bloqué
	var p := Vector3(-1500, World.height(-1500, -1500) + 1.0, -1500); var v := E._v(id, p, 0.4); await E._att(1.0); v.gaz = 1.0
	for i in 28:
		for k in 30: await E.get_tree().physics_frame; v.dir = sin((i * 30 + k) * 0.004) * 0.5
		var es := v.get_world_3d().direct_space_state; var re := es.intersect_ray(PhysicsRayQueryParameters3D.create(v.global_position + Vector3.UP * 0.5, v.global_position + Vector3.UP * 0.5 - v.global_basis.z * 5.0, 1, [v.get_rid()])); if re and i % 4 == 0: print("   devant : %s à %.1f m, normale %.0f°, forme %s, sol %.1f, point %s" % [re.collider.get_child(re.shape).shape.get_class() if re.collider.get_child_count() > re.shape else "?", v.global_position.distance_to(re.position), rad_to_deg(acos(re.normal.y)), re.shape, World.height(re.position.x, re.position.z), re.position])
		var L := v.get_colliding_bodies().map(func(o: Node) -> String: return str(o.get_class())); var pa := 0.0; for x in v.pat: pa = maxf(pa, x)
		print("%.2f s %5.1f m v %5.1f km/h tangage %3.0f° roulis %3.0f° sol %d comp %s regime %.2f rapport %d patine %.1f sonne %.1f mu %.2f touche %s sonné %.2f degats %.2f" % [i * 0.25, p.distance_to(v.global_position), v.vit * 3.6, rad_to_deg(asin(-v.global_basis.z.y)), rad_to_deg(asin(v.global_basis.x.y)), v.au_sol, str(v.comp.map(func(x: float) -> float: return snappedf(x, 0.01))), v.regime, v.rapport, pa, v.sonne, v.smu[0], L, v.sonne, v.degats])
	E._fin(v)
func _virage(id: String) -> void: ## virage:faucon,mistral : rayon du virage (volant à fond, vitesse tenue) et temps pour tourner d'un quart de tour, à cinq allures
	var b := _sol(0.0); var o := ""
	for k: float in [20.0, 40.0, 70.0, 110.0, 160.0]:
		var v := _v(id, 0); var v0 := k / 3.6; _pose(v, b, v0); var t := 0.0; while t < 0.5: await E.get_tree().physics_frame; t += 1.0 / 120.0; v.gaz = clampf((v0 - v.linear_velocity.length()) * 0.5 + 0.1, 0.0, 1.0)
		v.dir = 1.0; var l0 := v.linear_velocity; var a := 0.0; var q := 0.0; var d := 0.0; var da := 0.0; var vm := 0.0; var n := 0; t = 0.0
		while t < 5.0:
			await E.get_tree().physics_frame; t += 1.0 / 120.0; var l := v.linear_velocity; var s := l.length(); v.gaz = clampf((v0 - s) * 0.5 + 0.1, 0.0, 1.0); var e := absf(l0.signed_angle_to(l, Vector3.UP)); a += e; l0 = l; if q == 0.0 and a > PI * 0.5: q = t
			if t > 1.5: d += s / 120.0; da += e; vm += s; n += 1
		o += " | %3.0f km/h (%3.0f) R %5.1f m, quart %.2f s, %.2f g%s" % [k, vm / n * 3.6, d / maxf(da, 0.001), q, pow(vm / n, 2.0) / maxf(d / maxf(da, 0.001), 0.1) / 9.81, " PAR TERRE" if v.dr and v.dr.couche != 0.0 else ""]; v.queue_free(); await E._att(0.05)
	print("%-9s%s" % [id, o]); b.queue_free()
func _modes(id: String) -> void: ## conduite simple, normale, réaliste : freiner en tournant, accélérer à fond en virage, slalom
	var b := _sol(0.0); var av := Conduite.pilotage
	for m in 3:
		Conduite.pilotage = m; var o := ""
		for t: Array in [["sec", 0, 0.0], ["pluie", 0, 1.0], ["neige", 3, 0.0]]:
			Sols.hum = t[2]; var v := _v(id, t[1]); _pose(v, b, 25.0); await E._att(0.4); var l0 := v.linear_velocity; v.frein = 1.0; v.dir = 1.0; await E._att(1.0); var tb := absf(rad_to_deg(l0.signed_angle_to(v.linear_velocity, Vector3.UP))); var vb := v.linear_velocity.length() * 3.6
			_pose(v, b, 14.0); await E._att(0.3); v.gaz = 1.0; v.dir = 0.8; var dm := 0.0; for i in 240: await E.get_tree().physics_frame; dm = maxf(dm, absf(v.derive))
			_pose(v, b, 25.0); await E._att(0.3); v.gaz = 0.5; var ds := 0.0; var tete := false; for i in 480: await E.get_tree().physics_frame; v.dir = 0.7 * signf(sin(i / 120.0 * TAU / 1.6)); ds = maxf(ds, absf(v.derive)); tete = tete or v.global_basis.z.dot(b.global_basis.z) < -0.2
			o += " | %s : freine en tournant %2.0f° (%2.0f km/h), gaz en virage dérive %2.0f°, slalom %2.0f°%s" % [t[0], tb, vb, rad_to_deg(dm), rad_to_deg(ds), " TÊTE-À-QUEUE" if tete else ""]; v.queue_free(); await E._att(0.05)
		print("%-8s %-8s%s" % [id, ["simple", "normale", "réaliste"][m], o])
	Conduite.pilotage = av; Sols.hum = 0.0; b.queue_free()
