extends Node
## Fabrique les imposteurs hémi-octaédriques (8x8 vues) des arbres : godot --path game res://scenes/bake.tscn
const SP := ["oak", "oakb", "birch", "maple", "mapleb", "kapok", "jungle", "pin", "acacia", "spruce", "spruceb", "palm", "palmb", "cactus", "cactusb", "dead"]
const F := 8
const PX := 128
func _ready() -> void: _run.call_deferred()
static func hemi(u: Vector2) -> Vector3: # [0,1]² → hémisphère
	var p := u * 2.0 - Vector2.ONE; var q := Vector2(p.x + p.y, p.x - p.y) * 0.5; return Vector3(q.x, 1.0 - absf(q.x) - absf(q.y), q.y).normalized()
func _run() -> void:
	World.set_process(false); var W := F * PX; var sheet := [Image.create_empty(W * 4, W * 4, false, Image.FORMAT_RGBA8), Image.create_empty(W * 4, W * 4, false, Image.FORMAT_RGBA8)]; var info := {}
	var vp := SubViewport.new(); vp.size = Vector2i(W, W); vp.transparent_bg = true; vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp); var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(0, 0, 0, 0); e.environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR; vp.add_child(e)
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; vp.add_child(cam); var root := Node3D.new(); vp.add_child(root)
	for k in SP.size():
		var m := Vmsh.load_mesh(SP[k] + "_0"); var bb := m.get_aabb(); var r := 0.0; var ctr := Vector3(0, bb.position.y + bb.size.y * 0.5, 0)
		for v: Vector3 in m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]: r = maxf(r, v.distance_to(ctr))
		info[SP[k]] = [ctr.y, r]; var sp := r * 2.0 # 64 copies tournées, posées sur une grille face à la caméra
		for ch in root.get_children(): ch.free()
		var mat := Veg.tree_mat(SP[k]); cam.size = sp * F; cam.look_at_from_position(Vector3(0, 0, r * 4.0), Vector3.ZERO); cam.near = 0.1; cam.far = r * 9.0
		for j in F: for i in F:
			var d := hemi(Vector2(i, j) / float(F - 1)); var up := Vector3.UP if absf(d.y) < 0.999 else Vector3(0, 0, -1); var x := up.cross(d).normalized(); var y := d.cross(x); var b := Basis(x, y, d).transposed(); var mi := MeshInstance3D.new(); mi.mesh = m; mi.material_override = mat; mi.transform = Transform3D(b, Vector3((i + 0.5 - F * 0.5) * sp, (F * 0.5 - j - 0.5) * sp, 0) - b * ctr); root.add_child(mi)
		for p in 2:
			mat.set_shader_parameter("bake", 1.0 + p); for q in 4: await RenderingServer.frame_post_draw
			var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGBA8)
			if p == 1: im = _unrot(im, SP[k])
			im.fix_alpha_edges(); sheet[p].blit_rect(im, Rect2i(0, 0, W, W), Vector2i(k % 4, k / 4) * W)
	for p in 2: sheet[p].save_png("res://assets/textures/impostor_%s.png" % ["a", "n"][p])
	var f := FileAccess.open("res://assets/textures/impostor.json", FileAccess.WRITE); f.store_string(JSON.stringify(info)); f.close(); print("imposteurs OK ", info); get_tree().quit()
func _unrot(im: Image, _n: String) -> Image: # normales : repère de la grille → repère de l'arbre
	var b := im.get_data(); var W := im.get_width()
	for j in F: for i in F:
		var d := hemi(Vector2(i, j) / float(F - 1)); var up := Vector3.UP if absf(d.y) < 0.999 else Vector3(0, 0, -1); var x := up.cross(d).normalized(); var y := d.cross(x)
		for v in PX: for u in PX:
			var o := ((j * PX + v) * W + i * PX + u) * 4
			if b[o + 3] < 8: continue
			var n := Vector3(b[o] / 127.5 - 1.0, b[o + 1] / 127.5 - 1.0, b[o + 2] / 127.5 - 1.0); var w := (x * n.x + y * n.y + d * n.z).normalized(); b[o] = int(w.x * 127.5 + 127.5); b[o + 1] = int(w.y * 127.5 + 127.5); b[o + 2] = int(w.z * 127.5 + 127.5)
	return Image.create_from_data(W, W, false, Image.FORMAT_RGBA8, b)
