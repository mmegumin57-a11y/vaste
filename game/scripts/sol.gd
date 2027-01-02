class_name Sol extends Node3D
## Collisions du monde, créées seulement autour des véhicules actifs : relief (tuiles de 128 m), constructions (blocs de 32 m), troncs et rochers.
const T := 128.0
var bati: Bati
var veg: Veg
var foyers: Array[Node3D] = []
var tuiles := {} # Vector2i → StaticBody3D
var blocs: Array = [] # file d'attente [clé, forme, corps]
var trous: Array
var t := 0.0
var cyl := {}

func setup(b: Bati, v: Veg) -> void:
	bati = b; veg = v; trous = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/holes.json"))
func pret(p: Vector3) -> bool: ## la tuile sous ce point est-elle complète ?
	var k := Vector2i(floori((p.x + 6144.0) / T), floori((p.z + 6144.0) / T))
	if not tuiles.has(k): return false
	for b: Array in blocs: if b[0] == k: return false
	return true
func force(p: Vector3) -> void: ## charge tout de suite autour d'un point (téléportation)
	_charge(p, 1); while not blocs.is_empty(): _bloc()
func _charge(p: Vector3, r: int) -> void:
	var c := Vector2i(floori((p.x + 6144.0) / T), floori((p.z + 6144.0) / T))
	for j in range(-r, r + 1): for i in range(-r, r + 1): var k := c + Vector2i(i, j); if not tuiles.has(k) and k.x >= 0 and k.y >= 0 and k.x < 96 and k.y < 96: _tuile(k)
func _physics_process(dt: float) -> void: Mes.deb(); _m_physics_process(dt); Mes.fin("sol")
func _m_physics_process(dt: float) -> void:
	t -= dt; if not blocs.is_empty(): _bloc()
	if t > 0.0: return
	t = 0.12; var garde := {}
	for f in foyers:
		if not is_instance_valid(f): continue
		var p := f.global_position; var v := Vector3.ZERO; if f is RigidBody3D: v = f.linear_velocity
		for q: Vector3 in [p, p + v * 0.9, p + v * 1.8]:
			var fx := (q.x + 6144.0) / T; var fz := (q.z + 6144.0) / T
			for o: Vector2 in [Vector2(0, 0), Vector2(0.4, 0.4), Vector2(-0.4, 0.4), Vector2(0.4, -0.4), Vector2(-0.4, -0.4)]:
				var k := Vector2i(floori(fx + o.x), floori(fz + o.y)); garde[k] = true
				if not tuiles.has(k) and k.x >= 0 and k.y >= 0 and k.x < 96 and k.y < 96: _tuile(k)
	for k: Vector2i in tuiles.keys():
		if garde.has(k): continue
		var loin := true
		for f in foyers: if is_instance_valid(f) and Vector2(f.global_position.x - (k.x + 0.5) * T + 6144.0, f.global_position.z - (k.y + 0.5) * T + 6144.0).length() < 230.0: loin = false
		if loin: Piquets.retire(k); tuiles[k].queue_free(); tuiles.erase(k); blocs = blocs.filter(func(b: Array) -> bool: return b[0] != k)
func _tuile(k: Vector2i) -> void:
	var b := StaticBody3D.new(); b.collision_layer = 1; b.collision_mask = 0; b.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var x0 := k.x * T - 6144.0; var z0 := k.y * T - 6144.0
	var n := int(T / World.cell); var h := PackedFloat32Array(); h.resize((n + 1) * (n + 1)); var o := 0
	for j in n + 1:
		var jj := mini(k.y * n + j, World.hn - 1) * World.hn
		for i in n + 1: h[o] = World.hd.decode_u16((jj + mini(k.x * n + i, World.hn - 1)) * 2) * (1600.0 / 65535.0) - 310.0; o += 1
	for q: Array in trous: # bouches de tunnel
		if absf(q[0] - x0 - 64.0) > 150.0 or absf(q[1] - z0 - 64.0) > 150.0: continue
		var a := Vector2(q[2], q[3]); o = 0
		for j in n + 1: for i in n + 1:
			var e := Vector2(x0 + i * World.cell - q[0], z0 + j * World.cell - q[1]); var al := e.dot(a); if al > -3.0 and al < q[9] + 2.0 and absf(e.dot(Vector2(-a.y, a.x)) - q[8] * al * al) < q[6] + 0.35 and h[o] > q[4] + q[5] * al - 0.4 and h[o] < q[4] + q[5] * al + q[7] + 0.4: h[o] = NAN
			o += 1
	var s := HeightMapShape3D.new(); s.map_width = n + 1; s.map_depth = n + 1; s.map_data = h; var c := CollisionShape3D.new(); c.shape = s; c.scale = Vector3(World.cell, 1, World.cell); c.position = Vector3(64, 0, 64); b.add_child(c)
	b.position = Vector3(x0, 0, z0); _arbres(k, b); add_child(b); tuiles[k] = b
	_mobilier(k, b); var F := bati.faces(k); if F.is_empty(): return
	var by := {}
	for i in range(0, F.size(), 3):
		var m := (F[i] + F[i + 1] + F[i + 2]) / 3.0; var g := Vector2i(int((m.x - x0) / 32.0), int((m.z - z0) / 32.0))
		if not by.has(g): by[g] = PackedVector3Array()
		by[g].append_array([F[i] - b.position, F[i + 1] - b.position, F[i + 2] - b.position])
	var d := StaticBody3D.new(); d.collision_layer = 1 | 16; d.collision_mask = 0; d.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; b.add_child(d)
	for g: Vector2i in by: blocs.append([k, by[g], d])
