class_name Pose
## Animation procédurale : rotations locales des os (axes du monde en pose de repos). +x : membre pendu vers l'avant, buste vers l'arrière.
const H := 0; const DOS := 1; const TOR := 2; const COU := 3; const TET := 4; const BG := 5; const AG := 6; const MG := 7; const BD := 8; const AD := 9; const MD := 10; const CG := 11; const TG := 12; const PG := 13; const CD := 14; const TD := 15; const PD := 16
static func e(x: float, y := 0.0, z := 0.0) -> Quaternion: return Quaternion.from_euler(Vector3(x, y, z))
## Renvoie [rotations, décalage des hanches]
static func calc(J: PackedVector3Array, a: String, p: float, k := {}) -> Array:
	var R: Array[Quaternion] = []; R.resize(J.size()); for i in J.size(): R[i] = Quaternion.IDENTITY
	var T := Vector3.ZERO; var s := sin(p); var c := cos(p); var fl := true; var at: float = k.get("t", 0.0)
	match a:
		"marche", "course":
			var u := 0.0 if a == "marche" else 1.0; var A := lerpf(0.46, 0.86, u); var K := lerpf(0.95, 1.75, u); var bi := lerpf(0.02, 0.18, u)
			for g in 2:
				var q := p + PI * g; var th := bi + A * sin(q) * (1.0 if sin(q) > 0.0 else 0.85); var sw := maxf(0.0, cos(q + lerpf(0.25, 0.45, u))); var kn := -(lerpf(0.10, 0.28, u) + K * pow(sw, 1.4)); var o := 3 * g; R[CG + o] = e(th, 0.0, 0.02 * (1 - 2 * g)); R[TG + o] = e(kn); R[PG + o] = e(clampf(-(th + kn) * 0.75, -0.55, 0.45) - 0.35 * maxf(0.0, -sin(q)) * maxf(0.0, cos(q)))
				var ar := -sin(q) * lerpf(0.42, 0.85, u); var z := (1 - 2 * g) * lerpf(-0.07, -0.16, u); R[BG + o] = e(ar - 0.05, 0.0, z); R[AG + o] = e(lerpf(0.28, 1.55, u) + maxf(0.0, ar) * 0.45, 0.0, 0.0)
			R[H] = e(lerpf(-0.02, -0.10, u), s * lerpf(0.07, 0.12, u), c * 0.03); R[DOS] = e(lerpf(-0.03, -0.12, u), -s * lerpf(0.06, 0.10, u)); R[TOR] = e(lerpf(-0.02, -0.06, u), -s * lerpf(0.09, 0.16, u), -c * 0.02); R[COU] = e(lerpf(0.03, 0.12, u), s * 0.04); R[TET] = e(lerpf(0.02, 0.10, u), s * 0.04); T.y = u * 0.05 * absf(c); T.x = -c * 0.012
		"saut":
			for g in 2: var o := 3 * g; R[CG + o] = e(0.9 - 1.1 * g + 0.3 * at); R[TG + o] = e(-1.3 + 0.5 * g); R[PG + o] = e(-0.4); R[BG + o] = e(0.5 - 0.9 * g, 0.0, (1 - 2 * g) * -0.75); R[AG + o] = e(0.9)
			R[DOS] = e(-0.12); R[TET] = e(0.1); fl = false
		"nage":
			for g in 2: var q := p * 1.0 + PI * g; var o := 3 * g; R[CG + o] = e(0.15 + 0.30 * sin(q * 2.0)); R[TG + o] = e(-0.35 - 0.25 * sin(q * 2.0 + 1.0)); R[PG + o] = e(-0.9); R[BG + o] = Quaternion(Vector3.RIGHT, 1.55 + q) * e(0, 0, (1 - 2 * g) * -0.25); R[AG + o] = e(0.35 + 0.5 * maxf(0.0, sin(q)))
			R[H] = e(-1.36, 0.0, s * 0.18); R[COU] = e(0.55); R[TET] = e(0.55); fl = false; T.y = -0.78
		"assis", "volant", "moto", "banc":
			var cu: float = {"assis": 1.45, "volant": 1.35, "moto": 1.28, "banc": 1.5}[a]; var kn: float = {"assis": -1.35, "volant": -1.05, "moto": -1.75, "banc": -1.5}[a]; var ou: float = {"assis": 0.08, "volant": 0.10, "moto": 0.26, "banc": 0.10}[a]; var pe: float = {"assis": 0.10, "volant": 0.18, "moto": -0.62, "banc": 0.06}[a]
			for g in 2: var o := 3 * g; R[CG + o] = e(cu, 0.0, (1 - 2 * g) * -ou); R[TG + o] = e(kn); R[PG + o] = e(0.25); R[BG + o] = e(0.75, 0.0, (1 - 2 * g) * -0.10); R[AG + o] = e(0.75)
			R[H] = e(pe * 0.6); R[DOS] = e(pe * 0.4 + sin(p) * 0.006); R[COU] = e(-pe * 0.4); R[TET] = e(-pe * 0.55, 0.12 * sin(p * 0.5)); fl = false
			var la: float = k.get("lat", 0.0)
			if a == "moto": # il se déhanche dans le virage, rentre le buste, garde la tête droite et regarde la sortie ; il se couche à grande vitesse, se redresse au freinage, se lève sur les bosses
				var tu: float = k.get("tuck", 0.0); var fr: float = k.get("frein", 0.0); var le: float = k.get("leve", 0.0); var pn: float = k.get("pente", 0.0); var pb := pe - 0.30 * tu + 0.34 * fr - 0.16 * le - clampf(pn, -0.5, 0.5) * 0.55
				T = Vector3(la * 0.14, -absf(la) * 0.04 + 0.13 * le - 0.02 * tu, 0.09 * tu + 0.05 * fr - 0.05 * le); R[H] = e(pb * 0.55, -la * 0.10, -la * 0.11); R[DOS] = e(pb * 0.40, -la * 0.04, -la * 0.11); R[TOR] = e(pb * 0.12, 0.0, -la * 0.07); R[COU] = e(-pb * 0.45 + 0.08 * tu, -la * 0.24, la * 0.22); R[TET] = e(-pb * 0.55 + 0.10 * tu, -la * 0.34 + 0.05 * sin(p * 0.5), la * 0.30)
				var su: float = smoothstep(0.0, 1.0, k.get("plane", 0.0)) # en plein vol : il lâche les repose-pieds et s'allonge au-dessus de la selle
				if su > 0.0: T = T.lerp(Vector3(0, 0.34, 0.20), su); R[H] = R[H].slerp(e(-1.15), su); R[DOS] = R[DOS].slerp(e(0.10), su); R[TOR] = R[TOR].slerp(e(0.08), su); R[COU] = R[COU].slerp(e(0.42), su); R[TET] = R[TET].slerp(e(0.45), su); for g in 2: R[CG + 3 * g] = R[CG + 3 * g].slerp(e(0.05, 0.0, (1 - 2 * g) * -0.10), su); R[TG + 3 * g] = R[TG + 3 * g].slerp(e(-0.15), su)
			elif a == "volant" and la != 0.0: R[DOS] = R[DOS] * e(0.0, 0.0, la * 0.10); R[COU] = e(-pe * 0.4, 0.0, -la * 0.06); R[TET] = e(-pe * 0.55, 0.04 * sin(p * 0.5), -la * 0.06) # le regard vient d'auvolant.gd
			if a == "banc": R[BG] = e(0.55, 0, -0.08); R[BD] = e(0.55, 0, 0.08); R[AG] = e(0.95); R[AD] = e(0.95)
		"vol": # sac à dos volant : corps gainé, jambes qui traînent ; près du sol, elles descendent et se plient pour la réception
			var co: float = k.get("couche", 0.0); var so: float = k.get("sol", 0.0); var tt: float = k.get("tt", 0.0); var di: float = k.get("dir", 0.0); var av := maxf(co, 0.0)
			for g in 2: var o := 3 * g; var bt := 0.05 * sin(tt * 3.1 + g * 1.9) * (1.0 - so * 0.6); var re := maxf(-co, 0.0); R[CG + o] = e(lerpf(0.30 - 0.12 * av + 0.12 * g * (1.0 - av) + 0.55 * re, 0.62 - 0.26 * g, so) + bt, 0.0, (1 - 2 * g) * -0.03 - di * 0.22); R[TG + o] = e(lerpf(-0.30 + 0.16 * av + 0.10 * g - bt - 0.25 * re, -0.75 + 0.25 * g, so)); R[PG + o] = e(lerpf(-0.70, -0.02, so)); R[BG + o] = e(0.35, 0.0, (1 - 2 * g) * -0.20); R[AG + o] = e(0.9)
			R[DOS] = e(0.05 + 0.10 * av - 0.08 * so, 0.0, -di * 0.16); R[TOR] = e(0.04 + 0.06 * av, 0.0, -di * 0.12); R[COU] = e(0.42 * co, -di * 0.18, di * 0.20); R[TET] = e(0.52 * co - 0.05 * so, -di * 0.34, di * 0.28); fl = false
		"char": # debout dans le char : jambes écartées, genoux souples, il se penche contre la force
			var la: float = k.get("lat", 0.0); var va: float = k.get("av", 0.0); var se: float = k.get("sec", 0.0); var tt: float = k.get("tt", 0.0); var tr := se * 0.012 * sin(tt * 23.0) + 0.010 * sin(tt * 1.6); var pl := 0.07 + 0.04 * se + absf(va) * 0.10
			T = Vector3(la * 0.24, -pl + tr, -va * 0.18); R[H] = e(-0.10 - va * 0.30, 0.0, -la * 0.40); R[DOS] = e(-0.08 - va * 0.40, 0.0, -la * 0.45); R[TOR] = e(-0.04, 0.0, -la * 0.25); R[COU] = e(0.10 + va * 0.2, 0.0, la * 0.4); R[TET] = e(0.08 + va * 0.2, 0.0, la * 0.4); fl = false
			for g in 2: var o := 3 * g; R[BG + o] = e(0.9, 0.0, (1 - 2 * g) * -0.12); R[AG + o] = e(0.6); R[CG + o] = e(0.2); R[TG + o] = e(-0.3); R[PG + o] = e(0.1)
		"acclame":
			var w := absf(s); for g in 2: var o := 3 * g; R[BG + o] = e(2.75 + 0.25 * sin(p * 2.0 + g), 0.0, (1 - 2 * g) * (-0.30 - 0.12 * s)); R[AG + o] = e(0.35 + 0.35 * sin(p * 2.0 + g * 0.8)); R[CG + o] = e(0.10 + 0.22 * (1.0 - w)); R[TG + o] = e(-0.20 - 0.45 * (1.0 - w)); R[PG + o] = e(0.10 + 0.20 * (1.0 - w))
			R[TET] = e(0.12, 0.2 * sin(p * 0.5)); T.y = 0.07 * w
		"applaudit":
			var m := 0.10 * (0.5 + 0.5 * sin(p * 4.0)); for g in 2: var o := 3 * g; R[BG + o] = e(0.75, 0.0, (1 - 2 * g) * (-0.05 - m)); R[AG + o] = Quaternion(Vector3.UP, (2 * g - 1) * (0.95 - m * 5.0)) * e(1.25)
			R[TET] = e(0.02, 0.15 * sin(p)); R[DOS] = e(-0.03 + 0.01 * s)
		"telephone": R[BD] = e(0.62, 0.0, 0.06); R[AD] = Quaternion(Vector3.UP, 0.45) * e(1.50); R[COU] = e(-0.16); R[TET] = e(-0.24 + 0.02 * s, 0.06); R[BG] = e(-0.02, 0.0, -0.09); R[AG] = e(0.18); R[H] = e(0.0, 0.0, 0.03 * sin(p * 0.5)); R[CG] = e(0.04, 0, -0.04); R[CD] = e(0.02, 0, 0.05)
		"parle": R[BD] = e(0.35 + 0.18 * s, 0.0, 0.14 + 0.05 * c); R[AD] = Quaternion(Vector3.UP, 0.2 * c) * e(1.15 + 0.35 * sin(p * 2.0)); R[BG] = e(0.18 - 0.08 * c, 0.0, -0.10); R[AG] = e(0.75 + 0.18 * sin(p * 2.0 + 1.0)); R[TET] = e(0.05 * sin(p * 3.0), 0.16 * s); R[DOS] = e(-0.02, 0.06 * s); R[CG] = e(0.05, 0, -0.06); R[CD] = e(-0.03, 0, 0.06)
		"garde", "croupier", "mise", "boit", "photo", "sert", "chante", "joie", "danse", "accoude", "joue", "misea", "joiea", "boitassis": _salle(a, p, s, c, R); fl = not a in ["accoude", "joue", "misea", "joiea", "boitassis"]; T.y = 0.045 * absf(s) if a == "danse" else 0.0; T.x = 0.05 * c if a == "danse" else 0.0
		_: # attente
			R[BG] = e(-0.03 + 0.015 * s, 0.0, -0.10); R[BD] = e(-0.03 + 0.015 * s, 0.0, 0.10); R[AG] = e(0.22); R[AD] = e(0.24); R[DOS] = e(-0.01 + 0.012 * s); R[TOR] = e(-0.01 + 0.010 * s); R[TET] = e(0.02, 0.18 * sin(p * 0.37)); R[CG] = e(0.03, 0.10, -0.05); R[CD] = e(-0.02, -0.10, 0.05); R[TG] = e(-0.05); R[TD] = e(-0.03); T.x = 0.012 * sin(p * 0.5)
	if fl: T.y += sol(J, R)
	return [R, T]
