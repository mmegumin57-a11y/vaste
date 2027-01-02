class_name Essai extends Node
## Banc d'essai automatique de la physique (sans affichage) : --essai=route|air|eau
var quoi := ""
var main: Node3D
var T := 0.0
var pil: Array[Dictionary] = []
func _ready() -> void: _run.call_deferred()
func _v(id: String, p: Vector3, yaw: float, v0 := 0.0) -> Vehicule:
	var v := Vehicule.neuf(id); main.add_child(v); main.sol.foyers.append(v); main.sol.force(p); v.poser(p, yaw); v.joueur = true; v.aide = Conduite.AIDE_CONTRE[Conduite.pilotage]; v.linear_velocity = -v.global_basis.z * v0; v.choc.connect(func(f: float, q: Vector3) -> void: _dit_choc(id, v, f, q); v.set_meta("chocs", v.get_meta("chocs", 0) + 1); v.set_meta("cmax", maxf(v.get_meta("cmax", 0.0), f))); return v
func _dit_choc(id: String, v: Vehicule, f: float, q: Vector3) -> void: ## où et contre quoi : les trois premiers chocs de chaque véhicule
	if v.get_meta("chocs", 0) >= 3: return
	var L := v.get_colliding_bodies().map(func(o: Node) -> String: return "%s/%s" % [o.get_parent().name, o.name]); print("  choc %s force %.0f en (%.1f, %.1f, %.1f), sol %.1f : %s" % [id, f, q.x, q.y, q.z, World.height(q.x, q.z), L])
func _att(s: float) -> void: for i in int(s * 120.0): await get_tree().physics_frame
func _skis() -> void: # skis:0 (Blizzard), skis:0:quadrige : un autre engin, sur la terre ferme
	var id := quoi.get_slice(":", 2) if quoi.count(":") > 1 else "blizzard"; var neige := id == "blizzard"
	var P: Array[Vector3] = []; for z in range(-3800, 3800, 260): for x in range(-3800, 3800, 260): if (World.biome(x, z) == 3 and World.height(x, z) > 300.0 if neige else World.biome(x, z) != 3 and World.height(x, z) > 12.0) and World.normal(x, z, 12.0).y > 0.93: P.append(Vector3(x, World.height(x, z) + 0.9, z))
	var T := [0.0, 0.0, 0.0, 0.0, 0.0]; var pas := maxi(P.size() / 12, 1)
	for i in range(int(quoi.get_slice(":", 1)) if ":" in quoi else 0, mini(12, P.size()), 3 if ":" in quoi else 1):
		var p := P[i * pas]; var n := World.normal(p.x, p.z, 12.0); var v := _v(id, p, atan2(-n.x, -n.z) + [0.0, 1.2, PI][i % 3]); await _att(0.8); v.gaz = 1.0; var air := 0.0; var h := 0.0; var a := 0.0; var am := 0.0; var vm := 0.0; var ret := 0.0; var g := 0.0
		for k in 14 * 120:
			await get_tree().physics_frame; v.dir = sin(k * 0.006) * 0.45; var q := v.global_position; var y := q.y - World.height(q.x, q.z); vm = maxf(vm, v.vit); g = maxf(g, absf(rad_to_deg(asin(clampf(v.global_basis.x.y, -1.0, 1.0)))))
			if v.au_sol == 0: air += 1.0 / 120.0; a += 1.0 / 120.0; am = maxf(am, a); h = maxf(h, y)
			else: a = 0.0
			if v.global_basis.y.y < 0.3: ret += 1.0 / 120.0
		print("skis %2d (%5d,%5d) %s : max %3d km/h, en l'air %4.1f s sur 14, plus long %.1f s, hauteur %.1f m, penche %.0f°, retourné %.1f s, trajet %d m" % [i, p.x, p.z, ["descente", "travers ", "montée  "][i % 3], vm * 3.6, air, am, h, g, ret, p.distance_to(v.global_position)]); T[0] += air; T[1] = maxf(T[1], am); T[2] = maxf(T[2], h); T[3] += ret; T[4] += 14.0; _fin(v)
	print("TOTAL en l'air %.0f %%, plus long %.1f s, hauteur max %.1f m, retourné %.1f s" % [100.0 * T[0] / maxf(T[4], 1.0), T[1], T[2], T[3]])
