class_name Alentours extends Node3D
## Où que l'on s'arrête, quelque chose bouge en moins de dix secondes : vols d'oiseaux qui passent, chauves-souris la nuit, papillons autour des fleurs, buissons qui roulent dans le désert.
var jeu: Node
var ois := {} # espèce → lot d'oiseaux en vol
var pap: MultiMesh; var bui: MultiMesh
var V: Array = [] # oiseaux du passage en cours : [décalage, phase]
var p := Vector3.ZERO; var d := Vector3.FORWARD; var t := -4.0; var dur := 0.0; var esp := ""; var vit := 11.0; var der := Vector3.INF; var vu := 0 # passages, pour les essais
var P: Array = []; var cp := Vector3.INF # papillons
var B: Array = [] # buissons : [position, vitesse, rotation, taille]
var rng := RandomNumberGenerator.new()
func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; rng.seed = 77
	var f: Faune = jeu.faune
	for e: String in Faune.TAILLE: var m := f._mat(e); m.set_shader_parameter("vol", 1.0); ois[e] = f._lot(Faune._ailes(), m, 12)
	var mp := f._mat("pigeon"); mp.set_shader_parameter("vol", 1.0)
	for q: Array in [["poil_a", Vector3(0.85, 0.36, 0.05)], ["poil_b", Vector3(0.88, 0.84, 0.60)], ["clair", Vector3(0.80, 0.60, 0.20)], ["sombre", Vector3(0.05, 0.04, 0.04)]]: mp.set_shader_parameter(q[0], q[1])
	pap = f._lot(Faune._ailes(), mp, 9)
	var mb := f._mat("dromadaire"); for k: String in ["poil_a", "poil_b", "clair", "sombre"]: mb.set_shader_parameter(k, Vector3(0.30, 0.21, 0.11))
	bui = f._lot(_boule(), mb, 5)
static func _boule() -> ArrayMesh: ## buisson sec : brindilles courbes en pelote
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_color(Color(0, 0, 0, 0)); var r := RandomNumberGenerator.new(); r.seed = 5
	for i in 64:
		var a := Vector3(r.randfn(), r.randfn(), r.randfn()).normalized(); var u := a.cross(Vector3(r.randfn(), r.randfn(), r.randfn())).normalized(); var k := r.randf_range(0.55, 1.0); var l := r.randf_range(0.7, 1.7); var w := r.randf_range(0.010, 0.022); var pr := a * k
		for j in 5:
			var q := (a * cos(l * (j + 1) / 5.0) + u * sin(l * (j + 1) / 5.0)) * k * (1.0 - 0.05 * j); var n := pr.normalized() * w; var s := (q - pr).normalized().cross(pr.normalized()) * w
			for c: Vector3 in [n, s]:
				for e: Vector3 in [pr - c, q - c, q + c, pr - c, q + c, pr + c, pr - c, q + c, q - c, pr - c, pr + c, q + c]: st.set_uv(Vector2(1, 0)); st.set_normal(e.normalized()); st.add_vertex(e)
			pr = q
	return st.commit()
func maj(dt: float) -> void:
	var c: Camera3D = jeu.cam; var o := c.global_position; var a: Atmos = jeu.main.atmos; var ici: Vector3 = jeu.pos(); var v: float = jeu.veh.linear_velocity.length() if jeu.veh else 0.0
	if a.under > 0.5 or World.sous > 0.5: _rien(); return
	_passage(dt, o, -c.global_basis.z, a, v); _papillons(dt, ici, a, v); _buissons(dt, o, a)
func _rien() -> void:
	for e: String in ois: (ois[e] as MultiMesh).visible_instance_count = 0
	pap.visible_instance_count = 0; bui.visible_instance_count = 0; V.clear(); t = -3.0; cp = Vector3.INF; B.clear()
# --- un vol traverse la vue, puis une courte pause
func _passage(dt: float, o: Vector3, av: Vector3, a: Atmos, v: float) -> void:
	t += dt
	if o.distance_to(der) > 60.0 and not V.is_empty(): (ois[esp] as MultiMesh).visible_instance_count = 0; V.clear(); t = -1.0 # on a voyagé
	der = o
	if V.is_empty():
		if t < 0.0 or v > 14.0 or a.rain > 0.6: return
		var nuit := a.nightf > 0.5; var b := World.biome(o.x, o.z); var h := Vector2(av.x, av.z).normalized(); var x := Vector2(-h.y, h.x) * (1.0 if rng.randf() < 0.5 else -1.0)
		var r := rng.randf_range(16.0, 30.0) if nuit else rng.randf_range(30.0, 62.0); var c := Vector2(o.x, o.z) + h * r; var de := c - x * (r * 1.1 + 8.0); d = Vector3(x.x + h.x * rng.randf_range(-0.25, 0.25), 0, x.y + h.y * rng.randf_range(-0.25, 0.25)).normalized()
		var hb := 0.0; for k in 6: var q := de + Vector2(d.x, d.z) * k * r * 0.45; hb = maxf(hb, World.height(q.x, q.y))
		p = Vector3(de.x, maxf(hb + 5.0, o.y + (rng.randf_range(1.0, 6.0) if nuit else rng.randf_range(5.0, 15.0))), de.y)
		if hb > o.y + 26.0: t = -1.0; return # au pied d'une falaise : on réessaie dans une autre direction
		esp = "corbeau" if nuit or b in [0, 3, 5, 8] else ("pigeon" if b == 1 else "goeland" if b in [6, 4] else "corbeau"); vit = 8.0 if nuit else rng.randf_range(9.5, 13.0); dur = (r * 2.2 + 30.0) / vit; t = 0.0; vu += 1; var n := rng.randi_range(4, 7) if nuit else rng.randi_range(5, 11)
		for i in n: var l := (i + 1) / 2; V.append([Vector3((1.0 if i % 2 else -1.0) * l * rng.randf_range(1.2, 1.9), rng.randf_range(-0.7, 0.7), l * rng.randf_range(1.1, 1.8)), rng.randf(), nuit])
	var mm: MultiMesh = ois[esp]; p += d * vit * dt
	if t > dur: mm.visible_instance_count = 0; V.clear(); t = -rng.randf_range(3.0, 6.5); return
	var X := d.cross(Vector3.UP); mm.visible_instance_count = V.size(); var fo := smoothstep(0.0, 0.8, t) * smoothstep(dur, dur - 0.8, t)
	for i in V.size():
		var q: Array = V[i]; var w: Vector3 = q[0]; var g: float = q[1]; var z := p + X * w.x + Vector3.UP * w.y - d * w.z; var dir := d
		if q[2]: z += Vector3(sin(t * 3.1 + g * 40.0) * 2.2, sin(t * 4.3 + g * 60.0) * 1.3, cos(t * 2.7 + g * 50.0) * 2.0); dir = (d + X * cos(t * 3.1 + g * 40.0) * 0.8).normalized() # chauves-souris : vol haché
		else: z.y += sin(t * 0.9 + g * 6.0) * 0.5
		mm.set_instance_transform(i, Transform3D(Basis.looking_at(dir).scaled(Vector3.ONE * (0.34 if q[2] else Faune.TAILLE[esp] * 0.62) * maxf(fo, 0.01)), z)); mm.set_instance_custom_data(i, Color(0, 0, 0, g))
