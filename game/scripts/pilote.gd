class_name Pilote extends Node
## Conducteur automatique : suit une trajectoire en adaptant sa vitesse aux virages. Sert aux adversaires et aux essais.
var v: Vehicule
var P: PackedVector3Array
var prof: PackedFloat32Array
var vir: PackedFloat32Array # vitesse limite du virage seul
var boucle := false
var i := 0
var tour := 0
var niveau := 0.9 # part de l'adhérence utilisée
var vmax := 999.0
var ecart := 0.0 # décalage latéral voulu
var ecart_c := 0.0
var actif := true
var bloque := 0.0
var recule := 0.0
var fini := false
var autres: Array = []
var W := PackedFloat32Array() # demi-largeur du couloir et décalage de la trajectoire idéale
var E := PackedFloat32Array()
var mult := 1.0 # allure (équilibrage de course)
var rail := false # loin du joueur ou en vol : suit exactement la trajectoire, sans physique
var toujours_rail := false
var u := 0.0
var vr := 0.0
var roulis := 0.0
var sol: Sol
var rattrapages := 0
var elan := 0.0 # temps depuis le départ : chacun garde d'abord son couloir
var fant := 0.0 # fantôme : traverse les autres voitures juste après une remise en piste
# --- caractère ---
const STYLES := { # freine : force du freinage ; virage : adhérence utilisée ; marge : place laissée aux autres (m) ; suit : distance derrière (m) ; ose : envie de doubler ; aspi : profite de l'aspiration ; defend : ferme la porte ; bourde : se rate sous la pression ; pluie : à l'aise sur le mouillé
	"regulier": {nom = "Régulier", freine = 1.0, virage = 1.012, marge = 0.15, suit = 1.2, ose = 1.0, aspi = 0.8, defend = 0.0, bourde = 0.0, pluie = 1.0, depart = 0.20},
	"fonceur": {nom = "Fonceur", freine = 1.07, virage = 0.985, marge = 0.0, suit = 0.7, ose = 1.7, aspi = 0.9, defend = 0.3, bourde = 1.0, pluie = 0.975, depart = 0.08},
	"prudent": {nom = "Prudent", freine = 0.92, virage = 1.02, marge = 0.45, suit = 3.0, ose = 0.6, aspi = 0.6, defend = 0.0, bourde = 0.0, pluie = 1.03, depart = 0.34},
	"malin": {nom = "Malin", freine = 0.98, virage = 0.998, marge = 0.15, suit = 0.9, ose = 1.3, aspi = 1.4, defend = 0.4, bourde = 0.15, pluie = 1.01, depart = 0.16},
	"coriace": {nom = "Coriace", freine = 1.03, virage = 1.003, marge = 0.05, suit = 1.0, ose = 0.9, aspi = 0.8, defend = 1.0, bourde = 0.3, pluie = 1.0, depart = 0.18},
}
const QUI := {"Nova": "malin", "Ilyas": "regulier", "Mei": "prudent", "Koval": "fonceur", "Adèle": "regulier", "Rocco": "fonceur", "Sato": "malin", "Inès": "coriace", "Bram": "coriace", "Lupe": "malin", "Oskar": "prudent", "Yara": "fonceur", "Django": "fonceur", "Freya": "coriace", "Tariq": "regulier", "Colette": "prudent"} # chacun garde son caractère d'une course à l'autre
var st: Dictionary = STYLES.regulier
static func course(ve: Vehicule, T: Dictionary, niv := 0.9, qui := "") -> Pilote: ## T : tracé préparé (points tous les 4 m, couloir)
	var p := Pilote.new(); p.v = ve; p.P = T.P; p.W = T.W; p.E = T.E; p.boucle = T.b; p.niveau = niv; p.st = STYLES[QUI.get(qui, "regulier")]; p.piege = T.get("piege", []); p._profil(); ve.add_child(p); return p
