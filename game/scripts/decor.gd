class_name Decor
## Fabrique de décors de course : tubes, boîtes, portiques en treillis, anneaux, bouées, barrières (un seul matériau).
static var ix := {}; static var _m: ShaderMaterial
var V := PackedVector3Array(); var N := PackedVector3Array(); var U := PackedVector2Array(); var U2 := PackedVector2Array(); var C := PackedColorArray(); var I := PackedInt32Array()
static func uv(n: String) -> Rect2:
	if ix.is_empty(): ix = JSON.parse_string(FileAccess.get_file_as_string("res://assets/textures/course.json"))
	var r: Array = ix[n]; return Rect2(r[0], r[1], r[2], r[3])
static func mat() -> ShaderMaterial:
	if _m == null: _m = ShaderMaterial.new(); _m.shader = load("res://shaders/course.gdshader"); _m.set_shader_parameter("atlas", Donnees.tex("res://assets/textures/course_a.png"))
	return _m
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, r: Rect2, t := Color.WHITE, em := 0.0, sou := [0.0, 0.0, 0.0, 0.0]) -> void: ## a bas gauche, b bas droite, c haut droite, d haut gauche
	var o := V.size(); var n := (c - a).cross(b - a).normalized(); V.append_array([a, b, c, d]); U.append_array([Vector2(r.position.x, r.end.y), r.end, Vector2(r.end.x, r.position.y), r.position])
	for i in 4: N.append(n); C.append(t); U2.append(Vector2(em, sou[i]))
	I.append_array([o, o + 2, o + 1, o, o + 3, o + 2])
func boite(X: Transform3D, s: Vector3, r: Rect2, t := Color.WHITE, em := 0.0, cotes := Rect2()) -> void: ## face avant et arrière : r ; autres faces : cotes
	var h := s * 0.5; var q := cotes if cotes.size.x > 0.0 else r; var P := func(x: float, y: float, z: float) -> Vector3: return X * Vector3(x * h.x, y * h.y, z * h.z)
	quad(P.call(-1, -1, 1), P.call(1, -1, 1), P.call(1, 1, 1), P.call(-1, 1, 1), r, t, em); quad(P.call(1, -1, -1), P.call(-1, -1, -1), P.call(-1, 1, -1), P.call(1, 1, -1), r, t, em); quad(P.call(1, -1, 1), P.call(1, -1, -1), P.call(1, 1, -1), P.call(1, 1, 1), q, t, em); quad(P.call(-1, -1, -1), P.call(-1, -1, 1), P.call(-1, 1, 1), P.call(-1, 1, -1), q, t, em); quad(P.call(-1, 1, 1), P.call(1, 1, 1), P.call(1, 1, -1), P.call(-1, 1, -1), q, t, em)
func tube(a: Vector3, b: Vector3, r: float, t := Color(0.55, 0.56, 0.58, 0.2), em := 0.0, n := 6) -> void:
	var d := (b - a).normalized(); var x := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized(); var y := d.cross(x); var o := V.size(); var m := uv("blanc").get_center()
	for i in n + 1: var an := TAU * i / n; var e := x * cos(an) + y * sin(an); for p: Vector3 in [a, b]: V.append(p + e * r); N.append(e); U.append(m); U2.append(Vector2(em, 0)); C.append(t)
	for i in n: var k := o + i * 2; I.append_array([k, k + 1, k + 2, k + 1, k + 3, k + 2])
func treillis(a: Vector3, b: Vector3, c: float, pas: float, led := Color(0, 0, 0, 0)) -> void: ## poutre carrée de côté c, diagonales, ruban lumineux facultatif
	var d := (b - a).normalized(); var x := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.BACK).normalized() * c * 0.5; var y := d.cross(x.normalized()).normalized() * c * 0.5; var K := [x + y, x - y, -x - y, -x + y]; var L := a.distance_to(b); var n := maxi(2, roundi(L / pas))
	for k: Vector3 in K: tube(a + k, b + k, 0.032, Color(0.60, 0.61, 0.63, 0.2), 0.0, 6)
	for i in n: var p := a + d * L * i / n; var q := a + d * L * (i + 1) / n; for j in 4: var u: Vector3 = K[j]; var w: Vector3 = K[(j + 1) % 4]; tube(p + u, q + w if (i + j) % 2 == 0 else p + w, 0.015, Color(0.5, 0.51, 0.53, 0.2), 0.0, 4); if (i + j) % 2 != 0: tube(p + w, q + u, 0.015, Color(0.5, 0.51, 0.53, 0.2), 0.0, 4)
	if led.a > 0.0: tube(a, b, 0.030, Color(led, 1.0), 7.0, 6)
