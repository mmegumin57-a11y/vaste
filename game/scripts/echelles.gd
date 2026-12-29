class_name Echelles extends Node3D
## Échelles de service posées contre les immeubles : elles mènent aux toits. Seules les plus proches sont dessinées. Le muret qui entoure ces toits est rendu solide en même temps. Emplacements : tools/echelles.py.
const LARG := 0.27; const RECUL := 0.20; const PAS := 0.30 # demi-largeur, distance au mur, écart entre deux barreaux
var L: Array[Dictionary] = [] # {w : pied, à l'aplomb du bord ; n : vers la rue ; b : bas ; t : dessus du muret ; toit : sol du toit ; la : épaisseur du muret ; mur : dessus du muret, en triangles}
var vues := {}; var t_ := 0.0; var mat := StandardMaterial3D.new(); var jeu: Node
func _ready() -> void:
	mat.albedo_color = Color(0.56, 0.57, 0.57); mat.metallic = 0.55; mat.roughness = 0.50
	for e: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://assets/decor/echelles.json")): L.append({w = Vector3(e.w[0], e.w[1], e.w[2]), n = Vector3(e.n[0], 0, e.n[1]).normalized(), b = float(e.w[1]), t = float(e.t), toit = float(e.toit), la = float(e.la), mur = e.mur})
func _process(dt: float) -> void:
	t_ -= dt; if t_ > 0.0: return
	t_ = 0.4; var c: Vector3 = jeu.cam.global_position
	for i in L.size():
		var o := (L[i].w as Vector3).distance_to(c) < (210.0 if World.hq else 120.0)
		if o and not vues.has(i): vues[i] = _dessine(L[i])
		elif not o and vues.has(i): vues[i].queue_free(); vues.erase(i)
func _dessine(e: Dictionary) -> MeshInstance3D:
	var V := PackedVector3Array(); var N := PackedVector3Array(); var h: float = e.t - e.b; var la: float = e.la; var bt: float = e.toit - e.b # calculé à la main : assembler des formes toutes faites oblige à les relire dans la carte graphique (19 ms par échelle)
	for s: float in [-LARG, LARG]: # montants, puis une crosse qui passe par-dessus le bord du toit
		var y := 0.8
		var K := [Vector3(s, 0.0, -RECUL), Vector3(s, h + 0.80, -RECUL), Vector3(s, h + 1.05, -0.02), Vector3(s, h + 1.05, la + 0.05), Vector3(s, bt, la + 0.12)]
		for i in 4: _barre(V, N, K[i], K[i + 1], 0.024, 4)
		while y < h: _barre(V, N, Vector3(s, y, -RECUL), Vector3(s, y, 0.30), 0.024, 4); y += 2.4 # pattes scellées dans le mur
	for i in range(1, int(h / PAS + 0.01) + 1): _barre(V, N, Vector3(-LARG, i * PAS, -RECUL), Vector3(LARG, i * PAS, -RECUL), 0.014, 6)
	var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = V; A[Mesh.ARRAY_NORMAL] = N; var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
	var m := MeshInstance3D.new(); m.mesh = am; m.material_override = mat; m.transform = Transform3D(Basis(Vector3.UP.cross(-e.n), Vector3.UP, -e.n), e.w); add_child(m); _solide(e, m); return m
func _solide(e: Dictionary, m: MeshInstance3D) -> void:
	var c := StaticBody3D.new(); c.collision_layer = 1; c.collision_mask = 0; m.add_child(c); c.global_transform = Transform3D.IDENTITY
	for q: Array in e.mur:
		var P := PackedVector3Array(); for v: Array in q: P.append(Vector3(v[0], e.toit - 0.3, v[1])); P.append(Vector3(v[0], e.t, v[1]))
		var s := ConvexPolygonShape3D.new(); s.points = P; var f := CollisionShape3D.new(); f.shape = s; c.add_child(f)
func _barre(V: PackedVector3Array, N: PackedVector3Array, p: Vector3, q: Vector3, r: float, n: int) -> void: ## barre à n pans entre deux points
	var d := (q - p).normalized(); p -= d * 0.012; q += d * 0.012; var u := (Vector3.RIGHT if absf(d.x) < 0.7 else Vector3.UP).cross(d).normalized(); var w := d.cross(u); var o := PI / n
	for i in n:
		var a := TAU * i / n + o; var b := TAU * (i + 1) / n + o; var na := u * cos(a) + w * sin(a); var nb := u * cos(b) + w * sin(b); var f := (na + nb).normalized()
		for x: Vector3 in [p + na * r, q + nb * r, p + nb * r, p + na * r, q + na * r, q + nb * r]: V.append(x); N.append(f)
func proche(q: Vector3) -> Dictionary: ## {e : échelle, haut : on est sur le toit} ou vide
	for e in L:
		var d := q - (e.w as Vector3); d.y = 0.0; var a := d.dot(e.n); var l := absf(d.dot((e.n as Vector3).cross(Vector3.UP)))
		if l < 0.75 and a > 0.1 and a < 1.25 and q.y > e.b - 0.6 and q.y < e.t - 1.6: return {e = e, haut = false}
		if l < 0.9 and a < 0.15 and a > -1.3 - float(e.la) and absf(q.y - float(e.toit)) < 0.5: return {e = e, haut = true}
	return {}