static func neuf(ve: Vehicule, pts: PackedVector3Array, b := false, niv := 0.9) -> Pilote:
	var p := Pilote.new(); p.v = ve; p.P = Reseau.lisse(pts, 4.0, b); p.boucle = b; p.niveau = niv; p._profil(); ve.add_child(p); p.i = Reseau.proche(p.P, ve.global_position) if ve.is_inside_tree() else 0; return p
var mu_ := 1.0; var hum_ := 0.0 # humidité du sol pour laquelle l'allure a été calculée
var ray := PackedFloat32Array() # rayon de chaque virage
func _ready() -> void: if v and "--course" in " ".join(OS.get_cmdline_user_args()): v.choc.connect(func(f: float, q: Vector3) -> void: if f > 4.0: var a := P[_k(i)]; var d := (P[_k(i + 1)] - a).normalized(); var g := q - a; journal.append([_k(i), int(v.vit * 3.6), "choc %.0f" % f, v.id, "av%.1f lat%.1f h%.1f auto%.1f" % [g.dot(d), g.dot(d.cross(Vector3.UP).normalized()) + (E[_k(i)] if not E.is_empty() else 0.0), g.y - d.y * g.dot(d), (v.global_position - a).dot(d.cross(Vector3.UP).normalized()) + (E[_k(i)] if not E.is_empty() else 0.0)]]))
func _profil() -> void: ## vitesse possible en chaque point : adhérence en virage, puis freinage à l'avance (ellipse d'adhérence)
	var n := P.size(); prof.resize(n); vir.resize(n); ray.resize(n); hum_ = Sols.hum; vif = smoothstep(0.945, 1.03, niveau); retard = 0.95 * clampf((float(v.c.kg) - 1000.0) / 2100.0, 0.0, 1.0) if v.genre in ["voiture", "quad"] else 0.0; soin = lerpf(1.0, lerpf(0.88, 0.76, vif), clampf((float(v.c.kg) - 1800.0) / 1300.0, 0.0, 1.0)) if v.genre in ["voiture", "quad"] else 1.0; var A := PackedFloat32Array(); A.resize(n); var terrestre := v.genre in ["voiture", "quad", "moto"]; var mu: float = v.c.grip * niveau * st.virage * lerpf(1.0, st.pluie, clampf(Sols.hum * 1.5, 0.0, 1.0)) * (0.88 if v.genre == "moto" else 1.0) * (lerpf(1.035, 1.0, vif) if v.genre in ["voiture", "quad"] else 1.0); mu_ = mu; rentre = 0.26 if v.genre == "moto" else clampf((float(v.d.get("la", 1.9)) * 0.5 - 0.85) / 3.4 + 0.05, 0.05, 0.3)
	for k in n:
		var a := P[_k(k - 3)]; var b := P[k]; var c := P[_k(k + 3)]; var u := Vector2(b.x - a.x, b.z - a.z); var w := Vector2(c.x - b.x, c.z - b.z); var an := absf(u.angle_to(w)); var r := u.length() / maxf(an, 0.0004); A[k] = mu; ray[k] = r
		if terrestre and not Sols._p.is_empty(): Sols.lire(b, b.y > World.height(b.x, b.z) + 1.2, v.c.off); A[k] = mu * Sols.mu * (1.0 - 0.18 * Sols.flaque) * (1.0 - 0.20 * Sols.mou) # sol mou : la voiture élargit, il faut de la marge
		vir[k] = sqrt(A[k] * 9.81 * r) * soin * _piege(k); prof[k] = minf(vir[k], v.vtop * 1.2)
	for tours in 2:
		for k in range(n - 1, -1, -1):
			var s := prof[_k(k + 1)] if k + 1 < n or boucle else (999.0 if not boucle else 0.0); var q := minf(s / vir[k], 1.0); prof[k] = minf(prof[k], sqrt(s * s + 2.0 * maxf(A[k] * 7.4 * st.freine - 9.81 * clampf((P[k].y - P[_k(k + 1)].y) * 0.25, 0.0, 0.3) * clampf((mu - A[k]) / mu * 3.0, 0.0, 1.0), 1.2) * 4.0 * sqrt(maxf(1.0 - q * q * q * q, 0.05))))
	prof_c = PackedFloat32Array(); if W.is_empty() or not terrestre: return
	prof_c.resize(n); for k in n: # de front, chacun garde sa file : virage pris moins large, donc moins vite
		var a := _file(k - 3); var b := _file(k); var c := _file(k + 3); var u := Vector2(b.x - a.x, b.z - a.z); var w := Vector2(c.x - b.x, c.z - b.z); prof_c[k] = minf(sqrt(A[k] * 9.81 * maxf(u.length() / maxf(absf(u.angle_to(w)), 0.0004) - W[k] * 0.5, 4.0)), prof[k])
	for tours in 2: for k in range(n - 1, -1, -1): var s := prof_c[_k(k + 1)]; if boucle or k + 1 < n: prof_c[k] = minf(prof_c[k], sqrt(s * s + 2.0 * maxf(A[k] * 5.6 * st.freine, 1.2) * 4.0))
