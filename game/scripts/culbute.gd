class_name Culbute
## Corps souple de Rato pendant une chute : 13 points reliés, qui touchent le sol, les murs et les véhicules. Les articulations gardent un angle possible.
const HG := 0; const HD := 1; const EG := 2; const ED := 3; const TE := 4; const CG := 5; const CD := 6; const MG := 7; const MD := 8; const GG := 9; const GD := 10; const PG := 11; const PD := 12
const RAY := [0.12, 0.12, 0.085, 0.085, 0.135, 0.055, 0.055, 0.055, 0.055, 0.068, 0.068, 0.075, 0.075]
const POIDS := [0.6, 0.6, 0.7, 0.7, 0.9, 1.4, 1.4, 1.8, 1.8, 1.1, 1.1, 1.4, 1.4] # facilité à bouger
var j: Joueur
var P := PackedVector3Array(); var A := PackedVector3Array(); var V := PackedVector3Array() # positions, positions d'avant (vitesse), positions au pas précédent (affichage)
var L: Array = [] # [a, b, longueur, type] : 0 fixe, 1 au moins, 2 au plus
var t := 0.0; var calme := 0.0; var choc := 0.0; var touche := false; var gl := 0.8
func _init(jo: Joueur, s: Perso, v: Vector3) -> void:
	j = jo; var G := Pose.globales(s.J, s.par, s.R, s.T); var X := s.global_transform
	for q: Array in [[11, Vector3.ZERO], [14, Vector3.ZERO], [5, Vector3.ZERO], [8, Vector3.ZERO], [4, Vector3(0, 0.10, -0.03)], [6, Vector3.ZERO], [9, Vector3.ZERO], [7, Vector3.ZERO], [10, Vector3.ZERO], [12, Vector3.ZERO], [15, Vector3.ZERO], [13, Vector3.ZERO], [16, Vector3.ZERO]]: P.append(X * (G[q[0]] * (q[1] as Vector3)))
	var J := s.J; var r := [J[11], J[14], J[5], J[8], J[4] + Vector3(0, 0.10, -0.03), J[6], J[9], J[7], J[10], J[12], J[15], J[13], J[16]]
	for q: Array in [[0, 1], [2, 3], [0, 2], [1, 3], [0, 3], [1, 2], [4, 2], [4, 3], [2, 5], [3, 6], [5, 7], [6, 8], [0, 9], [1, 10], [9, 11], [10, 12]]: L.append([q[0], q[1], (r[q[0]] as Vector3).distance_to(r[q[1]]), 0])
	for q: Array in [[4, 0, 0.50], [4, 1, 0.50], [9, 2, 0.36], [10, 3, 0.36], [11, 0, 0.34], [12, 1, 0.34], [7, 2, 0.24], [8, 3, 0.24], [9, 10, 0.13], [11, 12, 0.15], [5, 1, 0.24], [6, 0, 0.24], [7, 1, 0.20], [8, 0, 0.20], [7, 0, 0.16], [8, 1, 0.16], [7, 4, 0.20], [8, 4, 0.20], [11, 1, 0.24], [12, 0, 0.24]]: L.append([q[0], q[1], q[2], 1])
	for q: Array in [[9, 10, 0.60], [11, 12, 0.95], [4, 0, 0.74], [4, 1, 0.74], [9, 2, 0.90], [10, 3, 0.90]]: L.append([q[0], q[1], q[2], 2])
	var wh := (r[0] as Vector3).distance_to(r[1]); var lc := (r[0] as Vector3).distance_to(r[9]) # une cuisse ne croise pas l'autre et ne s'ouvre pas plus qu'une vraie
	for q: Array in [[9, 1], [10, 0]]: L.append([q[0], q[1], sqrt(wh * wh + lc * lc - 2.0 * wh * lc * 0.34), 1]); L.append([q[0], q[1], sqrt(wh * wh + lc * lc + 2.0 * wh * lc * 0.75), 2])
	var c := centre(); var ax := Vector3(v.z, 0, -v.x).limit_length(1.0); var h := 1.0 / Engine.physics_ticks_per_second; A.resize(13); V = P.duplicate()
	for i in 13: var w := v + ax.cross(P[i] - c) * clampf(v.length() * 0.55, 0.8, 5.0) + Vector3(sin(i * 7.3), 0, cos(i * 4.1)) * 0.35; A[i] = P[i] - w * h
	gl = 0.97 if World.biome(c.x, c.z) == 3 and c.y > 300.0 else 0.84
