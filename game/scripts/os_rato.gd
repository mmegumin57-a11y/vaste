class_name OsRato
## Os d'appoint de Rato, calculés après chaque pose : épaules qui suivent les bras, torsion de la peau, orteils, doigts, paupières, regard, mâchoire, nez, oreilles.
const B := 23 # clavG, brasTG, avTG, cuisTG, ortG, puis les mêmes à droite
const MA := 33; const NEZ := 34; const VI := 35; const DO := 45
var p: Perso
var J: PackedVector3Array
var ore := Vector3.ZERO # déplacement voulu du bout des oreilles
var prise := NAN # -1 doigts écartés, 0 relâchés, 1 poing ; NAN : choisi selon l'animation
var ferm := [NAN, NAN]; var tape := 0.0 # prise de chaque main, prioritaire ; doigts qui battent la mesure (coups par seconde)
var tend := NAN # yeux : 0 grands ouverts, 1 fermés ; NAN : clignements seuls
var souffle := 0.0 # essoufflement, 0 à 1
var gueule := 0.0 # ouverture voulue de la mâchoire
var main_ := [0.0, 0.0]
var t := 0.0; var cli := 2.0; var oeil := Vector2.ZERO; var vise := Vector2.ZERO; var t_oeil := 0.0; var ferme := 0.0; var gu := 0.0; var tic := 3.0; var tic_g := 0; var flair := 0.0
var rng := RandomNumberGenerator.new()
func _init(q: Perso) -> void: p = q; J = q.J.duplicate(); rng.randomize()
static func torsion(q: Quaternion, a: Vector3) -> Quaternion: ## part de la rotation autour de l'axe a
	var d := a.x * q.x + a.y * q.y + a.z * q.z; var r := Quaternion(a.x * d, a.y * d, a.z * d, q.w); var l := sqrt(d * d + q.w * q.w); return r / l if l > 0.001 else Quaternion.IDENTITY
func maj(dt: float) -> void:
	dt = minf(dt, 0.1); t += dt; var sk := p.sk; var R := p.R
	for g in 2:
		var s := 2.0 * g - 1.0; var o := B + 5 * g; var b := 5 + 3 * g; var c := 11 + 3 * g
		var ax := (J[b + 1] - J[b]).normalized(); var q := R[b]; var tw := torsion(q, ax); var sw := q * tw.inverse(); var d := q * ax
		var tenu: bool = p.cibles.has("mainD" if g == 1 else "mainG"); var le := clampf(d.y + 0.75, 0.0, 1.7) * (0.0 if tenu else 1.0); var kl := Quaternion(Vector3.BACK, s * le * 0.26) * Quaternion(Vector3.UP, s * clampf(-d.z, -0.6, 1.0) * (0.0 if tenu else 0.16)) # l'épaule monte et avance avec le bras
		var v := J[b] - J[o]; var dec := kl * v - v; sk.set_bone_pose_rotation(o, kl); sk.set_bone_pose_position(b, J[b] - J[2] + dec); sk.set_bone_pose_position(o + 1, J[b] - J[2] + dec); sk.set_bone_pose_rotation(o + 1, sw.normalized())
		sk.set_bone_pose_rotation(o + 2, Quaternion.IDENTITY.slerp(torsion(R[b + 2], (J[b + 2] - J[b + 1]).normalized()), 0.7))
		ax = (J[c + 1] - J[c]).normalized(); sk.set_bone_pose_rotation(o + 3, (R[c] * torsion(R[c], ax).inverse()).normalized())
		var f := (R[0] * R[c] * R[c + 1] * R[c + 2]) * Vector3.FORWARD; sk.set_bone_pose_rotation(o + 4, Quaternion(Vector3.RIGHT, clampf(-asin(clampf(f.y, -1.0, 1.0)) * 0.8 - 0.05, 0.0, 0.62)))
		_doigts(g, s, tenu, dt)
	_visage(dt)