var prof_c := PackedFloat32Array()
var vif := 0.0 # 0 jusqu'au niveau Normal, 1 en Légende. En dessous de Légende, un peu plus d'allure en virage rend le temps que coûte le freinage anticipé
var retard := 0.0 # temps de réponse de la direction (s), pour les véhicules lourds
var soin := 1.0 # prudence en virage : les lourds partent plus doucement, et chacun lève un peu le pied après une sortie
var piege: Array = [] # virages traîtres du tracé : [premier point, dernier point, part de la vitesse]
var appris := 1.0; var t_faute := 0.0
func _piege(k: int) -> float:
	var f := 1.0
	for z: Array in piege: if k >= int(z[0]) and k <= int(z[1]): f = minf(f, float(z[2]))
	return f
func _apprend(dt: float) -> void: ## sorti de la piste ou contre un mur : plus prudent dans les virages suivants, puis il reprend confiance
	t_faute -= dt; appris = minf(appris + dt * 0.0012, 1.0)
	if t_faute <= 0.0 and elan > 3.0 and v.vit > 5.0 and (large_ > 0.9 or v.dern_f > 3.0 and Engine.get_physics_frames() * dt - v.dernier_choc < 0.1 and not cote_a_cote): t_faute = 4.0; appris = maxf(appris - 0.045, 0.80)
var large_ := 0.0 # mètres hors du couloir
var glis := 0.0 # écart entre la file voulue et la position réelle : la voiture vise d'autant plus à l'intérieur
func _file(k: int) -> Vector3: return pt(k, -E[_k(k)]) # milieu de la route
func _k(k: int) -> int: return posmod(k, P.size()) if boucle else clampi(k, 0, P.size() - 1)
func pt(k: int, e := 0.0) -> Vector3:
	var a := P[_k(k)]; if e == 0.0: return a
	var d := (P[_k(k + 1)] - P[_k(k - 1)]); d.y = 0.0; if not W.is_empty(): var q := _k(k); e = clampf(e, -W[q] - E[q], W[q] - E[q])
	return a + d.normalized().cross(Vector3.UP) * e