func centre() -> Vector3: return (P[0] + P[1] + P[2] + P[3]) * 0.25
func bassin() -> Vector3: return (P[0] + P[1]) * 0.5
func vitesse() -> Vector3: return (P[0] - A[0] + P[1] - A[1] + P[2] - A[2] + P[3] - A[3]) * 0.25 * Engine.physics_ticks_per_second
func pas(dt: float) -> void:
	t += dt; V = P.duplicate(); var es := j.get_world_3d().direct_space_state; var Q := j.rq; Q.collision_mask = 3; var am := pow(0.35, dt); var pr := smoothstep(0.7, 0.1, t); var B := _tronc(); var c := centre(); var we := World.vague(c.x, c.z) if World.height(c.x, c.z) < World.water_y(c.x, c.z) else -999.0
	for i in 13:
		var v := (P[i] - A[i]) * am; var ac := Vector3(0, -19.0, 0); if P[i].y < we: ac.y = 7.0; v *= pow(0.06, dt)
		if i == MG or i == MD: ac += (P[TE] - B.z * 0.22 - P[i]) * 34.0 * pr # les mains protègent la tête, les genoux se plient
		elif i >= PG: ac += (P[i - 11] - P[i]) * 9.0 * pr
		A[i] = P[i]; P[i] += v.limit_length(0.5) + ac * dt * dt
	for n in 9:
		for q: Array in L:
			var a: int = q[0]; var b: int = q[1]; var d := P[b] - P[a]; var l := d.length(); if l < 1e-5 or (q[3] == 1 and l >= q[2]) or (q[3] == 2 and l <= q[2]): continue
			var w: float = POIDS[a] + POIDS[b]; var k := d * ((l - float(q[2])) / l / w); P[a] += k * POIDS[a]; P[b] -= k * POIDS[b]
		if n % 3 == 0: _plis()
	choc = 0.0; touche = false; var ex := 0.0
	for i in 13:
		var r: float = RAY[i]; var d := P[i] - V[i]; var l := d.length()
		if l > 0.004:
			Q.from = V[i]; Q.to = P[i] + d / l * r * 0.7; var h := es.intersect_ray(Q); if not h.is_empty() and (h.normal as Vector3).dot(d) < 0.0: _contact(i, h.position, h.normal, r, h.collider)
		Q.from = P[i] + Vector3.UP * 0.45; Q.to = P[i] + Vector3.DOWN * r; var g := es.intersect_ray(Q); if not g.is_empty() and (g.normal as Vector3).y > 0.25: _contact(i, g.position, g.normal, r, g.collider)
		var y := World.height(P[i].x, P[i].z); if P[i].y < y - 1.2 and not j.jeu.souterrain(P[i]): P[i].y = y + r; A[i] = P[i]
		ex = maxf(ex, (P[i] - A[i]).length() / dt)
	calme = calme + dt if ex < 1.2 and touche else maxf(calme - dt * 2.0, 0.0)
func _contact(i: int, q: Vector3, n: Vector3, r: float, _o: Object) -> void:
	var e := r - (P[i] - q).dot(n); if e <= 0.0: return
	touche = true; var v := P[i] - A[i]; var vn := v.dot(n); choc = maxf(choc, -vn * Engine.physics_ticks_per_second); P[i] += n * e; var vt := v - n * vn
	if n.y > 0.55 and vt.length() * Engine.physics_ticks_per_second < 0.30: vt = Vector3.ZERO # il accroche au lieu de ramper dans la pente
	A[i] = P[i] - vt * pow(lerpf(gl, 0.78, smoothstep(1.8, 3.6, t)), 120.0 / Engine.physics_ticks_per_second) - n * maxf(-vn, 0.0) * 0.12