func _fin(v: Vehicule) -> void: main.sol.foyers.erase(v); v.queue_free()
func _run() -> void:
	await get_tree().physics_frame; var J: Dictionary = main.vivant.J; var a := Vector3(J.piste.a[0], J.piste.a[1], J.piste.a[2]); var b := Vector3(J.piste.b[0], J.piste.b[1], J.piste.b[2]); var dv := (b - a).normalized(); var yaw := atan2(-dv.x, -dv.z); var t0 := Time.get_ticks_msec()
	Reseau.init(); Sols.init(); if OS.has_environment("PILOTAGE"): Conduite.pilotage = int(OS.get_environment("PILOTAGE")) # 0 simple, 1 normale, 2 réaliste
	if quoi.begins_with("chocs"): await EssaiChocs.new().lancer(self, quoi); print("durée %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0)); get_tree().quit(); return
	if quoi.begins_with("niveaux") or quoi.begins_with("fins") or quoi.begins_with("modes") or quoi.begins_with("virage") or quoi.begins_with("sols") or quoi.begins_with("pente") or quoi.begins_with("saut") or quoi.begins_with("nature"): await EssaiSols.new().lancer(self, quoi); print("durée %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0)); get_tree().quit(); return
	if "route" in quoi:
		for id: String in (["mistral", "aurion", "selene", "monoplace"] if quoi == "route" else (["kairos", "titan", "faucon", "lumen"] if quoi == "route2" else ["kryos", "puce", "brutus", "tempest"])):
			var v := _v(id, a + dv * 60.0 + Vector3(0, 1.0, 0), yaw); await _att(1.2); var y0 := v.global_position.y; var r := {}; var t := 0.0; v.gaz = 1.0; var pos := v.global_position; var ecart := 0.0
			while t < 16.0 and v.global_position.distance_to(b) > 260.0:
				await get_tree().physics_frame; t += 1.0 / 120.0; var k := v.vit * 3.6; var lat := (v.global_position - pos).cross(dv).y; ecart = maxf(ecart, absf(lat)); v.dir = clampf(-lat * 0.02, -0.2, 0.2) * 0.0
				for s: int in [100, 200, 300]: if k >= s and not r.has(s): r[s] = snappedf(t, 0.01)
			var vm := v.vit * 3.6; v.gaz = 0.0; v.frein = 1.0; var d0 := v.global_position; var tf := 0.0
			while v.vit > 0.6 and tf < 12.0: await get_tree().physics_frame; tf += 1.0 / 120.0
			var df := v.global_position.distance_to(d0); v.frein = 0.0; v.poser(a + dv * 200.0 + Vector3(0, 0.6, 0), yaw); v.linear_velocity = dv * 28.0; v.gaz = 0.35; await _att(0.4); v.dir = 1.0; await _att(1.6); var gl := absf(v.angular_velocity.y) * v.linear_velocity.length() / 9.81; var de := rad_to_deg(v.derive); var ro := rad_to_deg(asin(v.global_basis.x.y)); v.main = 1.0; await _att(0.8); var d2 := rad_to_deg(v.derive); v.main = 0.0; v.gaz = 1.0; v.dir = 0.3; await _att(1.2)
			print("%-10s surf %d 0-100 %s 0-200 %s 0-300 %s  fin %d km/h  frein %d m  écart %.1f  virage %.2f g glisse %.0f° roulis %.0f°  frein à main %.0f° puis %.0f°  haut %.2f chocs %d droit %.2f" % [id, v.surface, r.get(100, "-"), r.get(200, "-"), r.get(300, "-"), vm, df, ecart, gl, de, ro, d2, rad_to_deg(v.derive), y0 - a.y, v.get_meta("chocs", 0), v.global_basis.y.y]); _fin(v)
	if quoi.begins_with("tour:"): await _tour(int(quoi.get_slice(":", 1).get_slice("/", 0)), int(quoi.get_slice("/", 1)), quoi.get_slice(":", 2)) # tour:2/8 ou tour:0/1:lac
	if "trace" in quoi:
		var v := _v(quoi.get_slice(":", 1), a + dv * 60.0 + Vector3(0, 1.0, 0), yaw); await _att(1.0); v.gaz = 1.0
		for i in 26: await _att(0.25); print("%.2f s  v %.0f km/h  haut %.2f  roulis %.0f° tangage %.0f° lacet %.2f  comp %s sol %d  N %.2f rapport %d braq %.2f dérive %.2f choc %s" % [i * 0.25, v.vit * 3.6, v.global_position.y - a.y, rad_to_deg(asin(v.global_basis.x.y)), rad_to_deg(asin(-v.global_basis.z.y)), v.angular_velocity.y, str(v.comp.map(func(x: float) -> float: return snappedf(x, 0.01))), v.au_sol, v.regime, v.rapport, v.braq, v.derive, v.get_meta("cmax", 0.0)])
	if quoi.begins_with("avaries"): await _avaries(quoi.get_slice(":", 1)); print("durée %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0)); get_tree().quit(); return # avaries:helico, avaries:avion, avaries:bateau : vent, pannes, toits, amarrage
	if quoi.begins_with("moto"): # moto:faucon,criquet : roues levées, chutes, figures, moto relevée
		for id: String in (quoi.get_slice(":", 1).split(",") if ":" in quoi else PackedStringArray(["faucon", "criquet", "libellule"])): await _moto(id, a + dv * 40.0 + Vector3.UP * 0.4, yaw)
	if quoi.begins_with("skis"): await _skis(); print("durée %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0)); get_tree().quit(); return # le Blizzard sur la vraie neige : temps en l'air, hauteur, tenue
	if "bosse" in quoi: # relief : plaines, dunes, neige, forêt
		for e: Array in [["kairos", -200, 700, 0.5], ["titan", 2700, 1100, 1.0], ["criquet", 2700, 900, 2.0], ["scarabee", 2900, 1300, 3.0], ["mistral", 250, 600, 1.0], ["selene", 100, 700, 2.6], ["nomade", -1500, -1500, 0.4]]:
			var p := Vector3(e[1], World.height(e[1], e[2]) + 1.0, e[2]); var v := _v(e[0], p, e[3]); await _att(1.0); var vmax := 0.0; var amax := 0.0; var ret := 0; v.gaz = 1.0
			for i in 12 * 120:
				await get_tree().physics_frame; v.dir = sin(i * 0.004) * 0.5; vmax = maxf(vmax, v.vit); amax = maxf(amax, v.air); if v.global_basis.y.y < 0.3: ret += 1
				if v.global_position.y < World.height(v.global_position.x, v.global_position.z) - 1.5: print("  SOUS LE SOL ", e[0], " ", v.global_position); break
			if v.global_position.distance_to(p) < 60.0: # arrêtée tôt : contre quoi ?
				var esp := v.get_world_3d().direct_space_state; for h: float in [0.4, 0.9]: var r := esp.intersect_ray(PhysicsRayQueryParameters3D.create(v.global_position + Vector3.UP * h, v.global_position + Vector3.UP * h - v.global_basis.z * 5.0, 0xFFFFFFFF, [v.get_rid()])); print("  %s bute à %.1f m de haut sur %s, pente %.0f°" % [e[0], h, (str(r.collider.name) + " à %.1f m" % v.global_position.distance_to(r.position)) if r else "rien", rad_to_deg(asin(-v.global_basis.z.y))])
			print("%-9s relief : vmax %d km/h, saut %.1f s, retourné %.1f s, trajet %d m, dégâts %.2f, droit %.2f" % [e[0], vmax * 3.6, amax, ret / 120.0, p.distance_to(v.global_position), v.degats, v.global_basis.y.y]); _fin(v)
	if "air" in quoi and not "carac" in quoi:
		for id: String in ["alize", "martinet", "foudre", "cormoran"]:
			var p := a + dv * 40.0 + Vector3(0, 1.2, 0); var v := _v(id, p, yaw); if id == "cormoran": v.poser(Vector3(1500, 2.0, 3700), PI)
			await _att(1.0); v.gaz = 1.0; var t := 0.0; var y0 := v.global_position.y; var dec := 0.0
			while t < 26.0:
				await get_tree().physics_frame; t += 1.0 / 120.0; v.gaz = 1.0 if v.spool < 1.0 else 0.0; var vd := 66.0 if v.d.has("jet") else v.vtop * 0.30; v.tang = 0.5 if v.vit > vd * 1.02 and asin(-v.global_basis.z.y) < 0.22 else 0.0
				if dec == 0.0 and v.global_position.y > y0 + 4.0: dec = t
			var h1 := v.global_position.y - y0; var v1 := v.vit * 3.6; v.tang = 0.0; v.roul = 0.6; await _att(1.0); v.roul = 0.0; var ba := rad_to_deg(asin(v.global_basis.x.y)); var c0 := v.global_basis.z; v.aide = 0.0; await _att(4.0); v.aide = 1.0; var tour := rad_to_deg(c0.angle_to(v.global_basis.z)); await _att(6.0)
			print("%-9s décolle à %.1f s, +%d m à 26 s, %d km/h ; incliné %.0f°, tourne de %.0f° en 4 s ; se remet droit : roulis %.0f° tangage %.0f°, alt %d" % [id, dec, h1, v1, ba, tour, rad_to_deg(asin(v.global_basis.x.y)), rad_to_deg(asin(-v.global_basis.z.y)), v.global_position.y]); _fin(v)
		for id: String in ["colibri", "condor", "zephyr", "chronos"]:
			var p := a + dv * 40.0 + Vector3(0, 1.0, 0); var v := _v(id, p, yaw); if id == "chronos": v.voler(true)
			await _att(3.0); var y0 := v.global_position.y; v.monte = 1.0; await _att(5.0); v.monte = 0.0; var h1 := v.global_position.y - y0; v.gaz = 1.0; await _att(8.0); var v1 := v.vit * 3.6; var h2 := v.global_position.y - y0; v.dir = 1.0; await _att(2.0); var ro := rad_to_deg(asin(v.global_basis.x.y)); v.dir = 0.0; v.gaz = 0.0; v.frein = 0.6; await _att(4.0); v.frein = 0.0; await _att(2.0); var v2 := v.vit * 3.6; v.monte = -1.0; await _att(10.0); v.monte = 0.0; await _att(2.0)
			print("%-9s monte de %d m en 5 s, %d km/h (alt +%d), virage penché %.0f°, ralenti %d km/h, posé à %.1f m du sol, droit %.2f" % [id, h1, v1, h2, ro, v2, v.global_position.y - World.height(v.global_position.x, v.global_position.z), v.global_basis.y.y]); _fin(v)
	if "eau" in quoi:
		for id: String in ["ecume", "raie", "riviera", "lame", "aero", "nautile"]:
			var v := _v(id, Vector3(1500, 0.6, 3750), PI); await _att(3.0); var y0 := v.global_position.y; var up0 := v.global_basis.y.y; v.gaz = 1.0; await _att(12.0); var v1 := v.vit * 3.6; var pi := rad_to_deg(asin(-v.global_basis.z.y)); v.dir = 1.0; await _att(2.5); var ro := rad_to_deg(asin(v.global_basis.x.y)); var gy := v.angular_velocity.y; v.dir = 0.0; v.gaz = 0.0; await _att(4.0); var s := ""
			if id == "nautile": v.monte = -1.0; await _att(3.0); s = "plongée à %.1f m (fond %.1f)" % [v.global_position.y, World.height(v.global_position.x, v.global_position.z)]; v.monte = 1.0; await _att(6.0); s += ", surface %.1f" % v.global_position.y
			print("%-9s flotte à %.2f m, droit %.2f ; %d km/h, cabré %.0f° ; virage roulis %.0f° %.2f rad/s ; arrêt %d km/h, droit %.2f %s" % [id, y0, up0, v1, pi, ro, gy, v.vit * 3.6, v.global_basis.y.y, s]); _fin(v)
	if "carac" in quoi: # caractère de chaque véhicule : carac:mistral,brutus
		var J1 := Vector3(-2246.6, 119.9, 2121.6); for id: String in quoi.get_slice(":", 1).split(","):
			var p0 := a + dv * 60.0 + Vector3(0, 0.55, 0); var v := _v(id, p0, yaw); var bas := v.wp.size(); var osc := 0.0; var cale := 0.0
			for i in 240: await get_tree().physics_frame; if i > 30 and absf(v.linear_velocity.y) > 0.05: cale = i / 120.0
			v.gaz = 1.0; var t := 0.0; var cab := 0.0
			while v.vit < 27.78 and t < 16.0: await get_tree().physics_frame; t += 1.0 / 120.0; cab = maxf(cab, rad_to_deg(asin(clampf(-v.global_basis.z.y, -1.0, 1.0))))
			v.poser(p0 + dv * 40.0, yaw); v.linear_velocity = dv * 27.78; v.gaz = 0.3; await _att(0.7); v.gaz = 0.0; v.frein = 1.0; var d0 := v.global_position; var plo := 0.0; var tf := 0.0
			while v.vit > 0.6 and tf < 9.0: await get_tree().physics_frame; tf += 1.0 / 120.0; plo = minf(plo, rad_to_deg(asin(clampf(-v.global_basis.z.y, -1.0, 1.0))))
			var df := v.global_position.distance_to(d0); v.frein = 0.0; v.poser(p0 + dv * 40.0, yaw); v.linear_velocity = dv * 27.78; v.gaz = 0.35; await _att(0.7); v.dir = 1.0; var Y: Array[float] = []; var rou := 0.0; var gm := 0.0
			for i in 168: await get_tree().physics_frame; Y.append(absf(v.angular_velocity.y)); rou = maxf(rou, absf(rad_to_deg(asin(clampf(v.global_basis.x.y, -1.0, 1.0))))); if i > 60: gm = maxf(gm, Y[-1] * v.linear_velocity.length() / 9.81)
			var rep := 0; while rep < 167 and Y[rep] < Y[167] * 0.63: rep += 1
			var dv1 := absf(rad_to_deg(v.derive)); v.dir = 0.0; v.poser(p0 + dv * 40.0, yaw); v.linear_velocity = dv * 22.0; v.gaz = 0.5; await _att(0.7); v.dir = 1.0; v.main = 1.0; await _att(0.75); var e1 := absf(rad_to_deg(v.derive)); v.main = 0.0; v.gaz = 1.0; v.dir = 0.35; await _att(0.8); var e2 := absf(rad_to_deg(v.derive)); await _att(0.8); var e3 := absf(rad_to_deg(v.derive)); var vs := v.vit * 3.6
			v.dir = 0.0; v.poser(p0 + dv * 40.0, yaw); v.linear_velocity = dv * 13.0; v.gaz = 0.3; await _att(0.6); v.gaz = 1.0; v.dir = 0.75; await _att(1.6); var pu := absf(rad_to_deg(v.derive))
			v.dir = 0.0; v.gaz = 0.4; v.poser(p0 + dv * 40.0, yaw); var mur := StaticBody3D.new(); var cs := CollisionShape3D.new(); var bo := BoxShape3D.new(); bo.size = Vector3(1.0, 6.0, 60.0); cs.shape = bo; mur.add_child(cs); main.add_child(mur); var cote := dv.cross(Vector3.UP); mur.global_transform = Transform3D(Basis(Vector3.UP, yaw + 0.42), p0 + dv * 90.0 + cote * 3.0); v.linear_velocity = dv * 25.0; var hm := 0.0; var pen := 0.0; v.set_meta("cmax", 0.0)
			for i in 330: await get_tree().physics_frame; hm = maxf(hm, v.global_position.y - p0.y + 0.5); pen = maxf(pen, rad_to_deg(acos(clampf(v.global_basis.y.y, -1.0, 1.0))))
			var vm := v.linear_velocity.length() * 3.6; var cap := rad_to_deg(wrapf(v.global_rotation.y - yaw, -PI, PI)); mur.queue_free(); v.gaz = 0.0; main.sol.force(J1); v.poser(J1, 1.898); await _att(1.5); var g0 := v.global_position; await _att(3.0); var rec := v.global_position.distance_to(g0)
			print("%-10s 0-100 %.1f cabre %.1f | frein %.0f m plonge %.1f | volant %.2f s virage %.2f g roulis %.1f dérive %.0f | main %.0f° %.0f° %.0f° à %.0f km/h, gaz %.0f° | mur %.0f km/h cap %.0f° haut %.1f penche %.0f° choc %.0f | cale %.2f s | côte %.2f m" % [id, t, cab, df, plo, rep / 120.0, gm, rou, dv1, e1, e2, e3, vs, pu, vm, cap, hm, pen, v.get_meta("cmax", 0.0), cale, rec]); _fin(v)
	if "droit" in quoi: # droit:mistral,brutus : volant lâché, la voiture garde-t-elle son cap ? Seule, après un petit coup de volant, puis après un gros choc
		for id: String in quoi.get_slice(":", 1).split(","):
			for v0: float in [14.0, 33.0, 55.0]:
				var o := ""
				for cas: String in ["seule", "coup", "dévers", "choc"]:
					var v := _v(id, a + dv * 60.0 + Vector3(0, 0.55, 0), yaw, v0); v.gaz = 0.4; await _att(0.8)
					var pla: StaticBody3D = null
					if cas == "dévers": # chaussée penchée de 4 % vers la droite
						pla = StaticBody3D.new(); pla.collision_layer = 17; var cs := CollisionShape3D.new(); var bo := BoxShape3D.new(); bo.size = Vector3(300.0, 2.0, 900.0); cs.shape = bo; pla.add_child(cs); main.add_child(pla); pla.global_transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, -0.04), a + dv * 300.0 + Vector3(0, 60.0, 0)); v.poser(a + dv * 60.0 + Vector3(0, 61.6, 0), yaw); v.linear_velocity = dv * v0; await _att(1.0)
					if cas == "coup": v.dir = 0.35; await _att(0.25); v.dir = 0.0; await _att(0.1)
					if cas == "choc": # un mur pris de travers à 80 km/h, puis on repart
						var mur := StaticBody3D.new(); var cs := CollisionShape3D.new(); var bo := BoxShape3D.new(); bo.size = Vector3(6.0, 6.0, 1.0); cs.shape = bo; mur.add_child(cs); main.add_child(mur); mur.global_transform = Transform3D(Basis(Vector3.UP, yaw), a + dv * 90.0 + dv.cross(Vector3.UP) * 3.6)
						v.poser(a + dv * 80.0 + Vector3(0, 0.55, 0), yaw); v.linear_velocity = dv * 22.0; await _att(1.0); mur.queue_free(); await _att(2.5); v.poser(a + dv * 60.0 + Vector3(0, 0.55, 0), yaw); v.linear_velocity = dv * v0; await _att(0.8)
					var c0 := v.global_rotation.y; var p0 := v.global_position; var f0 := -v.global_basis.z; var ch := 0; var der := 0.0; var wm := 0.0; var rm := 0.0; var fin := 0.0
					for i in 480:
						await get_tree().physics_frame; v.gaz = clampf((v0 - v.vit) * 0.5 + 0.2, 0.0, 1.0); var wy := v.angular_velocity.y
						if absf(wy) > 0.004 and signf(wy) != der: ch += int(der != 0.0); der = signf(wy)
						if absf(wy) > 0.01: fin = i / 120.0
						if i > 60: wm = maxf(wm, absf(wy)); rm = maxf(rm, absf(rad_to_deg(asin(clampf(v.global_basis.x.y, -1.0, 1.0)))))
					o += "  | %s : cap %+.1f°, écart %+.1f m, %d va-et-vient, calme à %.1f s, lacet %.3f, roulis %.2f°" % [cas, rad_to_deg(wrapf(v.global_rotation.y - c0, -PI, PI)), (v.global_position - p0).dot(f0.cross(Vector3.UP)), ch, fin, wm, rm]; _fin(v); if pla: pla.queue_free()
					await _att(0.1)
				print("%-9s %3.0f km/h%s" % [id, v0 * 3.6, o])
	if "frein_main" in quoi: # frein_main:mistral,brutus : la voiture tourne-t-elle vraiment quand on tire le frein à main, gaz ouverts ?
		for id: String in quoi.get_slice(":", 1).split(","):
			for v0: float in [15.0, 25.0, 38.0]:
				var o := ""
				for fm: float in [0.0, 1.0]:
					var v := _v(id, a + dv * 160.0 + Vector3(0, 0.55, 0), yaw, v0); v.gaz = 0.5; await _att(0.5); v.gaz = 1.0; v.dir = 1.0; v.main = fm; var r := ""; var d0 := v.linear_velocity; var tr := 0.0; var p0 := v.global_position
					for i in 4:
						for k in 60: await get_tree().physics_frame; tr += rad_to_deg(d0.signed_angle_to(v.linear_velocity, Vector3.DOWN)); d0 = v.linear_velocity
						r += " %.0f°(%.0f)" % [tr, absf(rad_to_deg(v.derive))]
					var q := (v.global_position - p0); o += "  | %s :%s, avance %.0f m, écart %.0f m, fin %.0f km/h" % ["frein à main" if fm > 0.0 else "volant seul", r, q.dot(dv), absf(q.cross(dv).y), v.linear_velocity.length() * 3.6]; _fin(v); await _att(0.1)
				print("%-9s %.0f km/h%s" % [id, v0 * 3.6, o])
	if "glisse" in quoi: # glisse:brutus,vesta : départs sans frein à main, tenue, bascule d'un côté à l'autre, sortie
		for id: String in quoi.get_slice(":", 1).split(","):
			for cas: String in ["frein", "lever", "appel", "tape", "bascule", "calme"]:
				var v := _v(id, a + dv * 160.0 + Vector3(0, 0.55, 0), yaw, 25.0); v.gaz = 0.6; await _att(0.4); var r := ""; var mx := 0.0; v.gaz = 1.0
				match cas:
					"frein": v.dir = 1.0; v.gaz = 0.0; v.frein = 0.8; await _att(0.45); v.frein = 0.0
					"lever": v.dir = 1.0; await _att(0.5); v.gaz = 0.0; await _att(0.4)
					"appel": v.dir = -1.0; await _att(0.55); v.dir = 1.0; v.gaz = 0.2; await _att(0.45)
					"tape", "bascule": v.dir = 1.0; v.main = 1.0; await _att(0.35); v.main = 0.0
					"calme": v.dir = 0.6; v.gaz = 0.5; await _att(0.45)
				if cas != "calme": v.gaz = 0.9; v.dir = 0.5
				for i in 4: await _att(0.4); r += " %.0f°" % rad_to_deg(v.derive); mx = maxf(mx, absf(v.derive))
				if cas == "bascule": v.dir = -1.0; r += " | bascule"; for i in 5: await _att(0.25); r += " %.0f°" % rad_to_deg(v.derive)
				var vf := v.vit * 3.6; v.dir = 0.0; v.gaz = 0.0; var su := v.surface; var pi := ""; for i in 5: await _att(0.18); pi += " %.0f°" % rad_to_deg(v.derive)
				print("%-9s %-8s%s | %.0f km/h sol %d>%d, sortie%s, chocs %d" % [id, cas, r, vf, su, v.surface, pi, v.get_meta("chocs", 0)]); _fin(v); await _att(0.1)
	if "accident" in quoi: # accident:mistral,brutus : choc de face dans une voiture arrêtée, puis dans un mur, accélérateur enfoncé
		for id: String in quoi.get_slice(":", 1).split(","):
			for cas: Array in [["voiture", 14.0], ["voiture", 28.0], ["mur", 14.0], ["mur", 28.0]]:
				var p0 := a + dv * 160.0 + Vector3(0, 0.55, 0); var v := _v(id, p0, yaw); var o: Vehicule = null; var mur := StaticBody3D.new()
				if cas[0] == "voiture": o = _v("solane", p0 + dv * 22.0 + dv.cross(Vector3.UP) * 0.4, yaw); o.joueur = false; o.main = 1.0
				else: var cs := CollisionShape3D.new(); var bo := BoxShape3D.new(); bo.size = Vector3(60.0, 6.0, 1.0); cs.shape = bo; mur.add_child(cs); main.add_child(mur); mur.global_transform = Transform3D(Basis(Vector3.UP, yaw), p0 + dv * 20.0)
				await _att(0.8); v.linear_velocity = dv * float(cas[1]); v.gaz = 1.0; v.set_meta("cmax", 0.0); var t := 0; while v.get_meta("cmax") < 0.9 and t < 300: await get_tree().physics_frame; t += 1
				var r := ""; for x: float in [0.1, 0.4, 0.5, 1.0, 2.0]: await _att(x); r += " %.0f" % (v.vit * 3.6)
				print("%-9s %s à %.0f km/h : vitesse après 0,1 0,5 1 2 4 s :%s | force %.1f, dégâts %.2f, bosses %d%s" % [id, cas[0], cas[1] * 3.6, r, v.get_meta("cmax"), v.degats, v.m.nb, "" if o == null else " | autre : dégâts %.2f, poussée de %.0f m" % [o.degats, o.global_position.distance_to(p0 + dv * 22.0)]]); _fin(v); if o: _fin(o)
				mur.queue_free(); await _att(0.1)
	print("durée %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0)); get_tree().quit()
func _tour(moi: int, nb: int, seule: String) -> void: ## une voiture parcourt chaque route dans les deux sens, sur sa voie ; signale chocs, secousses, chutes et blocages
	var L: Array = []; var R: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/roads.json"))
	for r: Dictionary in R:
		if seule != "" and r.id != seule: continue
		for sens in (1 if r.has("br") or r.has("rond") else 2): # bretelles et ronds-points : sens unique
			var B := PackedVector3Array(); for q: Array in r.p: B.append(Vector3(q[0], q[1], q[2]))
			if sens: B.reverse()
			for bout in 2: # départ et arrivée à 5 m du bout
				var d0 := B[1] - B[0]; if d0.length() > 6.0: B[0] += d0.normalized() * 5.0
				B.reverse()
			var V := PackedVector3Array(); var s := 0.0; var piste: bool = r.t == "dirt"; var sent: bool = r.has("sent"); var e: float = 6.65 if r.has("dc") else 0.0 if sent or r.has("br") or r.has("rond") else float(r.w) * (0.12 if piste else 0.25); var genre := "criquet" if sent else "nomade" if piste else "mistral"
			for i in B.size():
				var d := B[mini(i + 1, B.size() - 1)] - B[maxi(i - 1, 0)]; d.y = 0.0; V.append(B[i] + d.normalized().cross(Vector3.UP) * e); if i: s += B[i].distance_to(B[i - 1])
				if s > 1100.0 or (i == B.size() - 1 and V.size() > 3): L.append([r.id + ("<" if sens else ">"), V, piste, s, genre, 32.0 if r.has("dc") else 7.0 if sent else 9.0 if r.has("rond") else 16.0 if piste else 25.0]); V = PackedVector3Array([V[V.size() - 1]]); s = 0.0
	var file: Array = []; for i in L.size(): if i % nb == moi: file.append(L[i])
	var act: Array = []; var vu := {}; var km := 0.0; var tt := 0
	while not file.is_empty() or not act.is_empty():
		while act.size() < 6 and not file.is_empty():
			var j: Array = file.pop_front(); var W: PackedVector3Array = j[1]; var d := W[1] - W[0]; var v := _v(j[4], W[0] + Vector3(0, 0.7, 0), atan2(-d.x, -d.z)); v.joueur = false; v.collision_layer = 0; v.collision_mask = 1 | 4
			var p := Pilote.neuf(v, W, false, 0.7); p.vmax = j[5]; var o := {v = v, p = p, n = j[0], t = 0.0, y = 0.0, c = 0.0, r = 0, lim = 30.0 + j[3] / (3.0 if j[5] < 10.0 else 5.0)}; v.choc.connect(func(f: float, _q: Vector3) -> void: o.c = maxf(o.c, f)); act.append(o); km += j[3] / 1000.0
		await get_tree().physics_frame; tt += 1
		for o: Dictionary in act.duplicate():
			var v: Vehicule = o.v; var p: Pilote = o.p; o.t += 1.0 / 120.0; var g := v.global_position; var q := p.pt(p.i); var f := ""
			if tt % 4 == 0: var vy := v.linear_velocity.y; if o.t > 1.5 and absf(vy - o.y) > 2.2: f = "secousse %.1f" % absf(vy - o.y)
			if tt % 4 == 0: o.y = v.linear_velocity.y
			if o.t > 1.5 and o.c > 2.5: f = "choc %.1f" % o.c
			o.c = 0.0
			if g.y < q.y - 2.5: f = "chute %.1f m" % (q.y - g.y)
			if v.global_basis.y.y < 0.4: f = "retournée"
			if p.rattrapages > o.r: o.r = p.rattrapages; f = "bloquée ou sortie"
			if o.t > o.lim: f = "TROP LONG"
			if f != "": var k := "%s %s %d %d" % [o.n, f.get_slice(" ", 0), g.x / 25.0, g.z / 25.0]; if not vu.has(k): vu[k] = 1; print("DEFAUT %-14s %-20s %s à %d km/h, %.1f m de sa voie" % [o.n, f, g.round(), v.vit * 3.6, Vector2(g.x - q.x, g.z - q.z).length()])
			if p.fini or o.t > o.lim: act.erase(o); _fin(v)
	print("TOUR %d/%d : %.1f km parcourus, %d défauts" % [moi, nb, km, vu.size()])
func _moto(id: String, p: Vector3, yaw: float) -> void:
	for cas: String in ["dose", "gourmand", "avant", "avant fort", "virage", "virage freiné", "freinage droit", "arriere glisse", "salto", "salto rate", "plane", "couchee", "bosse", "arret"]:
		var saut := cas in ["salto", "salto rate", "plane", "couchee", "bosse"]; var v := _v(id, p, yaw, 0.0 if cas == "arret" else (8.0 if cas in ["dose", "gourmand"] else 24.0)); v.solide = false; var ch := [""]; var fi := [""]; v.chute_moto.connect(func(s: String) -> void: ch[0] = s; v.joueur = false; v.main = 1.0); v.figure.connect(func(n: String, q: String) -> void: fi[0] += n + " (" + q + ") "); await _att(0.4 if cas != "arret" else 1.5)
		if saut: v.linear_velocity += Vector3.UP * 10.0
		var am := 0.0; var rl := 0.0; var tt := 0.0; var chute := 0.0; var d := 0.0; var cote := 0.0; var vit0 := v.vit; var p0 := v.global_position; var der := 0.0; var bas := 9.0
		for i in int(120 * 7.0):
			await get_tree().physics_frame; tt += 1.0 / 120.0
			if v.joueur:
				var h: float = v.dr.ang if v.dr else 0.0
				match cas:
					"dose": v.tang = 1.0 if h < 0.35 and tt < 3.5 else 0.0; v.gaz = (1.0 if h < 0.75 else 0.2) if tt < 3.5 else 0.0
					"gourmand": v.tang = 1.0; v.gaz = 1.0
					"avant": v.tang = -1.0 if h > -0.3 and tt < 0.9 else 0.0; v.frein = 0.8 if tt < 0.9 else 0.0
					"avant fort": v.tang = -1.0; v.frein = 1.0
					"virage": v.dir = 1.0; v.gaz = 0.5
					"virage freiné": v.dir = 1.0; v.gaz = 0.0 if tt > 1.2 else 0.5; v.frein = 1.0 if tt > 1.2 else 0.0
					"freinage droit": v.frein = 1.0
					"arriere glisse": v.dir = 0.7; v.main = 1.0 if tt < 1.0 else 0.0
					"salto": v.tang = 1.0 if v.air > 0.12 and v.dr.salto < 5.0 else 0.0
					"salto rate": v.tang = 1.0 if v.air > 0.12 and v.dr.salto < 2.2 else (0.21 if v.air > 0.0 else 0.0)
					"plane": v.main = 1.0 if v.air > 0.2 and tt < 1.3 else 0.0
					"couchee": v.dir = 1.0 if v.air > 0.0 and tt < 0.9 else 0.0
			var B := v.global_basis; var pi := rad_to_deg(asin(clampf(-B.z.y, -1.0, 1.0))); am = pi if absf(pi) > absf(am) else am; rl = maxf(rl, rad_to_deg(asin(clampf(absf(B.x.y), 0.0, 1.0)))); der = maxf(der, absf(v.derive)); bas = minf(bas, v.global_position.y - World.height(v.global_position.x, v.global_position.z))
			if ch[0] != "" and chute == 0.0: chute = tt; p0 = v.global_position; cote = v.vit
			if chute > 0.0 and tt > chute + 5.0: break
		var s := "%-9s %-15s tangage max %4.0f°, penchée max %3.0f°, dérive %.0f°, plus bas %.2f, fin %3d km/h" % [id, cas, am, rl, rad_to_deg(der), bas, v.linear_velocity.length() * 3.6]
		if fi[0] != "": s += " | " + fi[0]
		if chute > 0.0:
			s += " | CHUTE %s à %.1f s et %d km/h, glisse %.0f m, à plat %.2f, dégâts %.2f" % [ch[0], chute, cote * 3.6, p0.distance_to(v.global_position), v.global_basis.y.y, v.degats]; v.dr.relever(); v.joueur = true; v.main = 0.0; v.frein = 0.0; v.gaz = 0.0; v.tang = 0.0; v.dir = 0.0; await _att(1.6); s += ", relevée : droit %.2f" % v.global_basis.y.y; v.gaz = 0.6; await _att(2.0); s += ", repart à %d km/h" % (v.vit * 3.6)
		print(s); _fin(v)
func _haut(v: Vehicule) -> float: return v.global_position.y - maxf(World.height(v.global_position.x, v.global_position.z), World.water_y(v.global_position.x, v.global_position.z))
func _avaries(quel: String) -> void:
	Vehicule.solide = false; var vent := Avaries.vent
	if quel in ["", "avaries", "helico"]:
		for id: String in ["colibri", "condor"]:
			for cas: String in ["toit", "panne subie", "panne amortie", "queue", "vent"]:
				var p := Vector3(167.4, 176.0, 2431.4) if cas == "toit" else Vector3(-200, World.height(-200, 700) + 60.0, 700); var v := _v(id, p, 0.0); v.spool = 1.0; v.figure.connect(func(_a: String, _b: String) -> void: pass); var dit := [""]; v.avarie.connect(func(a: String, _b: String) -> void: dit[0] += a + " "); Avaries.vent = Vector3(9, 0, 0) if cas == "vent" else Vector3.ZERO
				if cas.begins_with("panne"): v.degats = 0.8
				await _att(0.2); if cas == "queue": v.ava.touche(Vector3(0, 0.5, float(v.d.l) * 0.45), 9.0)
				var ch := 0.0; var tt := 0.0; var p0 := v.global_position; var lac := 0.0; var pose := 0.0; var vy_ := 0.0
				while tt < 16.0:
					await get_tree().physics_frame; tt += 1.0 / 120.0; var h := v.ava.sol_sous(v.global_position); if v.au_sol == 0: vy_ = v.linear_velocity.y
					lac += absf(v.angular_velocity.y) / 120.0
					match cas:
						"toit": v.monte = -1.0
						"panne amortie": v.monte = 1.0 if h < 14.0 else 0.0
					if v.au_sol > 0 and pose == 0.0: pose = tt; print("    touche à %.1f m/s" % vy_); ch = float(v.get_meta("cmax", 0.0))
					if pose > 0.0 and tt > pose + 1.5: break
				print("%-8s %-14s posé à %.1f s, haut %.1f m (terrain %.1f), choc %.0f, droit %.2f, dégâts %.2f, dérive %.0f m, a tourné de %.0f° | %s" % [id, cas, pose, v.ava.sol_sous(v.global_position), _haut(v), float(v.get_meta("cmax", ch)), v.global_basis.y.y, v.degats, Vector2(v.global_position.x - p0.x, v.global_position.z - p0.z).length(), rad_to_deg(lac), dit[0]]); _fin(v)
	if quel in ["", "avaries", "avion"]:
		for id: String in ["alize", "foudre"]:
			for cas: String in ["calme", "vent", "tousse", "panne", "aile", "aile tenue"]:
				var p := Vector3(-1500, 700, 1500); var v := _v(id, p, 0.0, 62.0 if id == "alize" else 110.0); v.spool = 0.8; Avaries.vent = Vector3(10, 0, 0) if cas == "vent" else Vector3.ZERO; v.degats = {"tousse": 0.55, "panne": 0.8}.get(cas, 0.0); await _att(0.1); if cas.begins_with("aile"): v.ava.aile = 0.4
				var ro := 0.0
				for i in 12 * 120: await get_tree().physics_frame; ro = maxf(ro, absf(rad_to_deg(atan2(v.global_basis.x.y, v.global_basis.y.y)))); if cas == "aile tenue": v.dir = clampf(v.global_basis.x.y * 3.0, -1.0, 1.0)
				print("%-8s %-10s en 12 s : avance %d m, dérive %d m, altitude %+d m, %d km/h, roulis max %.0f°, moteur %.2f, droit %.2f" % [id, cas, p.z - v.global_position.z, v.global_position.x - p.x, v.global_position.y - p.y, v.vit * 3.6, ro, v.ava.moteur, v.global_basis.y.y]); _fin(v)
	if quel == "sonde": # coupe du port : ce que rencontrent des rayons verticaux
		var dv := Vector3(-170, 0, 168).normalized(); var n := Vector3(-dv.z, 0, dv.x); var vb := _v("ecume", Vector3(-600, 0.6, 3380), 0.0); await _att(2.0); vb.freeze = true; var es := main.get_world_3d().direct_space_state
		for u in range(30, 200, 5):
			var l := "%3d " % u
			for k in range(-14, 15): var o := Vector3(-436, 6, 3352) + dv * float(u) + n * float(k); var h := es.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + Vector3.DOWN * 7.0, 0xFFFFFFFF, [vb.get_rid()])); l += "  . " if h.is_empty() else "%4.1f" % h.position.y
			print(l)
	if quel in ["", "avaries", "bateau"]:
		for id: String in ["riviera", "lame", "ecume"]:
			for cas: String in ["sain", "voie d'eau", "vent"]:
				var v := _v(id, Vector3(1500, 0.6, 3750), PI); Avaries.vent = Vector3(9, 0, 0) if cas == "vent" else Vector3.ZERO; v.degats = 0.7 if cas == "voie d'eau" else 0.0; await _att(1.0); var y0 := 0.0; var p0 := v.global_position; var plein := 0.0
				for i in 30 * 120: await get_tree().physics_frame; v.gaz = float(i > 20 * 120) if cas != "vent" else 0.0; y0 += (v.global_position.y - World.vague(v.global_position.x, v.global_position.z)) / 3600.0; if plein == 0.0 and v.ava.eau > 0.98: plein = i / 120.0
				print("%-8s %-10s flotte à %.2f m, eau %.2f (pleine à %.0f s), %d km/h, dérive %d m, droit %.2f" % [id, cas, y0, v.ava.eau, plein, v.vit * 3.6, v.global_position.x - p0.x, v.global_basis.y.y]); _fin(v)
		var dv := Vector3(-606 + 436, 0, 3520 - 3352).normalized(); var n := Vector3(-dv.z, 0, dv.x)
		for k: Array in [[85.0, 1.0], [85.0, -1.0], [110.0, 1.0], [140.0, -1.0]]:
			var c: Vector3 = Vector3(-436, 0.6, 3352) + dv * float(k[0]) + n * float(k[1]) * 4.6; var v := _v("riviera", c, atan2(-dv.x, -dv.z)); Avaries.vent = n * float(k[1]) * 9.0; var dit := [""]; v.avarie.connect(func(a: String, _b: String) -> void: dit[0] += a + " "); await _att(1.0)
			await _att(5.0); var a := v.global_position; await _att(10.0); var b := v.global_position; v.gaz = 1.0; await _att(3.0)
			print("quai %s : %s bouge de %.2f m en 10 s, écart %.1f, repart à %d km/h, eau dessous %.1f m, dégâts %.2f" % [k, dit[0], a.distance_to(b), absf((b - Vector3(-436, 0, 3352)).dot(n)), v.vit * 3.6, -World.height(c.x, c.z), v.degats]); _fin(v)
	Avaries.vent = vent