func _physics_process(dt: float) -> void:
	if not actif or not is_instance_valid(v): return
	if absf(Sols.hum - hum_) > 0.34: _profil() # la pluie arrive ou la route sèche : l'allure est recalculée
	if rail: _sur_rail(dt); return
	var p := v.global_position; var n := P.size()
	for z in 12: # avance sur la trajectoire
		var a := P[_k(i)]; var b := P[_k(i + 1)]; if (p - b).dot(b - a) > 0.0: i += 1; if boucle and i >= n: i -= n; tour += 1
		else: break
	if not boucle and i >= n - 3: fini = true
	elan += dt; _ecarts(dt)
	if fant > 0.0: _fantome(dt)
	var mo := v.genre == "moto"; var rm := 99.0; for j in 5: rm = minf(rm, ray[_k(i + j)])
	rm = maxf(rm, 1.0); var a0 := P[_k(i)]; var a1 := P[_k(i + 1)]; var t0 := clampf((p - a0).dot(a1 - a0) / maxf((a1 - a0).length_squared(), 0.01), 0.0, 1.0); var dl := minf(maxf(5.0 + absf(v.vit) * (0.42 if not mo else 0.78), 8.0), sqrt(3.4 * rm) + 1.7) # visée raccourcie dans les épingles pour ne pas couper le virage
	var fi := i + t0 + clampf(dl / 4.0, 1.2, 22.0); var c := ptm(int(fi)).lerp(ptm(int(fi) + 1), fi - floorf(fi)); var l := v.global_transform.affine_inverse() * c
	if retard > 0.0 and v.vit > 4.0: # lourd : vise d'après le cap qu'il aura, en ne corrigeant que la rotation en trop par rapport au virage
		var m0 := P[_k(i - 1)]; var m1 := P[_k(i + 1)]; var m2 := P[_k(i + 3)]; var wd := -Vector2(m1.x - m0.x, m1.z - m0.z).angle_to(Vector2(m2.x - m1.x, m2.z - m1.z)) / 8.0 * v.vit; l = l.rotated(Vector3.UP, -clampf((v.angular_velocity.y - wd) * retard, -0.4, 0.4))
	var an := atan2(l.x, -l.z)
	if not mo: an = lerpf(atan(2.0 * v.emp * sin(an) / dl) * 1.3 / 1.9, an, smoothstep(16.0, 42.0, rm))
	var smax := minf(0.62, atan(v.emp * v.c.grip * 10.8 / maxf(v.vit * v.vit, 1.0)) + 0.125); v.dir = clampf(an * 1.9 / smax, -1.0, 1.0)
	if mo and v.vit > 3.0: _moto()
	var vt := minf(prof[_k(i + 1 + int(v.vit * 0.02))] * mult, vmax); var f := 0.0
	if ten > 0.0: vt = minf(vt, lerpf(vt, prof_c[_k(i + 1 + int(v.vit * 0.02))] * mult * 0.95, ten))
	if rate > 0.0: vt *= 0.95
	_apprend(dt); if appris < 1.0 and prof[_k(i + 1)] < v.vtop * 0.8: vt *= appris
	if large_ > 0.3: vt = maxf(vt * (1.0 - 0.10 * minf(large_, 2.0)), 5.0) # trop large : il lève le pied pour rentrer
	vt = minf(vt, _voie(dt, i + t0))
	if fini: v.gaz = 0.0; v.frein = 1.0 if v.vit > 0.5 else 0.0; v.main = 0.0; return
	if recule > 0.0: recule -= dt; v.gaz = 0.0; v.frein = 1.0; v.dir = -v.dir; v.main = 0.0; return
	f = vt - v.vit; v.gaz = clampf(f * 0.5, 0.0, 1.0) * (1.0 if not mo else 1.0 - 0.7 * pow(minf(v.vit / vir[_k(i + 1)], 1.0), 4.0)); v.frein = clampf(-f * 0.22 - 0.05, 0.0, 1.0); v.main = 0.0
	if not mo and v.genre in ["voiture", "quad"] and f < 0.8 and not W.is_empty(): # freinage anticipé : la force que demande la suite du tracé, sans attendre d'aller déjà trop vite
		var kf := i + 1 + int(v.vit * 0.02); var p0 := prof[_k(kf)]; var p1 := prof[_k(kf + 2)]; var dec := (p0 * p0 - p1 * p1) / 16.0
		if dec > 1.0: v.frein = clampf(v.frein + dec / (v.c.grip * 9.81) * smoothstep(0.8, -0.2, f), 0.0, 1.0); v.gaz *= 1.0 - smoothstep(0.8, 0.0, f)
	if v.vit < 1.2 and vt > 2.9: bloque += dt
	else: bloque = maxf(bloque - dt * 2.0, 0.0)
	if bloque > 1.8: recule = 1.3; bloque = -1.0; set_meta("rec", get_meta("rec", 0) + 1); if get_meta("rec") > 2: set_meta("rec", 0); remettre("bloqué")
	if p.distance_to(P[_k(i)]) > 40.0: remettre()