## Décalage vertical pour que le pied le plus bas touche le sol
static func sol(J: PackedVector3Array, R: Array[Quaternion]) -> float:
	var m := 9.0
	for o in [0, 3]:
		var q := R[H] * R[CG + o]; var P := J[H] + R[H] * (J[CG + o] - J[H]) + q * (J[TG + o] - J[CG + o]); q = q * R[TG + o]; P += q * (J[PG + o] - J[TG + o]); q = q * R[PG + o]; var b := J[PG + o].y; m = minf(m, minf((P + q * Vector3(0, -b, 0.05)).y, (P + q * Vector3(0, -b, -0.15)).y))
	return -m
## Transformations globales (repère du personnage)
static func globales(J: PackedVector3Array, par: PackedInt32Array, R: Array[Quaternion], T: Vector3) -> Array[Transform3D]:
	var G: Array[Transform3D] = []; G.resize(J.size())
	for i in J.size(): var p := par[i]; G[i] = Transform3D(Basis(R[i]), J[i] + T) if p < 0 else G[p] * Transform3D(Basis(R[i]), J[i] - J[p])
	return G
## Bras ou jambe à deux os vers une cible (repère du personnage) ; pole : direction du coude
static func ik(J: PackedVector3Array, par: PackedInt32Array, R: Array[Quaternion], T: Vector3, a: int, cible: Vector3, pole: Vector3, main_: Variant = null) -> void:
	var G := globales(J, par, R, T); var S := G[a].origin; var l1 := J[a].distance_to(J[a + 1]); var l2 := J[a + 1].distance_to(J[a + 2]); var d := cible - S; var L := clampf(d.length(), 0.08, l1 + l2 - 0.002); d = d.normalized(); var x := (L * L + l1 * l1 - l2 * l2) / (2.0 * L); var h := sqrt(maxf(l1 * l1 - x * x, 0.0)); var n := (pole - d * pole.dot(d)).normalized(); var E := S + d * x + n * h; var W := S + d * L
	var P := G[par[a]].basis.get_rotation_quaternion(); var u0 := (J[a + 1] - J[a]).normalized(); var v0 := (J[a + 2] - J[a + 1]).normalized(); var q1 := _rot(u0, (E - S).normalized(), P * Vector3.FORWARD, P); R[a] = P.inverse() * q1; var q2 := _rot(v0, (W - E).normalized(), Vector3.ZERO, q1); R[a + 1] = q1.inverse() * q2
	if main_ is Quaternion: R[a + 2] = q2.inverse() * (main_ as Quaternion)
