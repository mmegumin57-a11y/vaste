class_name Essai extends Node
## Banc d'essai automatique de la physique (sans affichage) : --essai=route|air|eau
var quoi := ""
var main: Node3D
var T := 0.0
var pil: Array[Dictionary] = []
func _ready() -> void: _run.call_deferred()
func _v(id: String, p: Vector3, yaw: float, v0 := 0.0) -> Vehicule:
	var v := Vehicule.neuf(id); main.add_child(v); main.sol.foyers.append(v); main.sol.force(p); v.poser(p, yaw); v.joueur = true; v.linear_velocity = -v.global_basis.z * v0; v.choc.connect(func(f: float, _q: Vector3) -> void: v.set_meta("chocs", v.get_meta("chocs", 0) + 1); v.set_meta("cmax", maxf(v.get_meta("cmax", 0.0), f))); return v
func _att(s: float) -> void: for i in int(s * 120.0): await get_tree().physics_frame
func _fin(v: Vehicule) -> void: main.sol.foyers.erase(v); v.queue_free()
func _run() -> void:
	await get_tree().physics_frame; var J: Dictionary = main.vivant.J; var a := Vector3(J.piste.a[0], J.piste.a[1], J.piste.a[2]); var b := Vector3(J.piste.b[0], J.piste.b[1], J.piste.b[2]); var dv := (b - a).normalized(); var yaw := atan2(-dv.x, -dv.z); var t0 := Time.get_ticks_msec()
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
	if "trace" in quoi:
		var v := _v(quoi.get_slice(":", 1), a + dv * 60.0 + Vector3(0, 1.0, 0), yaw); await _att(1.0); v.gaz = 1.0
		for i in 26: await _att(0.25); print("%.2f s  v %.0f km/h  haut %.2f  roulis %.0f° tangage %.0f° lacet %.2f  comp %s sol %d  N %.2f rapport %d braq %.2f dérive %.2f choc %s" % [i * 0.25, v.vit * 3.6, v.global_position.y - a.y, rad_to_deg(asin(v.global_basis.x.y)), rad_to_deg(asin(-v.global_basis.z.y)), v.angular_velocity.y, str(v.comp.map(func(x: float) -> float: return snappedf(x, 0.01))), v.au_sol, v.regime, v.rapport, v.braq, v.derive, v.get_meta("cmax", 0.0)])
	if "bosse" in quoi: # relief : plaines, dunes, neige, forêt
		for e: Array in [["kairos", -200, 700, 0.5], ["titan", 2700, 1100, 1.0], ["criquet", 2700, 900, 2.0], ["scarabee", 2900, 1300, 3.0], ["mistral", 250, 600, 1.0], ["selene", 100, 700, 2.6], ["nomade", -1500, -1500, 0.4]]:
			var p := Vector3(e[1], World.height(e[1], e[2]) + 1.0, e[2]); var v := _v(e[0], p, e[3]); await _att(1.0); var vmax := 0.0; var amax := 0.0; var ret := 0; v.gaz = 1.0
			for i in 12 * 120:
				await get_tree().physics_frame; v.dir = sin(i * 0.004) * 0.5; vmax = maxf(vmax, v.vit); amax = maxf(amax, v.air); if v.global_basis.y.y < 0.3: ret += 1
				if v.global_position.y < World.height(v.global_position.x, v.global_position.z) - 1.5: print("  SOUS LE SOL ", e[0], " ", v.global_position); break
			print("%-9s relief : vmax %d km/h, saut %.1f s, retourné %.1f s, trajet %d m, dégâts %.2f, droit %.2f" % [e[0], vmax * 3.6, amax, ret / 120.0, p.distance_to(v.global_position), v.degats, v.global_basis.y.y]); _fin(v)
	if "air" in quoi:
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
	print("durée %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0)); get_tree().quit()