# --- choix du couloir ---
const COULOIRS := [0.0, -1.3, 1.3, -2.6, 2.6, -3.9, 3.9] # décalages essayés, en mètres
var couloir := 0.0 # couloir préféré quand la route est libre (duel : chacun le sien)
var t_voie := randf() * 0.12
var v_voie := 999.0
func _voie(dt: float, ici: float) -> float: ## huit fois par seconde : prend le couloir le moins gêné et renvoie la vitesse à ne pas dépasser derrière quelqu'un
	t_voie -= dt; if t_voie > 0.0: return v_voie
	t_voie = 0.12; v_voie = 999.0; var VL: Array[float] = []; var V: Array[Vector3] = [] # voisins : avance le long du tracé (m), écart latéral (m), vitesse (m/s)
	for o: Vehicule in autres:
		if o == v or not is_instance_valid(o) or o.global_position.distance_squared_to(v.global_position) > 6400.0: continue
		var q := o.global_position; var b := i; var bd := 1e9
		for z in range(-4, 21):
			var e := P[_k(i + z)].distance_squared_to(q)
			if e < bd: bd = e; b = i + z
		var t := P[_k(b + 1)] - P[_k(b - 1)]; t.y = 0.0; t = t.normalized(); var r := q - P[_k(b)]; V.append(Vector3((b - ici) * 4.0 + r.dot(t), r.dot(t.cross(Vector3.UP)), o.vit)); VL.append(o.linear_velocity.dot(t.cross(Vector3.UP)))
	cote_a_cote = false; if V.is_empty(): ecart = couloir; return v_voie
	var L: float = v.d.l; var large: float = float(v.d.la) + 0.55 + st.marge; var k := _k(i + 2); var g := -4.0; var dr := 4.0; var mieux := couloir; var cm := 1e9
	var ax := P[_k(i + 1)] - P[_k(i - 1)]; ax.y = 0.0; var lm := (v.global_position - P[_k(i)]).dot(ax.normalized().cross(Vector3.UP)) # où je suis vraiment
	if not W.is_empty(): g = -W[k] - E[k]; dr = W[k] - E[k]
	var vis := file_c - E[_k(i)] if ten > 0.5 else ecart_c; var net: float = float(v.d.la) + 0.3
	for n in V: # quelqu'un devant dans mon passage : rester derrière sans toucher
		if n.x < L * 0.75 or n.x > 70.0: continue
		var de := minf(absf(vis - n.y), absf(lm - n.y)); var li: float = n.x - L - st.suit - v.vit * 0.03
		if de < net: v_voie = minf(v_voie, maxf(n.z + (minf(li * 1.6, sqrt(9.0 * li)) if li > 0.0 else maxf(li * 1.6, -5.0)), 3.0))
	if not prof_c.is_empty(): # nos deux routes se croisent dans la demi-seconde : celui de derrière lève le pied avant de toucher
		var vl := v.linear_velocity.dot(ax.normalized().cross(Vector3.UP))
		for j in V.size():
			var n := V[j]; var dv := v.vit - n.z; if n.x < L * 0.4 or n.x > L + 1.5 + maxf(dv, 0.0) * 0.9: continue
			var la := n.y - lm; var lf := la + (VL[j] - vl) * 0.5
			if absf(la) < large + 1.2 and (absf(lf) < net or lf * la < 0.0) and absf(lf) < absf(la): v_voie = minf(v_voie, maxf(n.z - 0.8 + maxf(n.x - L - 0.6, 0.0) * 0.8, 3.0))
	if not prof_c.is_empty() and couloir == 0.0: # quelqu'un à ma hauteur : je garde ma file et je lui laisse la sienne, jusqu'à la sortie du virage
		var lo := -W[k]; var hi := W[k]; var mo := lm + E[_k(i)]
		for n in V:
			if absf(n.x) > L + 1.0 + maxf((v.vit - n.z) * signf(n.x), 0.0) * 0.5 or absf(n.y - lm) > large + 1.6 or absf(n.y - lm) < 0.7 and absf(n.x) > L: continue
			cote_a_cote = true; var na := n.y + E[_k(i)]
			if na > mo: hi = minf(hi, maxf(minf(na, W[k]) - large, (na + mo - large) * 0.5)); hi = minf(hi, W[k] - large)
			else: lo = maxf(lo, minf(maxf(na, -W[k]) + large, (na + mo + large) * 0.5)); lo = maxf(lo, large - W[k])
			if n.x > 0.0 and absf(n.y - lm) < large - 0.35 and n.x > L * 0.45: v_voie = minf(v_voie, maxf(n.z - 0.6 - (1.5 if n.x < L + 0.3 else 0.0), 3.0)) # je n'ai que le nez à côté de lui : je ne force pas le passage
			if W[k] * 2.0 < large and n.x > 0.0: v_voie = minf(v_voie, maxf(n.z - 2.0, 3.0)) # pas la place à deux : celui de derrière cède
		if cote_a_cote:
			file = clampf((lo + hi) * 0.5 if lo > hi else clampf(mo, lo, hi), -W[k], W[k])
			if lo > hi + 0.2: for n in V: if n.x > 0.0 and n.x < L * 1.5 and absf(n.y - lm) < large + 0.4: v_voie = minf(v_voie, maxf(n.z - 2.5, 3.0)) # trop serrés : le dernier lève le pied
			return v_voie
	for c: float in COULOIRS + [ecart_c, couloir]:
		if c < g or c > dr: continue
		var cout: float = (0.55 * absf(c - couloir) + 0.75 * absf(c - ecart_c)) / st.ose
		for n in V:
			var lat := absf(c - n.y); var dv := maxf(v.vit - n.z, 0.0)
			if lat < large and absf(n.x) < L + 0.8: cout += 40.0 * (1.0 - lat / large) + 8.0 # côte à côte : ne pas se rabattre
			elif lat < large and n.x > 0.0 and n.x < L + dv * 2.6 + 9.0: cout += 26.0 * (1.0 - lat / (large + 0.6)) / clampf((n.x - L) / maxf(dv, 1.0), 0.35, 3.0) # plus lent devant
			elif st.defend > 0.0 and lat > 0.5 and lat < 4.0 and n.x < -L - 1.0 and n.x > -L - 9.0 and n.z > v.vit - 1.0: cout += st.defend * 0.5 * lat # il arrive derrière : je ferme la porte tant qu'il n'est pas à ma hauteur
		if cout < cm: cm = cout; mieux = c
	ecart = mieux; presse = maxf(presse - 0.08, 0.0)
	for n in V:
		if n.x < -L * 0.7 and n.x > -L - 6.0 and absf(n.y - lm) < 2.5: presse += 0.12
	if st.bourde > 0.0 and presse > 6.0 and rate <= 0.0 and v.vit > 18.0 and prof[k] < v.vit + 6.0 and prof[k] < v.vtop * 0.7: # talonné, il élargit et perd un peu de temps
		presse = 0.0; if randf() < st.bourde * 0.35: rate = 1.6
	return v_voie
