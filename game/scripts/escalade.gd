class_name Escalade
## Rato franchit : il enjambe une barrière, se hisse sur un mur, monte et descend aux échelles. Les mains et les pieds tiennent de vrais points ; le corps suit.
const J0 := 0.92 # hauteur des hanches debout
const MAX := 2.72 # plus haut rebord atteint en sautant du sol
var j: Joueur
var genre := "" # monte, passe, echelle, descend
var E := Vector3.ZERO; var f := Vector3.FORWARD; var co := Vector3.RIGHT; var h := 0.0; var ep := 9.0; var yF := 0.0; var bas := false
var t := 0.0; var D := 1.0; var KU: Array; var KY: Array; var KB: Array; var KR: Array # au fil du temps : avancée et hauteur des hanches, buste, roulis
var P := [[], []]; var M := [[], []] # appuis des pieds [arrive, repart, cheville, inclinaison] et des mains [approche, tient, lâche, loin, poignet, à plat]
var ech: Dictionary; var y := 0.0; var vy := 0.0; var file := false # échelle : hauteur, vitesse, glisse le long des montants
var v0 := 0.0; var ec0 := 0.0; var bruit := 0; var dtp := 1.0 / 60.0
func _init(o: Joueur) -> void: j = o
func actif() -> bool: return genre != ""
static func courbe(K: Array, x: float) -> float: ## passe par toutes les clés sans à-coup ni dépassement
	if x <= K[0][0]: return K[0][1]
	var n := K.size(); if x >= K[n - 1][0]: return K[n - 1][1]
	var i := 0; while x > K[i + 1][0]: i += 1
	var a: Array = K[i]; var b: Array = K[i + 1]; var l: float = b[0] - a[0]; var u := (x - float(a[0])) / l; var m0 := _pente(K, i) * l; var m1 := _pente(K, i + 1) * l; var u2 := u * u; var u3 := u2 * u
	return float(a[1]) * (2.0 * u3 - 3.0 * u2 + 1.0) + m0 * (u3 - 2.0 * u2 + u) + float(b[1]) * (3.0 * u2 - 2.0 * u3) + m1 * (u3 - u2)
static func _pente(K: Array, i: int) -> float:
	if K[i].size() > 2: return K[i][2]
	if i == 0 or i == K.size() - 1: return 0.0
	var a := (float(K[i][1]) - float(K[i - 1][1])) / (float(K[i][0]) - float(K[i - 1][0])); var b := (float(K[i + 1][1]) - float(K[i][1])) / (float(K[i + 1][0]) - float(K[i][0])); return 0.0 if a * b <= 0.0 else 2.0 * a * b / (a + b)
# --- ce qu'il y a devant ---
func _ray(a: Vector3, b: Vector3) -> Dictionary: j.rq.collision_mask = 3; j.rq.from = a; j.rq.to = b; return j.get_world_3d().direct_space_state.intersect_ray(j.rq)
func place(q: Vector3, haut: float) -> bool: ## Rato tient-il ici, pieds en q ?
	var c := CapsuleShape3D.new(); c.radius = 0.24; c.height = maxf(haut, 0.5); var s := PhysicsShapeQueryParameters3D.new(); s.shape = c; s.collision_mask = 3; s.exclude = [j.get_rid()]; s.transform.origin = q + Vector3.UP * (0.09 + c.height * 0.5); return j.get_world_3d().direct_space_state.intersect_shape(s, 1).is_empty()
