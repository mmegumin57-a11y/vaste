class_name Gestes
## Gestes de Rato relevés sur de vraies personnes (docs/GESTES.md) : lecture, mélange, et membres amenés sur leurs appuis sans changer l'allure du geste.
class Prise:
	var n := 0; var boucle := false; var d := 1.0; var av := 0.0; var app: Array = []; var q: Array[Quaternion] = []; var t := PackedVector3Array(); var x := {} # images, durée, avancée d'un cycle, appuis, os, hanches
	var pose := [Vector3.ZERO, Vector3.ZERO] # où chaque pied se pose, vu du corps
static var P := {}
static func charger(J: PackedVector3Array) -> void:
	if not P.is_empty(): return
	var D: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/gestes.json"))
	for k: String in D.g:
		var c: Dictionary = D.g[k]; var o := Prise.new(); o.n = c.n; o.boucle = c.b > 0; o.d = c.d; o.av = c.av; o.app = c.app; o.x = c; var a: Array = c.q; o.q.resize(o.n * 17); o.t.resize(o.n)
		for i in o.n * 17: o.q[i] = Quaternion(a[i * 4], a[i * 4 + 1], a[i * 4 + 2], a[i * 4 + 3]).normalized()
		a = c.t; for i in o.n: o.t[i] = Vector3(a[i * 3], a[i * 3 + 1], a[i * 3 + 2]) * 0.0001
		c.erase("q"); c.erase("t"); P[k] = o
		if o.boucle and o.app.size() == 2 and k != "rampe":
			for g in 2: var Q := vide(); var T := lire(k, 0.5 * g, Q); o.pose[g] = (contact(J, Q, T, g)[0] as Vector3)
static func vide() -> Array[Quaternion]: var Q: Array[Quaternion] = []; Q.resize(23); Q.fill(Quaternion.IDENTITY); return Q
static func lire(k: String, x: float, Q: Array[Quaternion], miroir := false) -> Vector3: ## range la pose de la phase x (0 à 1) dans Q, renvoie le décalage des hanches ; un cycle à deux pas pose le pied gauche en 0, le droit en 0,5
	var c: Prise = P[k]; var u: float
	if c.boucle:
		u = fposmod(x, 1.0); if c.app.size() == 2: var m: float = fposmod(float(c.app[1][0]) - float(c.app[0][0]), 1.0); u = fposmod((u * 2.0 * m if u < 0.5 else m + (u - 0.5) * 2.0 * (1.0 - m)) + float(c.app[0][0]), 1.0)
		u *= c.n
	else: u = clampf(x, 0.0, 1.0) * (c.n - 1)
	var i := mini(int(u), c.n - 1); var w := u - i; var i2 := (i + 1) % c.n if c.boucle else mini(i + 1, c.n - 1); var a := i * 17; var b := i2 * 17; var T := c.t[i].lerp(c.t[i2], w)
	if not miroir:
		for o in 17: Q[o] = c.q[a + o].slerp(c.q[b + o], w)
		return T
	for o in 17: var s := o if o < 5 else (o + 3 if o < 8 or (o > 10 and o < 14) else o - 3); var r := c.q[a + s].slerp(c.q[b + s], w); Q[o] = Quaternion(r.x, -r.y, -r.z, r.w)
	return Vector3(-T.x, T.y, T.z)
static func meler(A: Array[Quaternion], B: Array[Quaternion], w: float) -> void: ## A glisse vers B
	if w <= 0.001: return
	for o in 17: A[o] = A[o].slerp(B[o], w)
static func bout(J: PackedVector3Array, par: PackedInt32Array, Q: Array[Quaternion], T: Vector3, a: int) -> Array: ## [racine du membre, articulation du milieu, bout, rotation du bout]
	var p := par[a]; var R := Quaternion.IDENTITY; var O := J[0] + T
	if p == 0: R = Q[0]; O += R * (J[a] - J[0])
	else: R = Q[0]; O += R * (J[1] - J[0]); R = R * Q[1]; O += R * (J[2] - J[1]); R = R * Q[2]; O += R * (J[a] - J[2])
	var r1 := R * Q[a]; var M := O + r1 * (J[a + 1] - J[a]); var r2 := r1 * Q[a + 1]; return [O, M, M + r2 * (J[a + 2] - J[a + 1]), r2 * Q[a + 2], R]
