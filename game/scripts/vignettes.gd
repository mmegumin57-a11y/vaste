class_name Vignettes extends Node
## Outil : photographie les véhicules sur fond transparent pour les menus (--vignettes=dossier).
var dossier := ""
func _ready() -> void:
	var vp := SubViewport.new(); vp.size = Vector2i(1152, 648); vp.transparent_bg = true; vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.positional_shadow_atlas_size = 2048; add_child(vp)
	var c := ShaderMaterial.new(); c.shader = load("res://shaders/hall_ciel.gdshader"); c.set_shader_parameter("fenetre", Vector3(0.8, 0.88, 1.0)); c.set_shader_parameter("fond", Vector3(0.05, 0.055, 0.065)); var sk := Sky.new(); sk.sky_material = c; var e := Environment.new(); e.background_mode = Environment.BG_CLEAR_COLOR; e.sky = sk; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_energy = 0.8; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.35
	var cam := Camera3D.new(); cam.environment = e; vp.add_child(cam); cam.make_current()
	for q: Array in [[Vector3(5, 9, 6), Color(1.0, 0.96, 0.9), 2.2], [Vector3(-7, 5, 5), Color(0.75, 0.86, 1.0), 0.8], [Vector3(-3, 6, -8), Color(1.0, 0.85, 0.7), 1.6]]: var l := DirectionalLight3D.new(); l.light_color = q[1]; l.light_energy = q[2]; l.light_specular = 0.2; vp.add_child(l); l.look_at_from_position(q[0], Vector3.ZERO)
	RenderingServer.global_shader_parameter_set("night", 0.0); RenderingServer.global_shader_parameter_set("wet", 0.0)
	for id: String in Catalogue.V:
		var f := Catalogue.fiche(id); var m := Modele.neuf(id); vp.add_child(m); m.assiette(); m.teinte(Color(String(f.c1)), Color(String(f.c2)), f.metal); m.mat.set_shader_parameter("phares", 0.6); m.rotation.y = PI - 0.72; var d: Dictionary = m.d; var L := maxf(float(d.l), float(d.la) * 1.02); var h: float = d.h
		cam.fov = 24.0; var t := Vector3(0, h * 0.47, 0); cam.look_at_from_position(t + Vector3(0, 0.20, 1.0).normalized() * (L * 2.05 + h * (0.8 if String(f.genre) != "marcheur" else 1.7)), t)
		for k in 6: await get_tree().process_frame
		await RenderingServer.frame_post_draw; vp.get_texture().get_image().save_png("%s/%s.png" % [dossier, id]); m.queue_free()
	get_tree().quit()