func chercher(d: Vector3, portee: float, hmin: float, hmax: float) -> Dictionary: ## le rebord à franchir devant lui
	var q := j.global_position; var pr := {}; var dm := 9.0
	for a: float in [0.34, 0.55, 0.78, 1.02, 1.3, 1.65, 2.05, 2.45]:
		if a > hmax: break
		var o := q + Vector3.UP * a; var r := _ray(o, o + d * portee); if r.is_empty() or absf(r.normal.y) > 0.55: continue
		var l := o.distance_to(r.position); if l < dm - 0.02: dm = l; pr = r
	if pr.is_empty() or pr.collider is RigidBody3D: return {} # un véhicule : sa coque solide est plus basse que ce qu'on voit
	var fn := -Vector3(pr.normal.x, 0, pr.normal.z).normalized(); if fn.dot(d) < 0.5: return {}
	var W: Vector3 = pr.position; var haut := -1e9; var eh := 0.0
	for e: float in [0.03, 0.10, 0.22]:
		var c := W + fn * e; c.y = q.y + hmax + 0.12; var r := _ray(c, Vector3(c.x, q.y + 0.25, c.z)); if not r.is_empty() and r.normal.y > 0.62 and r.position.y > haut + (0.0 if e < 0.05 else 0.03): haut = r.position.y; eh = e
	var hh := haut - q.y; if hh < hmin or hh > hmax: return {}
	W += fn * maxf(eh - 0.05, 0.0); W.y = haut; var de := W - fn * 0.32
	if not _ray(Vector3(de.x, q.y + 0.9, de.z), Vector3(de.x, haut + 0.55, de.z)).is_empty() or not _ray(de + Vector3.UP * 0.30, W + fn * 0.40 + Vector3.UP * 0.30).is_empty(): return {}
	var R := {E = W, f = fn, h = hh, ep = 9.0, yF = haut, dist = dm}; var e := 0.12
	while e < 1.25: # épaisseur et sol de l'autre côté
		var c := W + fn * e; var r := _ray(c + Vector3.UP * 0.25, c + Vector3.DOWN * 5.0); if r.is_empty() or r.position.y < haut - 0.35: R.ep = e; var c2 := c + fn * 0.45; var r2 := _ray(c2 + Vector3.UP * 0.25, c2 + Vector3.DOWN * 5.0); R.yF = r2.position.y if not r2.is_empty() else -1e9; break
		e += 0.12
	var L := W + fn * minf(0.42, maxf(float(R.ep) * 0.5, 0.05)); var rl := _ray(L + Vector3.UP * 0.3, L + Vector3.DOWN * 0.3); R.pose = Vector3(L.x, rl.position.y if not rl.is_empty() else haut, L.z)
	R.passe = R.ep < 1.2 and hh < 1.32 and R.yF > q.y - 2.4 and place(Vector3(W.x, R.yF, W.z) + fn * (float(R.ep) + 0.50), 1.5)
	R.bas = not place(R.pose, 1.5); R.monte = R.ep > 0.34 and (not R.bas or place(R.pose, 0.55)); return R
# --- départs ---
func _pied(g: int) -> Array: var a: Allure.Pied = j.al.pieds[g]; return [-1.0, 0.0, j.al._cheville(a), 0.0] # l'appui qu'il quitte
func _pt(u: float, l: float, yy: float) -> Vector3: return Vector3(E.x, yy, E.z) + f * u + co * l
func _debut(g: String) -> void:
	genre = g; t = 0.0; bruit = 0; co = f.cross(Vector3.UP); ec0 = wrapf(atan2(-f.x, -f.z) - j.cap, -PI, PI); v0 = Vector2(j.velocity.x, j.velocity.z).length(); j.al.etat = "grimpe"; j.al.fondu(0.12); j.t_roule = 0.0; j.t_bute = 0.0; j.chute = 0.0; j.t_air = 0.0; j.t_appui = 0.0; KR = [[0.0, 0.0], [1.0, 0.0]]; dtp = 1.0 / Engine.physics_ticks_per_second