func _doigts(g: int, s: float, tenu: bool, dt: float) -> void:
	var v := prise
	if not is_nan(ferm[g]): v = ferm[g]
	elif is_nan(v): v = 0.86 if tenu else (0.55 if p.anim == "course" else 0.0)
	main_[g] = lerpf(main_[g], v, 1.0 - exp(-dt * 14.0)); var k: float = main_[g]; var o := DO + 15 * g; var sk := p.sk; var e := maxf(-k, 0.0); k = maxf(k, 0.0)
	for i in 4: # les doigts ne sont jamais tous pliés pareil
		var r := 0.16 + 0.05 * i + 0.035 * sin(t * 0.7 + i * 1.3 + g * 2.0); var ec := (i - 1.5) * (0.17 * e - 0.05 * k); var kt := k * (1.0 - 0.42 * pow(absf(sin(t * PI * tape - i * 0.30)), 4.0)) if tape > 0.0 and g == 1 and i < 3 else k
		sk.set_bone_pose_rotation(o + 3 * i, Quaternion(Vector3.RIGHT, -ec) * Quaternion(Vector3.BACK, -s * lerpf(r * (1.0 - e), 1.25, kt))); sk.set_bone_pose_rotation(o + 3 * i + 1, Quaternion(Vector3.BACK, -s * lerpf(r * 1.5 * (1.0 - e) + 0.04, 1.45, k))); sk.set_bone_pose_rotation(o + 3 * i + 2, Quaternion(Vector3.BACK, -s * lerpf(r * (1.0 - e), 0.85, k)))
	var a := Vector3(0.0, s * 0.62, -s * 0.78).normalized(); sk.set_bone_pose_rotation(o + 12, Quaternion(a, lerpf(0.12 - 0.35 * e, 0.62, k))); sk.set_bone_pose_rotation(o + 13, Quaternion(a, lerpf(0.10, 0.60, k))); sk.set_bone_pose_rotation(o + 14, Quaternion(a, lerpf(0.10, 0.70, k)))
func _visage(dt: float) -> void:
	var sk := p.sk; cli -= dt; if cli < -0.16: cli = rng.randf_range(1.6, 5.2) if rng.randf() > 0.18 else 0.10 # parfois deux clignements de suite
	var c := sin(clampf(-cli / 0.16, 0.0, 1.0) * PI); ferme = lerpf(ferme, 0.10 if is_nan(tend) else tend, 1.0 - exp(-dt * 16.0)); c = maxf(c, ferme)
	t_oeil -= dt
	if t_oeil < 0.0: t_oeil = rng.randf_range(0.5, 2.6); vise = Vector2(rng.randf_range(-0.20, 0.20), rng.randf_range(-0.10, 0.10)) # petits sauts du regard
	oeil = oeil.lerp(vise, 1.0 - exp(-dt * 30.0)); tic -= dt; if tic < -0.22: tic = rng.randf_range(1.5, 6.0); tic_g = rng.randi() % 3
	flair = maxf(flair - dt * 0.7, 0.0); if flair <= 0.0 and rng.randf() < dt * 0.22: flair = 1.0
	for g in 2:
		var s := 2.0 * g - 1.0; var o := VI + 5 * g; var ax := Vector3(s * 0.62, 0.10, -0.78).normalized(); var up := (Vector3.UP - ax * ax.y).normalized(); var k := up.cross(ax)
		sk.set_bone_pose_rotation(o, Quaternion(Vector3.UP, oeil.x) * Quaternion(Vector3.RIGHT, oeil.y)); sk.set_bone_pose_rotation(o + 1, Quaternion(k, 1.12 * c + oeil.y * -0.4)); sk.set_bone_pose_rotation(o + 2, Quaternion(k, -0.50 * c))
		var ti := sin(clampf(-tic / 0.22, 0.0, 1.0) * PI) * (0.22 if tic_g == g or tic_g == 2 else 0.0); var q := Quaternion(Vector3.RIGHT, clampf((ore.z - ore.y * 0.5) * 4.4, -0.5, 0.7)) * Quaternion(Vector3.BACK, clampf(-s * ore.x * 4.4, -0.4, 0.4)) * Quaternion(Vector3.UP, s * ti)
		sk.set_bone_pose_rotation(o + 3, q); sk.set_bone_pose_rotation(o + 4, q)
	gu = lerpf(gu, maxf(gueule, souffle * (0.16 + 0.07 * sin(t * 13.0))), 1.0 - exp(-dt * 14.0)); sk.set_bone_pose_rotation(MA, Quaternion(Vector3.RIGHT, 0.045 - gu)); var fl := minf(flair * 3.0, 1.0); sk.set_bone_pose_rotation(NEZ, Quaternion(Vector3.RIGHT, 0.035 * fl * sin(t * 34.0)) * Quaternion(Vector3.UP, 0.02 * fl * sin(t * 21.0)))