func portique(w: float, h: float, motif: String, led: Color, marque := "m0") -> void: ## arche au-dessus de la route, origine au centre de la chaussée, face vers +Z
	var x := w * 0.5; for s: float in [-1.0, 1.0]: treillis(Vector3(x * s, 0, 0), Vector3(x * s, h, 0), 0.46, 0.62, led); boite(Transform3D(Basis.IDENTITY, Vector3(x * s, 0.25, 0)), Vector3(1.1, 0.5, 1.5), uv("noir"), Color(1.4, 1.4, 1.4)); boite(Transform3D(Basis.IDENTITY, Vector3(x * s, 1.75, 0)), Vector3(0.95, 2.3, 0.62), uv("noir"), Color.WHITE, 0.0)
	treillis(Vector3(-x - 0.3, h, 0), Vector3(x + 0.3, h, 0), 0.62, 0.8, led); var r := uv(motif); var bh := 1.25; var bl := minf(bh * r.size.x * 2.0 / r.size.y, w * 0.72); boite(Transform3D(Basis.IDENTITY, Vector3(0, h - 0.05, 0)), Vector3(bl, bh, 0.78), r, Color.WHITE, 0.75, uv("noir"))
	for s: float in [-1.0, 1.0]: var bw := (w - bl) * 0.5 - 0.5; if bw > 1.2: boite(Transform3D(Basis.IDENTITY, Vector3(s * (bl * 0.5 + bw * 0.5 + 0.1), h - 0.05, 0)), Vector3(bw, minf(bw * 0.25, 0.9), 0.72), uv(marque), Color.WHITE, 0.45, uv("noir"))
	boite(Transform3D(Basis.IDENTITY, Vector3(0, h - 0.80, 0)), Vector3(w - 0.6, 0.10, 0.10), uv("blanc"), Color(led, 1.0), 6.0)
func anneau(R: float, r: float, c: Color, em: float) -> void: ## porte aérienne, dans le plan XY
	var n := 72; var m := 8; var o := V.size(); var u := uv("blanc").get_center()
	for i in n + 1: var a := TAU * i / n; var e := Vector3(cos(a), sin(a), 0); for j in m + 1: var b := TAU * j / m; var k := e * cos(b) + Vector3(0, 0, 1) * sin(b); V.append(e * R + k * r); N.append(k); U.append(u); U2.append(Vector2(em if j < 3 or j > 6 else 0.0, 0)); C.append(c if j < 3 or j > 6 else Color(0.7, 0.72, 0.75, 0.2))
	for i in n: for j in m: var k := o + i * (m + 1) + j; I.append_array([k, k + m + 1, k + 1, k + 1, k + m + 1, k + m + 2])
	for i in 8: var a := TAU * (i + 0.5) / 8; var X := Transform3D(Basis(Vector3.BACK, a), Vector3(cos(a), sin(a), 0) * (R + r + 0.9)); boite(X, Vector3(1.6, 0.5, 0.7), uv("raye"), Color.WHITE, 0.15)
func tournee(P: Array, n: int) -> void: ## solide de révolution : [[rayon, hauteur, couleur]...]
	var o := V.size(); var k := P.size(); var u := uv("blanc").get_center()
	for i in n + 1:
		var a := TAU * i / n; var e := Vector3(cos(a), 0, sin(a))
		for j in k: var p: Array = P[j]; var p0: Array = P[maxi(j - 1, 0)]; var p1: Array = P[mini(j + 1, k - 1)]; var t := Vector2(p1[0] - p0[0], p1[1] - p0[1]).normalized(); V.append(e * p[0] + Vector3.UP * p[1]); N.append((e * t.y - Vector3.UP * t.x).normalized()); U.append(u); U2.append(Vector2.ZERO); C.append(p[2])
	for i in n: for j in k - 1: var q := o + i * k + j; I.append_array([q, q + 1, q + k, q + 1, q + k + 1, q + k])