func monter(r: Dictionary) -> void: ## se hisser sur le rebord
	E = r.E; f = r.f; h = r.h; ep = r.ep; bas = r.bas; _debut("monte"); var q := j.global_position; var u0 := (q - E).dot(f); var Y := E.y; var hy := q.y + J0; var fin: Vector3 = r.pose; var uf := (fin - E).dot(f); var lat := (q - E).dot(co); E += co * lat; var bs := 0.36 if bas else 0.0
	var haut := h > 1.28; D = clampf(0.62 + 0.27 * h, 0.72, 1.36) * (0.86 if v0 > 4.0 else 1.0); var ha := minf(maxf(hy, Y - 0.98), Y - 0.35)
	if haut: # à deux mains, les pieds poussent sur le mur
		var x1 := 0.16 if j.is_on_floor() else 0.02; KU = [[0.0, u0], [x1, minf(u0, -0.36)], [0.34, -0.36], [0.60, -0.27], [0.80, 0.02], [1.0, uf]]; KY = [[0.0, hy], [x1, hy - (0.13 if x1 > 0.1 else 0.0)], [0.34, ha + 0.05], [0.60, Y + 0.10], [0.80, Y + 0.50], [1.0, fin.y + J0 - bs]]
		KB = [[0.0, 0.0], [x1, -0.14], [0.32, 0.10], [0.52, -0.40], [0.66, -0.88], [0.82, -0.72], [1.0, -0.45 if bas else -0.04]]
		for g in 2: var c := float(2 * g - 1); M[g] = [[x1 * 0.4, 0.24 + 0.03 * g, 0.80 + 0.05 * g, 0.96, _pt(0.06, c * 0.23, Y), true]]
		P[0] = [_pied(0), [0.36, 0.47, _pt(-0.15, -0.12, maxf(Y - 1.18, q.y + 0.30)), 0.75], [0.58, 0.70, _pt(-0.15, -0.13, Y - 0.72), 0.85], [0.92, 9.0, _pt(uf + 0.02, -0.10, fin.y + 0.088), 0.0]]; P[0][0][1] = x1 + 0.06
		P[1] = [_pied(1), [0.30, 0.56, _pt(-0.15, 0.13, maxf(Y - 1.36, q.y + 0.22)), 0.80], [0.74, 9.0, _pt(minf(0.20, uf + 0.05), 0.12, Y + 0.088), 0.0]]; P[1][0][1] = x1 + 0.02
	else: # une main, un pied dessus, il pousse
		KU = [[0.0, u0], [0.30, maxf(minf(u0 + 0.12, -0.30), -0.46)], [0.62, 0.0], [1.0, uf]]; KY = [[0.0, hy], [0.12, hy - 0.05], [0.34, lerpf(hy, Y + 0.45, 0.35)], [0.64, Y + 0.62], [1.0, fin.y + J0 - bs]]
		KB = [[0.0, 0.0], [0.28, -0.42], [0.58, -0.70], [0.80, -0.36], [1.0, -0.45 if bas else -0.03]]; M[0] = [[0.0, 0.20, 0.60, 0.80, _pt(0.10, -0.26, Y), true]]; M[1] = [[0.02, 0.24, 0.42, 0.58, _pt(0.08, 0.27, Y), true]] if h > 0.75 else []
		P[1] = [_pied(1), [0.36, 9.0, _pt(minf(0.17, uf + 0.03), 0.11, Y + 0.088), 0.0]]; P[1][0][1] = 0.10; P[0] = [_pied(0), [0.88, 9.0, _pt(uf - 0.02, -0.11, fin.y + 0.088), 0.0]]; P[0][0][1] = 0.46
	Sons.son("pas_herbe", 0.22, 0.95)