static func tend(J: PackedVector3Array, par: PackedInt32Array, Q: Array[Quaternion], T: Vector3, a: int, cible: Vector3, fin: Variant = null, tourne := 0.0) -> void: ## amène le bout du membre a sur la cible : la charnière plie, puis le membre pivote ; tourne : écarte le genou ou le coude
	var B := bout(J, par, Q, T, a); var O: Vector3 = B[0]; var R: Quaternion = B[4]; var u: Vector3 = B[1] - O; var v: Vector3 = B[2] - B[1]; var l1 := u.length(); var l2 := v.length(); var d := cible - O; var lm := l1 + l2 - 0.002; var la := lm * 0.965; var L := maxf(d.length(), maxf(absf(l1 - l2) + 0.02, 0.20)); if L > la: L = la + (lm - la) * (1.0 - exp(-(L - la) / (lm - la))) # presque tendu, il s'allonge en douceur : le genou ne claque pas
	var mq: Quaternion = B[3]
	var f0 := u.angle_to(v); var f1 := acos(clampf((L * L - l1 * l1 - l2 * l2) / (2.0 * l1 * l2), -1.0, 1.0)); Q[a + 1] = Q[a + 1] * Quaternion(Vector3.RIGHT, (f1 - f0) * (-1.0 if a > 10 else 1.0)); var fx := wrapf(2.0 * atan2(Q[a + 1].x, Q[a + 1].w), -PI, PI)
	if a > 10 and fx > -0.02: Q[a + 1] = Quaternion(Vector3.RIGHT, -0.02) # jamais à l'envers
	elif a < 10 and fx < 0.0: Q[a + 1] = Quaternion.IDENTITY
	var q1 := R * Q[a]; v = q1 * Q[a + 1] * (J[a + 2] - J[a + 1]); var c := (u + v).normalized(); d = d.normalized()
	if c.dot(d) > -0.9999: q1 = Quaternion(c, d) * q1
	if tourne != 0.0: q1 = Quaternion(d, tourne) * q1
	Q[a] = (R.inverse() * q1).normalized(); Q[a + 2] = ((q1 * Q[a + 1]).inverse() * (fin if fin is Quaternion else mq)).normalized(); var an := 2.0 * acos(clampf(absf(Q[a + 2].w), 0.0, 1.0)); var am := 1.05 if a > 10 else 1.75; if an > am: Q[a + 2] = Quaternion.IDENTITY.slerp(Q[a + 2], am / an) # une cheville ou un poignet ne se tord pas plus
static func contact(J: PackedVector3Array, Q: Array[Quaternion], T: Vector3, g: int) -> Array: ## [point du sol sous la cheville, cap du pied, inclinaison (+ : talon levé)]
	var a := 11 + 3 * g; var r1 := Q[0] * Q[a]; var K := J[0] + T + Q[0] * (J[a] - J[0]) + r1 * (J[a + 1] - J[a]); var r2 := r1 * Q[a + 1]; var A := K + r2 * (J[a + 2] - J[a + 1]); return sous(A, r2 * Q[a + 2])
static func sous(A: Vector3, F: Quaternion) -> Array:
	var f := F * Vector3.FORWARD; var r := F * Vector3.RIGHT; var y := atan2(-r.z, r.x); var i := -atan2(f.y, -f.x * sin(y) - f.z * cos(y)); var c := Allure.BOUT if i > 0.0 else Allure.TALON; return [A - Quaternion(Vector3.UP, y) * (c + Quaternion(Vector3.RIGHT, -i) * (Vector3(0, Allure.CHEV, 0) - c)), y, i]
static func coude(J: PackedVector3Array, par: PackedInt32Array, Q: Array[Quaternion], T: Vector3, a: int, pole: Vector3, w: float) -> void: ## tourne le coude (ou le genou) vers pole sans bouger la main
	var B := bout(J, par, Q, T, a); var d: Vector3 = ((B[2] as Vector3) - (B[0] as Vector3)).normalized(); var e: Vector3 = (B[1] as Vector3) - (B[0] as Vector3); e -= d * e.dot(d); var v := pole - d * pole.dot(d); if e.length() < 0.01 or v.length() < 0.05: return
	tend(J, par, Q, T, a, B[2], B[3], e.signed_angle_to(v, d) * w)
