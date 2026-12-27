class_name Film extends Node
## Banc visuel du jeu en mouvement : --film=liste.json ([{n, veh, route, s, sens, tod, cover, rain, cam, t:[...], v0, vmax, yaw, script}])
var file := ""
var main: Node3D
func _ready() -> void: _run.call_deferred()
func _run() -> void:
	var L: Array = JSON.parse_string(FileAccess.get_file_as_string(file)); var W := OS.get_environment("WIN").split("x"); get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(int(W[0]), int(W[1])) if W.size() == 2 else Vector2i(1280, 720); main.atmos.speed = 0.0; Reseau.init(); Cmd.init()
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	for s: Dictionary in L:
		var at: Atmos = main.atmos; at.tod = s.get("tod", 17.5); at.cover = s.get("cover", 0.4); at.rain = s.get("rain", 0.0); at.storm = at.rain * 0.8; var v := Vehicule.neuf(s.veh); main.add_child(v); main.sol.foyers.append(v); var p: Vector3; var yw := 0.0; var pi: Pilote
		if s.has("route"):
			var P: PackedVector3Array = Reseau.R[s.route].p.duplicate(); if s.get("sens", 1) < 0: P.reverse()
			var k := 0; var d := 0.0
			while d < s.get("s", 100.0) and k < P.size() - 2: d += P[k].distance_to(P[k + 1]); k += 1
			p = P[k] + Vector3(0, 0.6, 0); var q := P[k + 1] - P[k]; yw = atan2(-q.x, -q.z); main.sol.force(p); v.poser(p, yw); v.linear_velocity = -v.global_basis.z * s.get("v0", 25.0); pi = Pilote.neuf(v, P, s.route == "circuit", s.get("niv", 0.8)); pi.vmax = s.get("vmax", 999.0); pi.ecart = s.get("ecart", 2.2); pi.ecart_c = pi.ecart
		else: p = Vector3(s.p[0], s.p[1] + maxf(World.height(s.p[0], s.p[2]), World.water_y(s.p[0], s.p[2])), s.p[2]); yw = s.get("yaw", 0.0); main.sol.force(p); v.poser(p, yw); v.linear_velocity = -v.global_basis.z * s.get("v0", 0.0); if v.c.vol or s.get("vol", 0): v.voler(true)
		v.joueur = true; v.spool = 0.8; for c: String in s.get("cmd", {}): v.set(c, s.cmd[c])
		if s.has("c1"): v.m.teinte(Color(s.c1), Color(v.c.c2), v.c.metal)
		var cam: CamJeu = main.cam; cam.fixe = false; cam.mode = s.get("cam", 0); cam.suivre(v); cam.yaw = s.get("oeil", 0.0); if s.get("oeil", 0.0) != 0.0: cam.repos = -99.0
		await get_tree().process_frame; main.on_shot(s); var t := 0.0; var n := 0; var T: Array = s.get("t", [3.0]); var mxg := 0.0; var sg := 0.0; var ng := 0
		while n < T.size():
			await get_tree().physics_frame; t += 1.0 / 120.0; if s.has("oeil"): cam.repos = -9.0
			var g := RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()); mxg = maxf(mxg, g); sg += g; ng += 1
			if t >= T[n]:
				await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s_%d.png" % [String(s.out).get_basename(), n]); n += 1
		print("%s : %d km/h, gpu moyen %.1f ms max %.1f, dessins %d, tri %.1f M, processus %.1f ms physique %.1f ms, dégâts %.2f" % [s.n, v.vit * 3.6, sg / maxi(ng, 1), mxg, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, v.degats]); main.sol.foyers.erase(v); v.queue_free()
	get_tree().quit()