func passer(r: Dictionary) -> void: ## enjamber : une main posée, les jambes passent de côté
	E = r.E; f = r.f; h = r.h; ep = r.ep; yF = r.yF; bas = false; _debut("passe"); var q := j.global_position; var u0 := (q - E).dot(f); E += co * (q - E).dot(co); var Y := E.y; var hy := q.y + J0; var uf := ep + 0.50; var vit := clampf(v0, 2.4, 6.6); D = maxf((uf - u0) / vit, 0.46); var pv := vit * D; var hau := maxf(Y + 0.40, hy + 0.05)
	KU = [[0.0, u0, maxf(v0, 1.2) * D], [0.5, (u0 + uf) * 0.5, pv], [1.0, uf, minf(vit, 5.0) * D]]; KY = [[0.0, hy], [0.14, hy - 0.05], [0.50, hau], [0.90, yF + J0 - 0.14], [1.0, yF + J0 - 0.06]]
	KB = [[0.0, -0.10], [0.25, -0.40], [0.52, -0.58], [0.82, -0.30], [1.0, -0.16]]; KR = [[0.0, 0.0], [0.22, 0.14], [0.50, 0.50], [0.80, 0.10], [1.0, 0.0]]
	M[0] = [[0.0, 0.20, 0.56, 0.74, _pt(minf(ep * 0.5, 0.14), -0.24, Y), true]]; M[1] = []
	P[1] = [_pied(1), [0.44, 0.52, _pt(ep * 0.5 + 0.18, 0.36, Y + 0.30), -0.30], [0.86, 9.0, _pt(uf + 0.10, 0.10, yF + 0.088), 0.0]]; P[1][0][1] = 0.08; P[0] = [_pied(0), [0.52, 0.60, _pt(ep * 0.5 - 0.10, 0.30, Y + 0.24), 0.10], [0.99, 9.0, _pt(uf + 0.36, -0.10, yF + 0.088), 0.0]]; P[0][0][1] = 0.18
	Sons.son("pas_herbe", 0.22, 1.05)
func echelle(e: Dictionary, haut: bool) -> void:
	ech = e; f = -e.n; E = Vector3(e.w.x, e.t, e.w.z); vy = 0.0; file = false; var q := j.global_position
	if not haut: y = maxf(q.y, e.b); _debut("echelle"); j.al.fondu(0.30); return
	_debut("descend"); bas = false; var u0 := (q - E).dot(f); dec = (q - E).dot(co); D = 1.70; var Y := E.y; var la: float = ech.la; var so: float = ech.toit; KU = [[0.0, u0], [0.22, la + 0.32], [0.50, 0.08], [0.72, -0.30], [1.0, -0.50]]; KY = [[0.0, q.y + J0], [0.22, so + J0 - 0.05], [0.50, Y + 0.56], [0.72, Y + 0.20], [1.0, Y - 1.20 + J0]]; KB = [[0.0, 0.0], [0.26, -0.30], [0.52, -0.72], [0.74, -0.46], [1.0, -0.05]]
	for g in 2: var c := float(2 * g - 1); M[g] = [[0.10, 0.30, 0.64 + 0.12 * g, 0.80 + 0.12 * g, _pt(la * 0.5 + 0.05, c * 0.25, Y), true], [0.66 + 0.12 * g, 0.82 + 0.12 * g, 8.0, 9.0, _main_en(g, Y - 1.20), false]]
	P[1] = [_pied(1), [0.40, 0.62, _pt(la * 0.5, 0.12, Y + 0.088), 0.0], [0.86, 9.0, _rung(Y - 0.92, 0.12), 0.35]]; P[1][0][1] = 0.18; P[0] = [_pied(0), [0.70, 9.0, _rung(Y - 1.02, -0.12), 0.35]]; P[0][0][1] = 0.42
var dec := 0.0 # écart de côté rattrapé en rejoignant l'échelle
func _rung(yy: float, l: float) -> Vector3: var k := roundf((yy - float(ech.b)) / Echelles.PAS); return _pt(-Echelles.RECUL - 0.02, l, float(ech.b) + maxf(k, 1.0) * Echelles.PAS + 0.10)
# --- déroulement ---
func hanches(x: float) -> Vector3: var p := Vector3(E.x, courbe(KY, x), E.z) + f * courbe(KU, x); return p + co * dec * (1.0 - smoothstep(0.0, 0.4, x)) if genre == "descend" else p
func pas(dt: float, m: Vector2, d: Vector3) -> void: ## une image de physique
	if genre == "echelle": _pas_echelle(dt, m, d); return
	t += dt; var x := minf(t / D, 1.0); var a := j.global_position; j.global_position = hanches(x) - Vector3.UP * J0; j.velocity = (j.global_position - a) / dt; var kc := smoothstep(0.0, 0.28 if genre != "descend" else 0.42, x); j.cap = wrapf(atan2(-f.x, -f.z) - ec0 * (1.0 - kc), -PI, PI)
	if bruit == 0 and x > 0.24: bruit = 1; Sons.son("heurt", 0.13, 1.5)
	if bruit == 1 and x > (0.74 if genre == "monte" else 0.86): bruit = 2; j.pas(j.global_position, Vector3.UP, j.cap, 1, 4.0)
	if x >= 1.0: _fin()