# --- papillons : autour d'un point d'herbe, à quelques mètres
func _papillons(dt: float, ici: Vector3, a: Atmos, v: float) -> void:
	var b := World.biome(ici.x, ici.z); var on: bool = v < 6.0 and a.nightf < 0.3 and a.rain < 0.2 and b in [0, 4, 5, 6, 7] and jeu.main.meteo.sz.x < 0.3
	if not on: pap.visible_instance_count = 0; cp = Vector3.INF; return
	if cp == Vector3.INF or cp.distance_to(ici) > 16.0:
		cp = Vector3.INF
		for i in 6: var an := rng.randf() * TAU; var q := ici + Vector3(cos(an), 0, sin(an)) * rng.randf_range(4.5, 8.0); q.y = World.height(q.x, q.z); if absf(q.y - ici.y) < 3.0 and World.route(q.x, q.z) > 2.0 and q.y > World.water_y(q.x, q.z) + 0.3: cp = q; break
		if cp == Vector3.INF: pap.visible_instance_count = 0; return
		P.clear(); for i in pap.instance_count: P.append(rng.randf())
	pap.visible_instance_count = P.size(); var s: float = jeu.main.atmos.time
	for i in P.size():
		var g: float = P[i]; var f := func(u: float) -> Vector3: return cp + Vector3(sin(u * 0.61 + g * 40.0) * 2.4 + sin(u * 1.9 + g * 11.0) * 0.5, 0.75 + g * 0.6 + sin(u * 2.7 + g * 23.0) * 0.28, cos(u * 0.53 + g * 57.0) * 2.4 + cos(u * 1.7 + g * 31.0) * 0.5)
		var z: Vector3 = f.call(s); var di: Vector3 = f.call(s + 0.08) - z; di.y *= 0.4; pap.set_instance_transform(i, Transform3D(Basis.looking_at(di.normalized() if di.length() > 0.001 else Vector3.FORWARD).scaled(Vector3.ONE * (0.040 + 0.022 * g)), z)); pap.set_instance_custom_data(i, Color(0, 0, 0, g))
# --- buissons roulés par le vent, dans le désert
func _buissons(dt: float, o: Vector3, a: Atmos) -> void:
	if World.biome(o.x, o.z) != 2: bui.visible_instance_count = 0; B.clear(); return
	var w := Vector3(a.wdir.x, 0, a.wdir.y).normalized()
	for q: Array in B.duplicate(): if (q[0] as Vector3).distance_to(o) > 95.0: B.erase(q)
	while B.size() < bui.instance_count:
		var x := w.cross(Vector3.UP); var z := o - w * rng.randf_range(30.0, 80.0) + x * rng.randf_range(-45.0, 45.0); z.y = World.height(z.x, z.z); B.append([z, rng.randf_range(2.2, 4.6), rng.randf() * TAU, rng.randf_range(0.28, 0.5), rng.randf() * 9.0])
	bui.visible_instance_count = B.size()
	for i in B.size():
		var q: Array = B[i]; var z: Vector3 = q[0]; var u: float = a.time + float(q[4]); var vi: float = q[1] * (0.55 + 0.45 * sin(u * 0.7)); z += w * vi * dt; z.y = World.height(z.x, z.z); q[0] = z; q[2] = float(q[2]) + vi * dt / float(q[3]); var sa := absf(sin(u * 2.1)) * 0.28 * vi / 4.0
		var sec := z.y > World.water_y(z.x, z.z) + 0.2; bui.set_instance_transform(i, Transform3D(Basis(Vector3.UP.cross(w).normalized(), float(q[2])).scaled(Vector3.ONE * float(q[3]) * (1.0 if sec else 0.001)), z + Vector3.UP * (float(q[3]) * 0.85 + sa))); bui.set_instance_custom_data(i, Color(0, 0, 0, 0.3))
