class_name Shots extends Node
## Banc de captures : --shots=fichier.json ([{p:[x,y,z], t:[x,y,z], tod, cover, rain, fov, out}]) ; y relatif au sol si "g".
var file := ""
var main: Node3D

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var L: Array = JSON.parse_string(FileAccess.get_file_as_string(file)); var at: Atmos = main.atmos; at.speed = 0.0; get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(1280, 720) if OS.get_environment("WIN") == "" else Vector2i(int(OS.get_environment("WIN").split("x")[0]), int(OS.get_environment("WIN").split("x")[1]))
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	for s: Dictionary in L:
		var p := Vector3(s.p[0], s.p[1], s.p[2]); var t := Vector3(s.t[0], s.t[1], s.t[2])
		if s.get("g", true): p.y += maxf(World.height(p.x, p.z), World.water_y(p.x, p.z)); t.y += maxf(World.height(t.x, t.z), World.water_y(t.x, t.z))
		var c: Camera3D = main.cam; c.make_current(); c.fov = s.get("fov", 62.0); c.look_at_from_position(p, t); at.tod = s.get("tod", 10.5); at.cover = s.get("cover", 0.4); at.rain = s.get("rain", 0.0); at.storm = s.get("rain", 0.0) * 0.8; c.reset_physics_interpolation()
		var vw := get_viewport(); var aa: String = s.get("aa", ""); if aa != "": vw.use_taa = aa == "taa"; vw.msaa_3d = Viewport.MSAA_4X if aa == "msaa" else Viewport.MSAA_DISABLED; vw.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2 if aa.begins_with("fsr") else Viewport.SCALING_3D_MODE_BILINEAR; vw.scaling_3d_scale = float(aa.substr(3)) if aa.begins_with("fsr") else 1.0
		for h: String in s.get("off", []):
			if h.begins_with("jeu."): _cache_jeu(main.jeu.get(h.substr(4)))
			elif h.begins_with("no:"): _cache(main, h.substr(3))
			elif h in main: main.get(h).visible = false
			elif h in at.env: at.env.set(h, false)
			elif h == "shadow": at.sun.shadow_enabled = false
			elif h == "cover":
				for L2: Dictionary in main.veg.cover: L2.mat.set_shader_parameter("dens", 0.0)
			elif h == "sh1000": at.sun.directional_shadow_max_distance = 1000.0
			elif h == "sh4k": RenderingServer.directional_shadow_atlas_set_size(4096, true)
		if main.has_method("on_shot"): main.on_shot(s)
		for i in int(s.get("wait", 24)): await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image(); im.save_png(s.out); var v := get_viewport().get_viewport_rid()
		print("%s  gpu %.1f ms  cpu %.1f ms  dessins %d  tri %.2f M  vram %d Mo" % [String(s.out).get_file(), RenderingServer.viewport_get_measured_render_time_gpu(v), RenderingServer.viewport_get_measured_render_time_cpu(v), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576])
	get_tree().quit()

func _cache(n: Node, k: String) -> void: # essais : cache tous les objets dessinés dont le matériau utilise ce shader ("no:vol"), ou tout ("no:*")
	if n is GeometryInstance3D:
		var m: Material = n.material_override; if m == null and n is MeshInstance3D and n.mesh and n.mesh.get_surface_count() > 0: m = n.get_active_material(0)
		if m == null and n is MultiMeshInstance3D and n.multimesh and n.multimesh.mesh and n.multimesh.mesh.get_surface_count() > 0: m = n.multimesh.mesh.surface_get_material(0)
		var s: String = m.shader.resource_path.get_file().get_basename() if m is ShaderMaterial and m.shader else "standard"; if k == "*" or s == k: n.layers = 0
	for c in n.get_children(): _cache(c, k)
func _cache_jeu(no: Variant) -> void: if no is Node3D: no.visible = false