func _fin() -> void:
	var g := genre
	if g == "descend": y = float(ech.t) - 1.20; dec = 0.0; genre = "echelle"; vy = 0.0; j.al.fondu(0.18); return
	genre = ""; j.velocity = f * (minf(v0, 5.5) if g == "passe" and v0 > 3.0 else 0.0); j.al.sorti(0.20, g == "passe" and v0 > 3.0)
	if g == "monte" and bas: j.baisser(2 if not place(j.global_position, 1.0) else 1)
func _pas_echelle(dt: float, m: Vector2, d: Vector3) -> void:
	var b: float = ech.b; var tt: float = ech.t; file = j.libre and (Input.is_action_pressed("descendre") or Cmd.tact.monte < -0.3); var vite: bool = Input.is_action_pressed("sprint") or Cmd.tact.turbo > 0.5
	var v := -6.5 if file else clampf(m.y * 1.2, -1.0, 1.0) * (2.3 if vite else 1.45); vy = move_toward(vy, v, dt * (14.0 if file else 9.0)); y += vy * dt
	var but := Vector3(E.x, y, E.z) - f * 0.50; var a := j.global_position; j.global_position = Vector3(lerpf(a.x, but.x, 1.0 - exp(-dt * 12.0)), y, lerpf(a.z, but.z, 1.0 - exp(-dt * 12.0))); j.velocity = Vector3(0, vy, 0); j.cap = lerp_angle(j.cap, atan2(-f.x, -f.z), 1.0 - exp(-dt * 12.0)); j.chute = 0.0
	var k := int(floorf(y / Echelles.PAS)); if k != bruit: bruit = k; if not file: Sons.son("heurt", 0.05, 2.0)
	if y <= b and vy <= 0.0: y = b; genre = ""; j.t_bas = 99.0 if file else j.t_bas; j.global_position.y = b + 0.02; if vy < -4.0: j.al.sorti(0.15, false); j.al.touche(4.0)
	if genre == "": j.velocity = Vector3.ZERO; if j.al.etat == "grimpe": j.al.sorti(0.25, false)
	if genre == "": return
	if y >= tt - 1.20 and vy > 0.0: # le bord du toit : il se hisse
		var la: float = ech.la; var so: float = ech.toit; var uf := la + 0.45; bas = false; _debut("monte"); h = 1.2; D = 1.35; var Y := E.y; KU = [[0.0, -0.50], [0.30, -0.34], [0.58, 0.10], [1.0, uf]]; KY = [[0.0, y + J0, 1.4 * D], [0.30, Y + 0.06], [0.58, Y + 0.58], [0.72, Y + 0.50], [1.0, so + J0 - 0.03]]; KB = [[0.0, 0.0], [0.30, -0.36], [0.58, -0.68], [0.80, -0.30], [1.0, -0.06]]
		for g in 2: var c := float(2 * g - 1); M[g] = [[-2.0, -1.0, 0.04 + 0.10 * g, 0.16 + 0.10 * g, _main_en(g, y), false], [0.06 + 0.10 * g, 0.18 + 0.10 * g, 0.64 + 0.08 * g, 0.88, _pt(la * 0.5 + 0.04, c * 0.25, Y), true]]
		P[0] = [[-1.0, 0.08, _rung(Y - 0.92, -0.12), 0.35], [0.20, 0.52, _rung(Y - 0.62, -0.12), 0.35], [0.88, 9.0, _pt(uf + 0.12, -0.11, so + 0.088), 0.0]]; P[1] = [[-1.0, 0.22, _rung(Y - 0.62, 0.12), 0.35], [0.46, 0.80, _pt(la * 0.5, 0.12, Y + 0.088), 0.0], [1.0, 9.0, _pt(uf - 0.04, 0.10, so + 0.088), 0.0]]; return
	if j.libre and Input.is_action_just_pressed("saut"): lacher()