func _bloc() -> void:
	var t0 := Time.get_ticks_usec()
	while not blocs.is_empty() and Time.get_ticks_usec() - t0 < 1200:
		var q: Array = blocs.pop_front(); if not is_instance_valid(q[2]): continue
		if q[1] is Vector2i:
			var t3 := _boites(q[1].x, q[1].y, q[2].global_position, q[0])
			for i in 3: if not (t3[i] as PackedVector3Array).is_empty(): var s3 := ConcavePolygonShape3D.new(); s3.backface_collision = true; s3.set_faces(t3[i]); var c3 := CollisionShape3D.new(); c3.shape = s3; (q[2] if i == 0 else q[2].get_child(i - 1)).add_child(c3)
			continue
		var s := ConcavePolygonShape3D.new(); s.backface_collision = true; s.set_faces(q[1]); var c := CollisionShape3D.new(); c.shape = s; q[2].add_child(c)
var mob := PackedByteArray() # bancs, tables, poubelles, poteaux… (tools/world/mobilier.py)
func _mobilier(k: Vector2i, b: StaticBody3D) -> void:
	if mob.is_empty(): mob = Donnees.lire("res://assets/world/mobilier.bin")
	var c := (k.y * 96 + k.x) * 4; if mob.size() < 36868: return
	var i0 := mob.decode_u32(c); var i1 := mob.decode_u32(c + 4); if i0 == i1: return
	var d := StaticBody3D.new(); d.collision_layer = 1; d.collision_mask = 0; d.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; b.add_child(d)
	for m: int in [Piquets.SOUPLE, Piquets.LAMPADAIRE]: var e := StaticBody3D.new(); e.collision_layer = m; e.collision_mask = 0; e.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; d.add_child(e)
	while i0 < i1: blocs.append([k, Vector2i(i0, mini(i0 + 60, i1)), d]); i0 += 60
func _boites(i0: int, i1: int, o: Vector3, k: Vector2i) -> Array: ## [murs et meubles, piquets souples, lampadaires]
	var F := PackedVector3Array(); var F1 := PackedVector3Array(); var F2 := PackedVector3Array(); var V := mob.slice(36868 + i0 * 28, 36868 + i1 * 28).to_float32_array()
	for i in i1 - i0:
		var q := i * 7; var c := Vector3(V[q], V[q + 1], V[q + 2]) - o; var x := Vector3(cos(V[q + 3]), 0, sin(V[q + 3])); var z := Vector3(-x.z, 0, x.x) * V[q + 6]; x *= V[q + 4]; var h := Vector3(0, V[q + 5], 0)
		var A := c - x - z; var B := c + x - z; var C := c + x + z; var D := c - x + z
		var w := maxf(V[q + 4], V[q + 6]); var g := 1 if w <= Piquets.FIN and V[q + 5] >= 0.7 and V[q + 5] <= Piquets.HAUT else (2 if w <= 0.21 and V[q + 5] > Piquets.HAUT else 0); if g == 1: Piquets.ajoute(c + o, V[q + 5], k)
		var t12 := PackedVector3Array([A, B, B + h, A, B + h, A + h, B, C, C + h, B, C + h, B + h, C, D, D + h, C, D + h, C + h, D, A, A + h, D, A + h, D + h, A + h, B + h, C + h, A + h, C + h, D + h])
		if g == 0: F.append_array(t12)
		elif g == 1: F1.append_array(t12)
		else: F2.append_array(t12)
	return [F, F1, F2]
func _arbres(k: Vector2i, b: StaticBody3D) -> void:
	var i0 := veg.off[veg._key(k.x, k.y)]; var i1 := veg.off[veg._key(k.x, k.y) + 1]; var r := veg.rec
	for i in range(i0, i1):
		var q := i * 12; var sp := int(r[q + 6]); var s := r[q + 7] / 50.0; if sp >= 19: continue
		var p := Vector3(r.decode_u16(q) * 0.1875 - 6144.0, r.decode_u16(q + 2) / 65535.0 * 1600.0 - 310.0, r.decode_u16(q + 4) * 0.1875 - 6144.0) - b.position; var ray := 0.28 * s; if sp == 5: ray = 0.95 * s
		elif sp >= 16: ray = 0.9 * s
		ray = snappedf(clampf(ray, 0.1, 2.4), 0.1); if not cyl.has(ray): var n := CylinderShape3D.new(); n.radius = ray; n.height = 5.0 if sp < 16 else ray * 1.6; cyl[ray] = n
		var c := CollisionShape3D.new(); c.shape = cyl[ray]; c.position = p + Vector3(0, 2.0 if sp < 16 else ray * 0.3, 0)
		if sp >= 16: var ps := Veg.roche(p + b.position, s, 0.0); c.transform = Transform3D(ps.basis.orthonormalized(), ps.origin - b.position + ps.basis.y.normalized() * ray * 0.3)
		b.add_child(c)