var presse := 0.0 # temps passé avec quelqu'un dans les roues
var rate := 0.0 # petite faute en cours
var cote_a_cote := false
var file := 0.0; var file_c := 0.0; var ten := 0.0 # file tenue de front, mesurée depuis le milieu de la route
func _ecarts(dt: float) -> void:
	rate -= dt
	large_ = 0.0
	if not prof_c.is_empty() and v.genre != "moto":
		var a := P[_k(i)]; var d := P[_k(i + 1)] - P[_k(i - 1)]; d.y = 0.0; var ou := (v.global_position - a).dot(d.normalized().cross(Vector3.UP)) + E[_k(i)]; var vise := lerpf(ecart_c + E[_k(i)], file_c, ten)
		vise = clampf(vise, -W[_k(i)], W[_k(i)]); glis = lerpf(glis, clampf((ou - vise) * lerpf(0.6, 1.3, ten), -3.0, 3.0), 1.0 - exp(-dt * 8.0)) if elan > 2.0 else 0.0
		large_ = maxf(absf(ou) - W[_k(i)], 0.0) if absf(ou - vise) > 0.6 else 0.0
	if cote_a_cote:
		if ten <= 0.0: file_c = ecart_c + E[_k(i)]
		ten = minf(ten + dt * 4.0, 1.0); file_c = move_toward(file_c, file, dt * 3.0); ecart_c = file_c - E[_k(i)]
	else: ten = maxf(ten - dt * 1.6, 0.0); ecart_c = move_toward(ecart_c, ecart + (signf(-E[_k(i)]) * 1.3 if rate > 0.0 and not E.is_empty() else 0.0), dt * lerpf(0.5, 2.2, smoothstep(3.0, 8.0, elan)))
	if v.vit > 24.0 and v.au_sol > 0 and W.size() > 0: # aspiration, comme pour le joueur
		var a := 0.0; for o: Vehicule in autres: if o != v and is_instance_valid(o) and o.global_position.distance_squared_to(v.global_position) < 2100.0: var q := v.global_transform.affine_inverse() * o.global_position; if q.z < -4.0 and absf(q.x) < 1.9 and absf(q.y) < 2.5: a = maxf(a, 1.0 + (q.z + 4.0) / 42.0 * 0.7)
		if a > 0.0: v.apply_central_force(-v.global_basis.z * v.mass * 1.2 * st.aspi * a * v.gaz)