func lacher() -> void: ## il saute en arrière
	genre = ""; j.velocity = -f * 2.6 + Vector3.UP * 2.4; j.al.saute(); j.t_air = 0.2; j.t_rep_g = 0.5
func rompre() -> void: genre = ""; if j.al.etat == "grimpe": j.al.etat = "sol"
# --- image ---
func pose(dt: float, _X: Transform3D, I: Transform3D, Q: Array[Quaternion]) -> Vector3:
	if genre == "echelle" or genre == "": return _pose_echelle(dt, I, Q)
	var x := clampf((t - (1.0 - Engine.get_physics_interpolation_fraction()) * dtp) / D, 0.0, 1.0); var b := courbe(KB, x); var ro := courbe(KR, x); var T := I * hanches(x) - Vector3.UP * J0; var v := clampf(j.velocity.y * 0.03, -0.2, 0.2)
	Q[0] = Pose.e(b * 0.60, 0.0, ro * 0.62); Q[1] = Pose.e(b * 0.24, 0.0, ro * 0.16); Q[2] = Pose.e(b * 0.20, 0.0, ro * 0.10); Q[3] = Pose.e(-b * 0.34 + v, 0.0, -ro * 0.34); Q[4] = Pose.e(-b * 0.44 + v, 0.0, -ro * 0.36)
	var br := smoothstep(0.0, 0.3, x) * smoothstep(1.0, 0.8, x)
	for g in 2:
		var c := 1 - 2 * g; var libre_ := genre == "passe" and g == 1; Q[5 + 3 * g] = Pose.e(0.10 + (0.10 if libre_ else 0.38) * br - b * 0.30, 0.0, c * -(0.12 + br * (0.75 if libre_ else 0.18))); Q[6 + 3 * g] = Pose.e(0.25 + 0.75 * br); Q[7 + 3 * g] = Pose.e(0.05)
	for g in 2: _main_vers(I, Q, T, g, x)
	for g in 2: _pied_vers(I, Q, T, g, x)
	return T
func _main_vers(I: Transform3D, Q: Array[Quaternion], T: Vector3, g: int, x: float) -> void:
	var os := j.p.os; if os: os.ferm[g] = NAN
	for m: Array in M[g]:
		var w := smoothstep(m[0], m[1], x) * (1.0 - smoothstep(m[2], m[3], x)); if w <= 0.0: continue
		saisir(Q, T, g, I * (m[4] as Vector3) + (I.basis * (-f * 0.05 + Vector3.UP * 0.045) if m[5] else Vector3.ZERO), m[5], w); if os: os.ferm[g] = (0.18 if m[5] else 0.9) * w
func saisir(Q: Array[Quaternion], T: Vector3, g: int, c: Vector3, plat: bool, w: float) -> void: ## la main g vers le poignet c ; à plat sur le rebord ou fermée sur un barreau
	var s := float(2 * g - 1); var S := Q.duplicate() as Array[Quaternion]; var mq := Quaternion(Vector3.BACK, s * 1.35) * Quaternion(Vector3.RIGHT, 1.40) if plat else Quaternion(Vector3.UP, s * -1.35) * Quaternion(Vector3.RIGHT, 2.55); var o := 5 + 3 * g
	Pose.ik(j.p.J, j.p.par, S, T, o, c, Vector3(s * 0.75, -0.35, 0.55), mq); for i in 3: Q[o + i] = Q[o + i].slerp(S[o + i], w)
func _pied_vers(I: Transform3D, Q: Array[Quaternion], T: Vector3, g: int, x: float) -> void:
	var L: Array = P[g]; var i := 0; while i < L.size() - 1 and x >= float(L[i + 1][0]): i += 1
	var c: Vector3 = L[i][2]; var a: float = L[i][3]
	if x > float(L[i][1]) and i < L.size() - 1:
		var n: Array = L[i + 1]; var u := clampf((x - float(L[i][1])) / (float(n[0]) - float(L[i][1])), 0.0, 1.0); var e := u * u * (3.0 - 2.0 * u); var ar := sin(PI * u); var de := (n[2] as Vector3) - c
		c = c.lerp(n[2], e) + Vector3.UP * ar * (0.06 + 0.10 * absf(de.dot(f))) - f * ar * clampf(de.y, 0.0, 1.0) * 0.22; a = lerpf(a, n[3], e) - 0.55 * ar * (1.0 if a < 0.2 else 0.3)
	_jambe(I, Q, T, g, c, a)
