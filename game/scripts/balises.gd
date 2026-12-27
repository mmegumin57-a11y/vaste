class_name Balises extends Node3D
## Repères lumineux des départs de course et du garage : anneau au sol, faisceau et pictogramme. Quatre au plus, les plus proches.
var jeu: Node
var L: Array = [] # [position, icône, couleur]
var N: Array = []
var t := 0.0
func _ready() -> void:
	process_physics_priority = 5; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var J := Lieux.mon(); var g: Array = J.garage.door; L.append([Vector3(g[0], float(g[1]) + 0.06, float(g[2]) + 6.0), "garage", Color(0.10, 0.45, 1.0), 4.2])
	for m: Array in jeu.courses.marques:
		var p: Vector3 = m[1]; var tr := Courses.trace(m[0]); if tr.g == "air": p.y = maxf(World.height(p.x, p.z), World.water_y(p.x, p.z)) + 0.1
		L.append([p + Vector3.UP * (0.10 if tr.g != "mer" else 0.35), Courses.C[m[0]].ico, Color(1.0, 0.16, 0.10), 5.0])
	for i in 4:
		var n := Node3D.new(); add_child(n); n.visible = false; var a := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(2, 2); a.mesh = pm; a.material_override = _mat(0); n.add_child(a); var f := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(5.0, 26.0); f.mesh = q; f.material_override = _mat(1); f.position.y = 13.0; n.add_child(f)
		var s := Sprite3D.new(); s.pixel_size = 0.0145; s.billboard = BaseMaterial3D.BILLBOARD_ENABLED; s.shaded = false; s.position.y = 3.3; s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; n.add_child(s)
		for k: GeometryInstance3D in [a, f, s]: k.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; k.layers = 1 << 5
		N.append([n, a, f, s, -1])
func _mat(g: int) -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = load("res://shaders/balise.gdshader"); m.set_shader_parameter("genre", g); return m
func _process(dt: float) -> void: Mes.deb(); _m_process(dt); Mes.fin("balises")
func _m_process(dt: float) -> void:
	t -= dt; var c: Vector3 = jeu.main.cam.global_position; visible = jeu.courses.etat == "" and not jeu.occupe; if not visible: return
	if t <= 0.0:
		t = 0.4; var P: Array = []; for i in L.size(): var d: float = c.distance_to(L[i][0]); if d < 420.0: P.append([d, i])
		P.sort(); for i in 4:
			var n: Array = N[i]; if i >= P.size(): (n[0] as Node3D).visible = false; n[4] = -1; continue
			var k: int = P[i][1]; if n[4] == k: continue
			n[4] = k; var l: Array = L[k]; (n[0] as Node3D).visible = true; (n[0] as Node3D).position = l[0]; (n[1] as Node3D).scale = Vector3(l[3], 1, l[3]); (n[3] as Sprite3D).texture = UI.region(l[1]); for m: MeshInstance3D in [n[1], n[2]]: (m.material_override as ShaderMaterial).set_shader_parameter("teinte", l[2])
	for n: Array in N: if n[4] >= 0: var d := c - (n[0] as Node3D).position; (n[2] as Node3D).rotation.y = atan2(d.x, d.z); (n[3] as Sprite3D).modulate.a = smoothstep(260.0, 120.0, d.length()) * smoothstep(2.5, 6.0, d.length())