func _tronc() -> Basis:
	var h := (P[2] + P[3] - P[0] - P[1]).normalized(); var x := (P[1] - P[0] + P[3] - P[2]).normalized(); x = (x - h * x.dot(h)).normalized(); return Basis(x, h, x.cross(h))
func _plis() -> void: # genoux vers l'avant, coudes vers l'arrière
	var f := -_tronc().z
	for g in 2:
		for q: Array in [[HG + g, GG + g, PG + g, f], [EG + g, CG + g, MG + g, -f]]:
			var a := P[q[0]]; var c := P[q[2]]; var m: Vector3 = P[q[1]] - Geometry3D.get_closest_point_to_segment(P[q[1]], a, c); var s := m.dot(q[3]); if s < 0.0: var k: Vector3 = (q[3] as Vector3) * -s; P[q[1]] += k * 0.55; P[q[0]] -= k * 0.15; P[q[2]] -= k * 0.35
func pose(p: Perso, I: Transform3D, Q: Array[Quaternion]) -> Vector3: ## squelette d'après les points ; renvoie le décalage du bassin
	var f := clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0); var W := PackedVector3Array(); for i in 13: W.append(I * V[i].lerp(P[i], f))
	var hb := (W[0] + W[1]) * 0.5; var ha := (W[2] + W[3]) * 0.5; var up := (ha - hb).normalized(); var B := _base(W[1] - W[0], up); var C := _base(W[3] - W[2], up); var qh := B.get_rotation_quaternion(); var qt := C.get_rotation_quaternion(); var J := p.J
	Q[0] = qh; Q[1] = Quaternion.IDENTITY.slerp(qh.inverse() * qt, 0.5); Q[2] = Q[1].inverse() * qh.inverse() * qt
	var nk := ha + qt * Vector3(0, 0.04, 0); var d := qt.inverse() * (W[TE] - nk).normalized(); var q := Quaternion(Vector3(0, 0.16, -0.05).normalized(), d); var an := q.get_angle(); if an > 0.9: q = Quaternion.IDENTITY.slerp(q, 0.9 / an)
	Q[3] = Quaternion.IDENTITY.slerp(q, 0.5); Q[4] = Q[3]
	for g in 2: _membre(J, Q, qt, 5 + 3 * g, W[EG + g], W[CG + g], W[MG + g]); _membre(J, Q, qh, 11 + 3 * g, W[HG + g], W[GG + g], W[PG + g]); Q[13 + 3 * g] = Pose.e(-0.35)
	for i in range(17, Q.size()): Q[i] = Pose.e([0.75, 0.45, 0.05, -0.10, -0.12, -0.12][i - 17] as float, 0.12 * sin(t * 3.0 - i))
	return hb - qh * ((J[11] + J[14]) * 0.5 - J[0]) - J[0]
func _base(x: Vector3, up: Vector3) -> Basis: x = (x - up * x.dot(up)).normalized(); return Basis(x, up, x.cross(up))
var tw := {}
func _membre(J: PackedVector3Array, Q: Array[Quaternion], par: Quaternion, a: int, o: Vector3, m: Vector3, b: Vector3) -> void: ## le coude et le genou sont des charnières : le bras ou la cuisse tourne sur lui-même pour les orienter, dans la limite du possible
	var q1 := Pose._rot((J[a + 1] - J[a]).normalized(), (m - o).normalized(), Vector3.ZERO, par); var v := q1.inverse() * (b - m).normalized(); var sg := 1.0 if a < 11 else -1.0; var ho := Vector2(v.x, v.z).length()
	var ph := atan2(-sg * v.x, -sg * v.z); var lim := 1.5 if a < 11 else 0.7; var pc := clampf(ph, -lim, lim) * smoothstep(0.08, 0.40, ho); pc = lerpf(float(tw.get(a, pc)), pc, 0.25); tw[a] = pc
	Q[a] = par.inverse() * q1 * Quaternion(Vector3.UP, pc); Q[a + 1] = Quaternion(Vector3.RIGHT, sg * clampf(atan2(maxf(ho * cos(ph - pc), 0.0), -v.y), 0.03, 2.6))