var ie := 0.0 # correction intégrale de l'écart latéral (moto)
func ptm(k: int) -> Vector3: return pt(k, (ecart_c if ten <= 0.0 else lerpf(ecart_c, file_c - E[_k(k)], ten)) - glis - (E[_k(k)] * rentre if not E.is_empty() else 0.0)) # la moto penchée et les véhicules larges gardent de la marge à la corde
var rentre := 0.05
func _moto() -> void: ## suit la trajectoire en commandant l'accélération latérale (l'inclinaison)
	var s := maxf(v.vit, 6.0); var a := ptm(i); var b := ptm(i + 1); var t := b - a; t.y = 0.0; t = t.normalized(); var r := t.cross(Vector3.UP); var ey := (v.global_position - a).dot(r); var lv := v.linear_velocity; var tv := atan2(lv.dot(r), maxf(lv.dot(t), 2.0))
	var av := clampi(int(s * 0.38 / 4.0) + 1, 1, 9); var c0 := ptm(i + av - 2); var c1 := ptm(i + av); var c2 := ptm(i + av + 2); var u1 := Vector2(c1.x - c0.x, c1.z - c0.z); var u2 := Vector2(c2.x - c1.x, c2.z - c1.z); var k := u1.angle_to(u2) / maxf(u1.length(), 1.0)
	ie = clampf(ie + ey * get_physics_process_delta_time() * 1.6 / s, -0.15, 0.15) if absf(ey) < 2.5 and v.vit > 6.0 else 0.0; var dv := s * k + 2.1 * (-atan(clampf(ey, -6.0, 6.0) * 0.95 / s) - tv) - ie; v.dir = clampf(dv * s / maxf(v.amax * v.R.vire, 0.5), -1.0, 1.0)
