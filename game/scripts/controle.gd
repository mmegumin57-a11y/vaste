class_name Controle
## Essai : surveille chaque image de Rato à pied. Articulations hors des limites humaines, membres dans un mur ou dans le sol, à-coups. Un scénario écrit « Controle.actif = true », puis « Controle.bilan() ».
static var actif := false
static var R := {}; static var avant: Array[Quaternion] = []; static var n := 0
const NOMS := ["bassin", "dos", "torse", "cou", "tête", "bras G", "coude G", "main G", "bras D", "coude D", "main D", "cuisse G", "genou G", "pied G", "cuisse D", "genou D", "pied D"]
const VMAX := 26.0 # rad/s : au-delà, un membre saute d'une pose à l'autre
static func _note(cle: String, v: float, tt: float) -> void:
	if not R.has(cle): R[cle] = [0, 0.0, 0.0]
	R[cle][0] += 1; if v > R[cle][1]: R[cle][1] = v; R[cle][2] = tt
static func voir(al: Allure, Q: Array[Quaternion], T: Vector3, dt: float) -> void:
	n += 1; var p := al.p; var X := p.get_global_transform_interpolated(); var ou: String = al.j.esc.genre if al.etat == "grimpe" else al.etat; var tt := al.tt
	for g in 2:
		var ge := Q[12 + 3 * g]; var co := Q[6 + 3 * g]; var a := 2.0 * atan2(ge.x, ge.w); a = wrapf(a, -PI, PI); var b := wrapf(2.0 * atan2(co.x, co.w), -PI, PI)
		if a > 0.05 or a < -2.75: _note(ou + " | genou %s hors limite" % "GD"[g], rad_to_deg(a - 0.05 if a > 0.0 else -2.75 - a), tt)
		if b < -0.12 or b > 2.75: _note(ou + " | coude %s hors limite" % "GD"[g], rad_to_deg(-b if b < 0.0 else b - 2.75), tt)
		var ga := Vector2(ge.y, ge.z).length() * 2.0; if ga > 0.30: _note(ou + " | genou %s tordu" % "GD"[g], rad_to_deg(ga), tt)
		var cu := (Q[11 + 3 * g] * Vector3.DOWN); var av := atan2(-cu.z, -cu.y); if cu.y > 0.80 or av < -1.15: _note(ou + " | cuisse %s trop levée" % "GD"[g], rad_to_deg(absf(av)), tt)
		var ec := asin(clampf(cu.x * (2 * g - 1), -1.0, 1.0)); if ec > 1.15 or ec < -0.65: _note(ou + " | cuisse %s écartée" % "GD"[g], rad_to_deg(ec), tt)
		var pi_ := 2.0 * acos(clampf(absf(Q[13 + 3 * g].w), 0.0, 1.0)); if pi_ > 1.35: _note(ou + " | cheville %s tordue" % "GD"[g], rad_to_deg(pi_), tt)
	for i in [1, 2, 3, 4]: var a := 2.0 * acos(clampf(absf(Q[i].w), 0.0, 1.0)); if a > [0.0, 0.75, 0.75, 0.95, 1.05][i]: _note(ou + " | %s tordu" % NOMS[i], rad_to_deg(a), tt)
	if avant.size() == Q.size() and dt > 0.004:
		for i in range(1, 17): var w := avant[i].angle_to(Q[i]) / dt; if w > VMAX: _note(ou + " | à-coup %s" % NOMS[i], w, tt)
	avant = Q.duplicate(); var G := Pose.globales(p.J, p.par, Q, T); var W := al.j.get_world_3d().direct_space_state
	var L := [[2, Vector3.ZERO, 4, Vector3(0, 0.06, -0.19), "tête"]]
	for g in 2: L.append([5 + 3 * g, Vector3.ZERO, 6 + 3 * g, Vector3.ZERO, "coude " + "GD"[g]]); L.append([6 + 3 * g, Vector3.ZERO, 7 + 3 * g, Vector3(0, -0.10, 0), "main " + "GD"[g]]); L.append([11 + 3 * g, Vector3.ZERO, 12 + 3 * g, Vector3.ZERO, "genou " + "GD"[g]]); L.append([12 + 3 * g, Vector3.ZERO, 13 + 3 * g, Vector3(0, -0.075, 0.03), "talon " + "GD"[g]]); L.append([12 + 3 * g, Vector3.ZERO, 13 + 3 * g, Vector3(0, -0.075, -0.14), "pointe " + "GD"[g]])
	for l: Array in L:
		al.j.rq.collision_mask = 3; al.j.rq.from = X * (G[l[0]] * (l[1] as Vector3)); al.j.rq.to = X * (G[l[2]] * (l[3] as Vector3)); var h := W.intersect_ray(al.j.rq); if h.is_empty(): continue
		var pr: float = -(al.j.rq.to - (h.position as Vector3)).dot(h.normal); if pr > 0.035: _note(ou + " | %s dans le décor" % l[4], pr * 100.0, tt)
static func bilan(titre := "") -> void:
	var K := R.keys(); K.sort(); print("CONTROLE %s : %d images, %d défauts" % [titre, n, K.size()]); for k: String in K: print("  CTL %s : %d images, max %.1f à t=%.2f" % [k, R[k][0], R[k][1], R[k][2]])
	R = {}; n = 0; avant = []