func _jambe(I: Transform3D, Q: Array[Quaternion], T: Vector3, g: int, c: Vector3, a: float) -> void: ## a : pointe levée
	var s := float(2 * g - 1); var F := (I.basis * Basis(Vector3.UP, atan2(-f.x, -f.z))).orthonormalized().get_rotation_quaternion() if genre != "descend" else Quaternion.IDENTITY; Pose.ik(j.p.J, j.p.par, Q, T, 11 + 3 * g, I * c, Vector3(s * 0.35, 0.30, -1.0).normalized(), F * Quaternion(Vector3.UP, s * -0.10) * Quaternion(Vector3.RIGHT, a))
func _main_en(g: int, yy: float) -> Vector3: var m := _membre(1.80, 0.5 * g, yy); return _pt(-Echelles.RECUL - 0.045 - 0.09 * float(m[1]), float(2 * g - 1) * 0.17, clampf(m[0], float(ech.b) + 0.6, float(ech.t)) - 0.055) ## poignet tenant son barreau
func _membre(C: float, o: float, yy: float) -> Array: ## barreau tenu ou en route vers le suivant : [hauteur, levée]
	var s := (yy + C - float(ech.b)) / (2.0 * Echelles.PAS) + o; var n := floorf(s); var u := clampf((s - n - 0.5) * 2.0, 0.0, 1.0); return [float(ech.b) + (n + u * u * (3.0 - 2.0 * u) - o) * 2.0 * Echelles.PAS, sin(PI * u)]
var gl := 0.0
func _pose_echelle(dt: float, I: Transform3D, Q: Array[Quaternion]) -> Vector3: ## main gauche et pied droit, puis l'inverse
	var yy := j.p.get_global_transform_interpolated().origin.y; var T := Vector3.ZERO; var s := (yy - float(ech.b)) / (2.0 * Echelles.PAS) * TAU; gl = move_toward(gl, 1.0 if file else 0.0, dt * 5.0); var os := j.p.os
	T.x = sin(s) * 0.022; T.z = 0.03 * gl; Q[0] = Pose.e(-0.10 + 0.05 * gl, sin(s) * 0.05, sin(s) * 0.05); Q[1] = Pose.e(0.04, -sin(s) * 0.05, -sin(s) * 0.05); Q[2] = Pose.e(0.05 + 0.10 * gl, -sin(s) * 0.05); var re := clampf(vy * 0.35, -0.55, 0.42); Q[3] = Pose.e(re * 0.45, 0.35 * gl); Q[4] = Pose.e(re * 0.55, 0.30 * gl + 0.10 * sin(s * 0.5))
	for g in 2:
		var c := float(2 * g - 1); var m := _membre(1.80, 0.5 * g, yy); var pm := _main_en(g, yy); var pr := _pt(-Echelles.RECUL - 0.05, c * 0.30, yy + 1.42)
		Q[5 + 3 * g] = Pose.e(1.6); saisir(Q, T, g, I * pm.lerp(pr, gl), false, 1.0); if os: os.ferm[g] = lerpf(0.95 - 0.7 * float(m[1]), 0.7, gl)
		var q := _membre(0.38, 0.5 - 0.5 * g, yy); var hp := maxf(float(q[0]) + 0.10, float(ech.b) + 0.088); var pp := _pt(-Echelles.RECUL - 0.03 - 0.11 * float(q[1]), c * 0.12, hp); _jambe(I, Q, T, g, pp.lerp(_pt(-Echelles.RECUL - 0.08, c * 0.31, yy + 0.24 + 0.10 * g), gl), lerpf(0.10 + 0.2 * float(q[1]), 0.2, gl))
	return T