func panneau(X: Transform3D, w: float, h: float, bas: float, motif: String, em := 0.12) -> void: ## panneau plat sur deux pieds
	boite(X * Transform3D(Basis.IDENTITY, Vector3(0, bas + h * 0.5, 0)), Vector3(w, h, 0.05), uv(motif), Color.WHITE, em, uv("noir")); for s: float in [-0.38, 0.38]: tube(X * Vector3(w * s, 0, -0.05), X * Vector3(w * s, bas + h * 0.9, -0.05), 0.03)
func muret(X: Transform3D, l: float, motif: String) -> void: ## bloc de béton profilé, dans l'axe X
	var S := [[0.32, 0.0], [0.32, 0.10], [0.16, 0.34], [0.11, 0.86]]; var r := uv(motif)
	for s: float in [-1.0, 1.0]:
		for j in 3: var p: Array = S[j]; var q: Array = S[j + 1]; var v := Rect2(r.position.x, r.position.y + r.size.y * (1.0 - q[1] / 0.86), r.size.x, r.size.y * (q[1] - p[1]) / 0.86); quad(X * Vector3(-l * 0.5 * s, p[1], p[0] * s), X * Vector3(l * 0.5 * s, p[1], p[0] * s), X * Vector3(l * 0.5 * s, q[1], q[0] * s), X * Vector3(-l * 0.5 * s, q[1], q[0] * s), v)
		quad(X * Vector3(l * 0.5 * s, 0, 0.32 * s), X * Vector3(l * 0.5 * s, 0, -0.32 * s), X * Vector3(l * 0.5 * s, 0.86, -0.11 * s), X * Vector3(l * 0.5 * s, 0.86, 0.11 * s), uv("metal"))
	quad(X * Vector3(-l * 0.5, 0.86, 0.11), X * Vector3(l * 0.5, 0.86, 0.11), X * Vector3(l * 0.5, 0.86, -0.11), X * Vector3(-l * 0.5, 0.86, -0.11), uv("metal"))
func drapeau(p: Vector3, yaw: float, h: float, motif: String) -> void: ## grand fanion vertical
	var B := Basis(Vector3.UP, yaw); tube(p, p + Vector3.UP * h, 0.035); var r := uv(motif); var n := 6; var l := 0.95; var b := h * 0.24
	for i in n: var y0 := b + (h - b) * i / n; var y1 := b + (h - b) * (i + 1) / n; var v := Rect2(r.position.x, r.position.y + r.size.y * (1.0 - float(i + 1) / n), r.size.x, r.size.y / n); quad(p + Vector3.UP * y0, p + B * Vector3(l, y0, 0), p + B * Vector3(l, y1, 0), p + Vector3.UP * y1, v, Color.WHITE, 0.05, [0.0, 1.0, 1.0, 0.0]); var e := B * Vector3(0, 0, -0.02); quad(p + e + B * Vector3(l, y0, 0), p + e + Vector3.UP * y0, p + e + Vector3.UP * y1, p + e + B * Vector3(l, y1, 0), v, Color.WHITE, 0.05, [1.0, 0.0, 0.0, 1.0]) # verso lisible
func maille() -> ArrayMesh:
	var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = V; A[Mesh.ARRAY_NORMAL] = N; A[Mesh.ARRAY_TEX_UV] = U; A[Mesh.ARRAY_TEX_UV2] = U2; A[Mesh.ARRAY_COLOR] = C; A[Mesh.ARRAY_INDEX] = I; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); m.surface_set_material(0, mat()); return m
func noeud(ombre := true) -> MeshInstance3D: var i := MeshInstance3D.new(); i.mesh = maille(); i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ombre and World.hq else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return i