static func _rot(u: Vector3, v: Vector3, _r: Vector3, base: Quaternion) -> Quaternion: # rotation la plus courte depuis l'orientation du parent
	var w := base * u; return (Quaternion(w, v) if w.dot(v) > -0.9999 else Quaternion(Vector3.UP, PI)) * base
## Gestes des intérieurs (casino, boutiques) : debout, attablé, accoudé, au jeu
static func _salle(a: String, p: float, s: float, c: float, R: Array[Quaternion]) -> void:
	var U := func(v: float) -> Quaternion: return Quaternion(Vector3.UP, v)
	if a in ["accoude", "joue", "misea", "joiea", "boitassis"]: # assis : cuisses à plat, genoux pliés
		var hi := a in ["accoude", "joue"]; for g in 2: var o := 3 * g; R[CG + o] = e(1.22 if hi else 1.5, 0.0, (1 - 2 * g) * -0.12); R[TG + o] = e(-1.30 if hi else -1.5); R[PG + o] = e(0.12)
	else: R[CG] = e(0.03, 0.08, -0.06); R[CD] = e(-0.02, -0.08, 0.06); R[TG] = e(-0.05); R[TD] = e(-0.04)
	R[DOS] = e(-0.02 + 0.010 * s); R[TET] = e(0.0, 0.14 * sin(p * 0.5)); R[BG] = e(-0.02, 0.0, -0.10); R[AG] = e(0.24); R[BD] = e(-0.02, 0.0, 0.10); R[AD] = e(0.24)
	match a:
		"garde": for g in 2: var o := 3 * g; R[BG + o] = e(0.20, 0.0, (1 - 2 * g) * -0.06); R[AG + o] = U.call((2 * g - 1) * 0.92) * e(0.82)
		"croupier": R[BD] = e(0.58 + 0.12 * s, 0.0, 0.10); R[AD] = U.call(0.10 + 0.45 * s) * e(0.88 + 0.12 * c); R[BG] = e(0.46, 0.0, -0.10); R[AG] = U.call(-0.45) * e(0.95); R[DOS] = e(-0.10); R[COU] = e(-0.10); R[TET] = e(-0.16, 0.26 * sin(p * 0.5))
		"mise": R[H] = e(-0.06); R[DOS] = e(-0.16); R[BD] = e(0.72 + 0.14 * s, 0.0, 0.06); R[AD] = U.call(0.15) * e(0.62 - 0.16 * s); R[BG] = e(0.50, 0.0, -0.14); R[AG] = U.call(-0.25) * e(0.72); R[COU] = e(-0.02); R[TET] = e(-0.10, 0.18 * sin(p * 0.5))
		"boit", "boitassis": var k := smoothstep(0.1, 0.8, s); R[BD] = e(0.34 + 0.52 * k, 0.0, 0.10); R[AD] = U.call(0.30 + 0.42 * k) * e(1.32 + 0.78 * k); R[TET] = e(0.02 + 0.12 * k, 0.10 * sin(p * 0.5) * (1.0 - k)); if a == "boitassis": R[BG] = e(0.52, 0, -0.08); R[AG] = e(0.90)
		"photo": R[BD] = e(1.02, 0.0, 0.05); R[AD] = U.call(0.50) * e(0.98 + 0.03 * s); R[BG] = e(1.02, 0.0, -0.05); R[AG] = U.call(-0.50) * e(0.98 + 0.03 * s); R[TET] = e(0.05, 0.05 * s)
		"sert": var k := 0.08 * sin(p * 6.0); R[BD] = e(0.72 + k, 0.0, 0.16); R[AD] = U.call(0.55) * e(1.42 + k); R[BG] = e(0.62 + k, 0.0, -0.14); R[AG] = U.call(-0.62) * e(1.32 + k); R[TET] = e(0.02, 0.22 * s)
		"chante": R[BD] = e(0.86, 0.0, 0.10); R[AD] = U.call(0.42) * e(1.52); R[BG] = e(0.70 + 0.55 * s, 0.0, -0.55 - 0.25 * c); R[AG] = e(0.45 + 0.2 * c); R[DOS] = e(0.03 + 0.05 * s, 0.0, 0.05 * c); R[TET] = e(0.10 + 0.06 * s, 0.18 * c)
		"joie": var k := absf(sin(p)); R[BD] = e(1.9 + 0.7 * k, 0.0, 0.22); R[AD] = e(1.3 - 0.7 * k); R[BG] = e(0.5 + 0.2 * k, 0.0, -0.16); R[AG] = e(1.4); R[CG] = e(0.10 + 0.14 * (1.0 - k), 0.0, -0.08); R[TG] = e(-0.14 - 0.24 * (1.0 - k)); R[PG] = e(0.06 + 0.10 * (1.0 - k)); R[CD] = e(0.08 + 0.14 * (1.0 - k), 0.0, 0.08); R[TD] = e(-0.14 - 0.24 * (1.0 - k)); R[PD] = e(0.06 + 0.10 * (1.0 - k)); R[TET] = e(0.10)
		"joiea": var k := absf(sin(p)); for g in 2: var o := 3 * g; R[BG + o] = e(2.0 + 0.6 * k, 0.0, (1 - 2 * g) * -0.32); R[AG + o] = e(1.1 - 0.6 * k)
		"danse": # deux temps : le poids passe d'une jambe à l'autre, les bras suivent
			R[H] = e(0.0, 0.22 * s, 0.10 * c); R[DOS] = e(-0.02, -0.14 * s, -0.10 * c); R[TOR] = e(0.02, -0.16 * s, -0.06 * c); R[TET] = e(0.04, 0.10 * s, 0.06 * c); for g in 2: var q := p + PI * g; var o := 3 * g; var l := maxf(0.0, sin(q)); R[CG + o] = e(0.16 + 0.55 * l, 0.0, (1 - 2 * g) * -0.10); R[TG + o] = e(-0.24 - 0.85 * l); R[PG + o] = e(0.08 + 0.20 * l); R[BG + o] = e(1.5 + 0.9 * sin(q), 0.0, (1 - 2 * g) * -0.55); R[AG + o] = e(0.8 + 0.4 * cos(q))
		"accoude": R[H] = e(-0.10); R[DOS] = e(-0.24); R[TOR] = e(-0.08); R[COU] = e(0.16); R[TET] = e(0.12, 0.34 * sin(p * 0.5)); R[BG] = e(0.92, 0.0, -0.10); R[AG] = U.call(-0.75) * e(0.98); R[BD] = e(0.92 + 0.03 * s, 0.0, 0.10); R[AD] = U.call(0.70) * e(1.02 + 0.10 * s)
		"misea": R[DOS] = e(-0.12); R[BG] = e(0.62, 0.0, -0.12); R[AG] = U.call(-0.40) * e(0.98); R[BD] = e(0.78 + 0.10 * s, 0.0, 0.08); R[AD] = U.call(0.25) * e(0.80 - 0.12 * s); R[COU] = e(-0.06); R[TET] = e(-0.10, 0.22 * sin(p * 0.5))
		"joue": var k := smoothstep(0.72, 0.96, sin(p)); R[DOS] = e(-0.10); R[BD] = e(0.80 + 0.06 * k, 0.0, 0.02); R[AD] = U.call(0.18) * e(0.66 - 0.10 * k); R[BG] = e(0.46, 0.0, -0.08); R[AG] = e(0.95); R[COU] = e(0.02); R[TET] = e(0.04, 0.05 * s)