func en_rail(o: bool) -> void:
	if o == rail or (toujours_rail and not o): return
	rail = o
	if o:
		u = float(i); vr = maxf(v.vit, v.linear_velocity.length() if toujours_rail else 0.0); v.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC; v.freeze = true
		if sol: sol.foyers.erase(v)
	else: v.freeze = false; v.linear_velocity = -v.global_basis.z * vr; v.angular_velocity = Vector3.ZERO; v.reset_physics_interpolation(); if sol and not v in sol.foyers: sol.foyers.append(v)
func _sur_rail(dt: float) -> void:
	var n := P.size(); var k := int(u); var vt := minf(prof[_k(k + 2)] * mult, vmax); var ac := minf(v.c.kw * (Conduite.WATT if v.genre in ["voiture", "quad", "moto"] else 900.0) * v.facteur / (maxf(vr, 6.0) * float(v.c.kg)), 9.0) * clampf(1.08 - vr / (v.vtop * 1.02), 0.0, 1.0); vr = move_toward(vr, vt, (ac if vt > vr else 9.5) * dt); ecart_c = move_toward(ecart_c, ecart, dt * 1.6)
	u += vr * dt / 4.0; if boucle and u >= n: u -= n; tour += 1
	if not boucle and u >= n - 3: u = n - 3.0; fini = true
	k = int(u); i = k; var f := u - k; var a := pt(k, ecart_c).lerp(pt(k + 1, ecart_c), f); var b := pt(k + 2, ecart_c).lerp(pt(k + 3, ecart_c), f); var d := b - a; if d.length() < 0.1: d = -v.global_basis.z
	var g := pt(k + 6, ecart_c) - a; var vira := Vector2(d.x, d.z).angle_to(Vector2(g.x, g.z)); var air := toujours_rail; roulis = lerpf(roulis, clampf(-vira * vr * 0.075, -1.25, 1.25) if air else 0.0, 1.0 - exp(-dt * 2.6)); var B := Basis.looking_at(d.normalized(), Vector3.UP) * Basis(Vector3.BACK, roulis); if air: B = v.global_basis.orthonormalized().slerp(B, 1.0 - exp(-dt * 5.0))
	v.global_transform = Transform3D(B, a + (Vector3.ZERO if air else Vector3.UP * float(v.d.get("garde", 0.0)))); v.vit = vr; v.gaz = 1.0 if vt >= vr else 0.2; v.regime = lerpf(v.regime, 0.55 + 0.4 * vr / maxf(v.vtop, 1.0), dt * 3.0); v.spool = 0.9; v.braq = clampf(-vira * 0.4, -0.4, 0.4); for w in v.rot.size(): v.rot[w] += vr * dt / v.wr[w]
static var journal: Array = [] # [point, vitesse, raison] : pour régler les tracés
func remettre(r := "loin") -> void: rattrapages += 1; journal.append([_k(i), int(v.vit * 3.6), r, v.id]); _remet()
func _fantome(dt: float) -> void:
	fant -= dt; if fant > 0.0: return
	for o: Vehicule in autres: if o != v and is_instance_valid(o) and o.global_position.distance_to(v.global_position) < 6.0: fant = 0.2; return
	v.collision_layer = 2; v.collision_mask = 1 | 2 | 4 | Piquets.LAMPADAIRE
func _remet() -> void: fant = 2.0; v.collision_layer = 0; v.collision_mask = 1; var a := P[_k(i)]; var d := P[_k(i + 2)] - a; v.poser(a + Vector3(0, 0.7, 0), atan2(-d.x, -d.z)); recule = 0.0; bloque = 0.0
