extends Node3D
## Studio photo des modèles : --studio=liste.json ([{id, c, tod, vues:[[azimut, hauteur, recul, fov]], out}])
var atmos: Atmos
var cam: Camera3D
var sol: MeshInstance3D
func _ready() -> void:
	atmos = Atmos.new(); add_child(atmos); atmos.speed = 0.0; cam = Camera3D.new(); cam.near = 0.05; cam.far = 4000.0; add_child(cam); cam.make_current()
	sol = MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(600, 600); sol.mesh = pm; var sm := ShaderMaterial.new(); var sh := Shader.new()
	sh.code = "shader_type spatial; uniform sampler2DArray a : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2DArray n : filter_linear_mipmap_anisotropic, repeat_enable; varying vec3 wp; void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; } void fragment() { vec4 t = texture(a, vec3(wp.xz / 3.4, 13.0)), q = texture(n, vec3(wp.xz / 3.4, 13.0)); ALBEDO = t.rgb * 1.05; ROUGHNESS = q.b; AO = q.a; NORMAL = normalize((VIEW_MATRIX * vec4(q.r - 0.5, 0.55, 0.5 - q.g, 0.0)).xyz); }"
	sm.shader = sh; sm.set_shader_parameter("a", Donnees.tex("res://assets/textures/ground_albedo.png")); sm.set_shader_parameter("n", Donnees.tex("res://assets/textures/ground_normal.png")); sol.material_override = sm; add_child(sol); position.y = 0.0
	_run.call_deferred(); get_tree().create_timer(maxf(40.0, float(OS.get_environment("STUDIO_T")))).timeout.connect(func() -> void: get_tree().quit())
func _run() -> void:
	var f := ""; for a in OS.get_cmdline_user_args(): if a.begins_with("--studio="): f = a.substr(9)
	get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(1280, 720); var vp := get_viewport(); vp.msaa_3d = Viewport.MSAA_4X; vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	for s: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(f)):
		if s.id.begins_with("p:"):
			var P := Perso.neuf(s.id.substr(2), s.get("lod", 0), s.get("couches", 12)); add_child(P); for k: String in s.get("acc", {}): P.accessoire(k, s.acc[k])
			if s.has("r"): Garderobe.habiller(P, s.r)
			P.anim = s.get("anim", "attente"); P.vit = s.get("vit", 0.0); P.maj(1.0); P.ph = s.get("ph", 1.0); P.maj(1.0); atmos.tod = s.get("tod", 9.5); atmos.cover = 0.35; var j := 0
			for v: Array in s.vues:
				var az := deg_to_rad(v[0]); var t := Vector3(0, v[4] if v.size() > 4 else 0.95, 0); cam.fov = v[3]; cam.look_at_from_position(t + Vector3(sin(az) * v[2], v[1], -cos(az) * v[2]), t); RenderingServer.global_shader_parameter_set("cam_pos", cam.global_position)
				for k in 10: await get_tree().process_frame
				await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s_%d.png" % [s.out, j]); j += 1
			P.queue_free(); await get_tree().process_frame; continue
		var c: Array = s.get("c", [0.45, 0.03, 0.04]); var m := Modele.neuf(s.id, s.get("lod", 0)); add_child(m); m.assiette(); m.train(s.get("train", 0.0)); if s.has("cligno"): m.mat.set_shader_parameter("cligno", Vector2(s.cligno[0], s.cligno[1])); m.mat.set_shader_parameter("recul", s.get("recul", 0.0)); m.teinte(Color(c[0], c[1], c[2]), Color(0.02, 0.02, 0.025), s.get("metal", 0.6)); m.mat.set_shader_parameter("phares", s.get("phares", 0.0)); m.mat.set_shader_parameter("planche", s.get("planche", 0.0)); m.position.y = s.get("y", 0.0)
		if s.has("c2"): m.mat.set_shader_parameter("peinture2", Color(s.c2[0], s.c2[1], s.c2[2]))
		atmos.tod = s.get("tod", 9.5); atmos.cover = s.get("cover", 0.35); atmos.rain = s.get("rain", 0.0); var i := 0; var L: float = m.d.get("l", 4.4)
		var VUES: Array = s.get("vues", []); for e: Dictionary in s.get("essais", []): for v: Array in e.vues: VUES.append([v, e.p]) # essais : [{p : pièces posées, vues}]
		for w: Array in VUES:
			var v: Array = w; if w.size() == 2 and w[0] is Array: v = w[0]; m.equiper(w[1]); m.capot(float(w[1].get("ouvert", 0.0)))
			var az := deg_to_rad(v[0]); var r: float = v[2] * L; var t := Vector3(0, float(m.d.get("h", 1.25)) * 0.45 + m.position.y, 0); if v.size() > 4: t += Vector3(v[4], v[5], v[6])
			cam.fov = v[3]; cam.look_at_from_position(t + Vector3(sin(az) * r, v[1], -cos(az) * r), t); RenderingServer.global_shader_parameter_set("cam_pos", cam.global_position)
			for k in 14: await get_tree().process_frame
			await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s_%d.png" % [s.out, i]); i += 1
		m.queue_free(); await get_tree().process_frame
	get_tree().quit()
