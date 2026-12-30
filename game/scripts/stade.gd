extends Node3D ## Vie du Stade des Sept Étoiles : pelouse, match de football joué en direct (passes, tirs, arrêts, buts), public qui chante et fait la ola, écrans du score, toit d'étoiles.
const A0 := 43.0
const B0 := 61.0
const NOMS := ["SOLANE", "NACRE"]
const POSTES := [[0.0, 0.02], [-0.72, 0.20], [-0.26, 0.15], [0.26, 0.15], [0.72, 0.20], [-0.46, 0.40], [0.0, 0.33], [0.46, 0.40], [-0.62, 0.66], [0.0, 0.72], [0.62, 0.66]] # largeur, avancée depuis son but
class Foot:
	var eq := 0; var i := 0; var p := Vector2.ZERO; var v := Vector2.ZERO; var but := Vector2.ZERO; var cap := 0.0; var ph := 0.0; var an := "attente"; var g := 0.0; var m := 0; var vmax := 6.6; var joie := 0.0; var h := 0.0
var jeu: Node
var C := Vector3.ZERO
var J: Array[Foot] = []
var mm: Array[MultiMesh] = []
var bal: MeshInstance3D
var b := Vector2.ZERO; var by := 0.11; var bv := Vector2.ZERO; var bvy := 0.0
var porteur: Foot; var vers: Foot; var tq := 0.0; var pause := 3.0; var phase := 0 # 0 jeu, 1 but marqué, 2 mise en place
var score := [0, 0]; var temps := 0.0; var engage := 0
var mp: ShaderMaterial; var toit: ShaderMaterial; var et: Array[Label3D] = []
var joie := [0.0, 0.0]; var hola := 40.0; var bruit := 0.0; var pres := false; var secs: Array[Node3D] = []; var clameur := 0.0; var aff := ""
var r := RandomNumberGenerator.new()
static func rp(t: float, a: float, bb: float, n: float) -> float: return pow(pow(absf(cos(t) / a), n) + pow(absf(sin(t) / bb), n), -1.0 / n)
static func an(t: float, d: float) -> Vector2: var q := rp(t, A0 + d, B0 + d, lerpf(4.4, 2.3, clampf(d / 45.0, 0.0, 1.0))); return Vector2(cos(t) * q, sin(t) * q) ## même courbe que stade.mjs
func setup(D: Dictionary) -> void:
	if not D.has("stade"): set_process(false); return
	var S: Dictionary = D.stade; C = Vector3(S.c[0], S.c[1], S.c[2]); r.seed = 7; _pelouse(); _public(); _toit(); _ecrans()
	for e in 2:
		for i in 11: var j := Foot.new(); j.eq = e; j.i = i; j.g = r.randf() * 0.98; j.m = [0, 2, 4][r.randi() % 3]; j.vmax = r.randf_range(6.1, 7.4); j.p = _place(j); J.append(j)
	for k in 3: var j := Foot.new(); j.eq = 2; j.i = k; j.g = r.randf() * 0.98; j.m = [0, 2, 4][k]; j.vmax = 6.4; j.p = [Vector2(6, 4), Vector2(-35.6, 10), Vector2(35.6, -10)][k]; J.append(j)
	var sm := SphereMesh.new(); sm.radius = 0.125; sm.height = 0.25; sm.radial_segments = 16; sm.rings = 8; var m := ShaderMaterial.new(); m.shader = load("res://shaders/ballon.gdshader"); bal = MeshInstance3D.new(); bal.mesh = sm; bal.material_override = m; bal.visibility_range_end = 320.0; bal.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(bal); porteur = J[9]
func _pelouse() -> void:
	var V := PackedVector3Array([Vector3.ZERO]); var I := PackedInt32Array(); var N := PackedVector3Array([Vector3.UP]); var n := 128
	for i in n: var q := an(TAU * i / n, 0.5); V.append(Vector3(q.x, 0, q.y)); N.append(Vector3.UP); I.append_array([0, 1 + i, 1 + (i + 1) % n])
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = V; a[Mesh.ARRAY_NORMAL] = N; a[Mesh.ARRAY_INDEX] = I; var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); var m := ShaderMaterial.new(); m.shader = load("res://shaders/pelouse.gdshader"); var mi := MeshInstance3D.new(); mi.mesh = me; mi.material_override = m; mi.position = C; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visibility_range_end = 5200.0; add_child(mi)
func _public() -> void: ## une carte par spectateur, rangée par rangée, comme les gradins de stade.mjs
	var sh := Shader.new(); sh.code = "#define STADE\n" + (load("res://shaders/gens.gdshader") as Shader).code; mp = ShaderMaterial.new(); mp.shader = sh; mp.set_shader_parameter("gp", Donnees.tex("res://assets/models/gens_p.png")); mp.set_shader_parameter("gn", Donnees.tex("res://assets/models/gens_n.png")); mp.set_shader_parameter("centre", C)
	var G := {}; var plein := 0.62 if World.hq else 0.15; var pas := 0.64
	for q: Array in [[0.4, 8.5, 18, 0.73, 0.272, 0.96], [18.2, 21.4, 25, 0.80, 0.48, 1.0], [37.6, 37.4, 25, 0.80, 0.62, 0.92]]:
		for k: int in q[2]:
			var d: float = q[0] + (k + 0.55) * q[3]; var t := r.randf() * 0.01
			while t < TAU:
				var p := an(t, d); t += pas / p.length() / maxf(absf(cos(atan2(p.y, p.x) - (p - an(t + 0.002, d)).angle() + PI * 0.5)), 0.6)
				if r.randf() > plein * q[5]: continue
				if q[0] < 1.0 and absf(p.x) < 7.0: continue # tunnels
				if absf(fposmod(t * 24.0 / TAU, 1.0) - 0.5) * TAU / 24.0 * p.length() < 0.9: continue # escaliers
				var s := Vector2i(int(t / TAU * 16.0), int(q[0])); if not G.has(s): G[s] = []
				var cap := atan2(p.x, p.y) + r.randf_range(-0.22, 0.22); (G[s] as Array).append(Transform3D(Basis(Vector3.UP, cap).scaled(Vector3.ONE * r.randf_range(0.92, 1.05)), C + Vector3(p.x, float(q[1]) + k * float(q[4]) - C.y, p.y)))
	var qm := QuadMesh.new(); qm.size = Vector2.ONE
	for s: Vector2i in G:
		var T: Array = G[s]; var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_custom_data = true; m.mesh = qm; m.instance_count = T.size(); for i in T.size(): m.set_instance_transform(i, T[i]); m.set_instance_custom_data(i, Color(r.randi() % 5, 3 if r.randf() < 0.70 else [0, 1, 0, 2, 4][r.randi() % 5], r.randf(), r.randf()))
		var n := MultiMeshInstance3D.new(); n.multimesh = m; n.material_override = mp; n.extra_cull_margin = 2.5; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(n); secs.append(n)
func _toit() -> void:
	toit = ShaderMaterial.new(); toit.shader = load("res://shaders/etoile.gdshader"); var mi := MeshInstance3D.new(); mi.mesh = Bati.part("stade_toit"); mi.material_override = toit; mi.position = C; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visibility_range_end = 6500.0; add_child(mi)
func _ecrans() -> void:
	for s: float in [-1.0, 1.0]:
		for k in 3:
			var l := Label3D.new(); l.font = UI.police(700); l.font_size = [260, 150, 110][k]; l.pixel_size = 0.0145; l.outline_size = 0; l.modulate = Color(1, 1, 1); l.shaded = false; l.double_sided = false; l.position = C + Vector3(0, [56.0, 59.9, 52.4][k] - C.y, s * (B0 + 55.3)); l.rotation.y = PI if s > 0.0 else 0.0; l.visibility_range_end = 420.0; l.set_meta("k", k); add_child(l); et.append(l)
	_score()
func _score() -> void:
	var a := "%d   –   %d" % score; var t := "%d'" % (1 + int(temps)); if aff == a + t: return
	aff = a + t; for l in et: l.text = [a, "%s          %s" % NOMS, t][l.get_meta("k")]
func _place(j: Foot) -> Vector2: ## position dans son camp à l'engagement
	var q: Array = POSTES[j.i]; var s := 1.0 if j.eq == 0 else -1.0; return Vector2(q[0] * 32.0, s * (-52.0 + minf(q[1] * 66.0, 48.0 if j.eq == engage else 42.0)))
func _process(dt: float) -> void:
	if jeu == null: jeu = (get_parent() as Vivant).get_parent().get("jeu")
	if jeu == null or jeu.get("cam") == null: return
	var c: Vector3 = jeu.cam.global_position; var d := Vector2(c.x - C.x, c.z - C.z).length(); dt = minf(dt, 0.05); bruit = pow(clampf(1.0 - (d - 60.0) / 420.0, 0.0, 1.0), 2.0) * (0.42 + 0.55 * maxf(joie[0], joie[1])); var dedans := d < 700.0; for n in secs: n.visible = dedans
	for e in 2: joie[e] = maxf(joie[e] - dt * 0.14, 0.0)
	hola = fposmod(hola + dt, 95.0); mp.set_shader_parameter("etat", Vector4(joie[0], joie[1], hola * 0.42 - 0.3 if hola < 32.0 else -9.0, 0.0)); toit.set_shader_parameter("joie", maxf(joie[0], joie[1]))
	pres = d < 330.0 and c.y < 190.0; bal.visible = pres
	if mm.is_empty():
		if not pres or not _corps(): return
	for m in mm: (m.get_meta("n") as Node3D).visible = pres
	if pres: _match(dt); _dessine()
func _corps() -> bool: ## mêmes corps et mêmes gestes que les passants
	var f: Foule = jeu.get("foule"); if f == null or f.mm.size() < 5: return false
	for k in [0, 2, 4]:
		var nm: String = ["homme", "", "homme2", "", "homme3"][k]; var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_custom_data = true; m.mesh = Perso.maille(Perso.lire("%s_%d" % [nm, 1 if World.hq else 3]).surf[0], false); m.instance_count = J.size(); m.visible_instance_count = 0; var n := MultiMeshInstance3D.new(); n.multimesh = m; n.material_override = _tenue(f, nm); n.custom_aabb = AABB(C - Vector3(60, 3, 80), Vector3(120, 12, 160)); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if World.hq else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(n); m.set_meta("n", n); mm.append(m)
	return true
func _tenue(f: Foule, nm: String) -> ShaderMaterial: ## joueurs et arbitres : anciens modèles, les seuls en short et chaussettes
	var T := Foule.AN.duplicate(); T.merge(Humains.GESTES); var h := 0; for a: String in T: h += T[a][0]
	var s := ShaderMaterial.new(); s.shader = load("res://shaders/foule_stade.gdshader"); s.set_shader_parameter("poses", f._cuire(nm, h, T)); s.set_shader_parameter("tete", Perso.lire(nm + "_2").J[4] + Vector3(0, 0.098, -0.004)); var v := PackedVector3Array(); for c in 16: var x: Color = Perso.BASE[c]; v.append(Vector3(x.r, x.g, x.b))
	s.set_shader_parameter("teintes", v); return s
func _dessine() -> void:
	var N := [0, 0, 0]; var rg: Dictionary = jeu.foule.rg
	for j in J:
		var k: int = j.m / 2; var ten: int = [8, 9, 10][j.eq] if j.eq == 2 or j.i > 0 else 11 + j.eq; var a: Array = rg[j.an]; mm[k].set_instance_transform(N[k], Transform3D(Basis(Vector3.UP, j.cap), C + Vector3(j.p.x, 0.01 + j.h, j.p.y))); mm[k].set_instance_custom_data(N[k], Color(a[0], a[1], j.ph, ten + j.g)); N[k] += 1
	for k in 3: mm[k].visible_instance_count = N[k]
	var ax := Vector3(bv.y, 0, -bv.x); if ax.length() > 0.2 and by < 0.6: bal.rotate(ax.normalized(), ax.length() * 8.0 * minf(get_process_delta_time(), 0.05))
	bal.position = C + Vector3(b.x, by + 0.02, b.y)
# ---------- le match : chacun tient son poste, le porteur avance, passe ou tire
func _sens(e: int) -> float: return 1.0 if e == 0 else -1.0 ## l'équipe 0 attaque vers le sud
func _libre(p: Vector2, e: int) -> float: ## distance du plus proche adversaire
	var m := 99.0; for j in J: if j.eq == 1 - e: m = minf(m, j.p.distance_to(p))
	return m
func _frappe(a: Vector2, vit: float, haut: float) -> void: var d := a - b; bv = d.normalized() * vit; bvy = haut; porteur = null
func _passe(j: Foot) -> void:
	var s := _sens(j.eq); var best: Foot = null; var bs := -99.0
	for q in J:
		if q.eq != j.eq or q == j: continue
		var d := q.p.distance_to(j.p); if d < 5.0 or d > 42.0: continue
		var n := minf(_libre(q.p, j.eq), 9.0) * 1.1 + (q.p.y - j.p.y) * s * 0.30 - absf(d - 17.0) * 0.16 + r.randf_range(0.0, 7.0) - (16.0 if q.i == 0 else 0.0); if n > bs: bs = n; best = q
	if best == null: best = J[j.eq * 11 + 6]
	var dd := best.p.distance_to(b); var vit := clampf(dd * 0.72 + 6.0, 9.0, 24.0); var T := dd / vit; vers = best; var cible := best.p + best.v * T * 0.8 + Vector2(0, s * 1.5); cible = Vector2(clampf(cible.x, -32, 32), clampf(cible.y, -50, 50)); _frappe(cible, vit, 9.8 * T * 0.42 if dd > 24.0 else 0.4)
func _match(dt: float) -> void:
	temps += dt / 6.5; if temps > 93.0: temps = 0.0; score = [0, 0]; engage = 0; phase = 2; pause = 9.0
	_score(); tq -= dt; clameur = maxf(clameur - dt, 0.0)
	if phase == 1:
		pause -= dt; if pause < 0.0: phase = 2; pause = 9.0; porteur = null
	elif phase == 2:
		pause -= dt; b = b.lerp(Vector2.ZERO, 1.0 - exp(-dt * 1.2)); bv = Vector2.ZERO; by = 0.12; var ok := true; for j in J: if j.eq < 2 and j.p.distance_to(_place(j)) > 2.5: ok = false
		if pause < 0.0 or (ok and pause < 6.0): phase = 0; b = Vector2.ZERO; porteur = J[engage * 11 + 9]; porteur.p = Vector2(0.4, -0.6 * _sens(engage)); tq = 0.9
	if porteur and phase == 0: _porte(porteur, dt)
	elif phase != 2: _vole(dt)
	var chasse: Array = [null, null]; var ch := [1e9, 1e9] # le mieux placé de chaque équipe va au ballon
	var ou := b + bv * 0.45
	for j in J: if j.eq < 2 and j.i > 0: var q := j.p.distance_to(ou); if q < ch[j.eq]: ch[j.eq] = q; chasse[j.eq] = j
	var auto: Vector3 = jeu.pos(); var ap := Vector2(auto.x - C.x, auto.z - C.z); var gene := absf(auto.y - C.y) < 4.0 and jeu.get("veh") != null
	for j in J: _bouge(j, dt, chasse, ap if gene else Vector2(999, 0))
func _porte(j: Foot, _dt: float) -> void:
	var s := _sens(j.eq); var f := Vector2(-sin(j.cap), -cos(j.cap)); b = b.lerp(j.p + f * (0.55 + 0.25 * sin(j.ph * TAU * 2.0)), 0.35); by = 0.12; bv = j.v
	var but := Vector2(0, 52.5 * s); var d := j.p.distance_to(but); var g := _libre(j.p, j.eq)
	if j.i == 0:
		if tq < 0.0: _passe(j)
		return
	if d < 23.0 and tq < 0.35 and (d < 13.0 or g > 1.6 or r.randf() < 0.02): vers = null; _frappe(Vector2(r.randf_range(-4.6, 4.6), 53.4 * s), r.randf_range(20.0, 27.0), r.randf_range(0.6, 3.6)); clameur = 2.0; joie[j.eq] = maxf(joie[j.eq], 0.35); tq = 0.6; return
	if tq < 0.0 or (g < 2.0 and tq < 0.9 and r.randf() < 0.08): _passe(j); tq = 0.35
func _vole(dt: float) -> void:
	b += bv * dt; by += bvy * dt; bvy -= 9.8 * dt
	if by < 0.12: by = 0.12; bvy = -bvy * 0.52 if bvy < -1.2 else 0.0; bv *= 0.90 if bvy > 0.0 else 1.0
	bv *= exp(-dt * (0.42 if by < 0.2 else 0.10))
	if phase == 1: # au fond des filets
		var z := 54.5 * signf(b.y); if absf(b.y) > 54.3: b.y = z; bv *= exp(-dt * 9.0)
		return
	if absf(b.y) > 52.5 and absf(b.x) < 3.6 and by < 2.4: # but !
		var e := 0 if b.y > 0.0 else 1; score[e] += 1; joie[e] = 1.6; engage = 1 - e; phase = 1; pause = 7.5; vers = null; for j in J: if j.eq == e: j.joie = 7.0
		if bruit > 0.03: Sons.son("ovation", clampf(bruit * 1.5, 0.0, 1.0))
		return
	if absf(b.y) > 53.4 or absf(b.x) > 34.8: # sortie : le gardien ou le plus proche relance
		var e2 := 1 if b.y > 0.0 else 0; b = Vector2(clampf(b.x, -34.0, 34.0), clampf(b.y, -52.0, 52.0)); bv = Vector2.ZERO; bvy = 0.0; by = 0.12
		if absf(b.y) > 51.5: porteur = J[e2 * 11]; b = porteur.p; tq = 1.6; return
	if tq > 0.0: return
	for j in J:
		if j.eq > 1: continue
		var d := j.p.distance_to(b); if d < (1.35 if j.i == 0 else 0.95) and by < (2.3 if j.i == 0 else 1.7):
			if j.i == 0 and bv.length() > 14.0 and r.randf() < 0.30: tq = 0.25; continue # le tir passe
			if j != vers and vers != null and j.eq == vers.eq and r.randf() < 0.7: continue
			porteur = j; vers = null; tq = 1.7 if j.i == 0 else r.randf_range(0.8, 2.6); return
func _bouge(j: Foot, dt: float, chasse: Array, ap: Vector2) -> void:
	var s := _sens(j.eq) if j.eq < 2 else 0.0; var but := j.p; var vm := j.vmax; j.joie = maxf(j.joie - dt, 0.0)
	if j.eq == 2: but = (b + Vector2(7.0, 9.0 * signf(-b.y + 0.01))) if j.i == 0 else Vector2(-35.7 if j.i == 1 else 35.7, clampf(b.y * 0.8, -48.0, 0.0) if j.i == 1 else clampf(b.y * 0.8, 0.0, 48.0)); vm = 5.6
	elif phase == 2: but = _place(j); vm = 3.4
	elif phase == 1: but = Vector2(clampf(b.x, -1, 1) * 24.0 + (j.i - 5) * 1.3, signf(b.y) * (42.0 + (j.i % 3) * 1.6)) if j.joie > 0.0 else _place(j); vm = 6.0 if j.joie > 0.0 else 2.2
	elif j == porteur: but = j.p + Vector2(-j.p.x * 0.10 + 5.0 * sin(temps * 5.0 + j.i), 12.0 * s) if j.i > 0 else j.p; vm = j.vmax * 0.80
	elif j == vers: but = b + bv * clampf(j.p.distance_to(b) / 14.0, 0.15, 1.0)
	elif j.i == 0: but = Vector2(clampf(b.x * 0.10 + (bv.x * 0.16 if bv.length() > 16.0 else 0.0), -3.3, 3.3), s * (-51.2 + clampf((52.0 - absf(b.y + s * 52.0)) * 0.03, 0.0, 2.0))); vm = 7.4 if bv.length() > 15.0 else 3.6
	elif j == chasse[j.eq] and (porteur == null or porteur.eq != j.eq) and vers == null or (porteur and porteur.eq != j.eq and j == chasse[j.eq]): but = b + (Vector2(0, -s * 0.8) if porteur else Vector2.ZERO)
	else:
		var q: Array = POSTES[j.i]; var att := 0.0; if porteur: att = 1.0 if porteur.eq == j.eq else -1.0
		but = Vector2(float(q[0]) * 30.0 + b.x * 0.26, s * (-52.0 + float(q[1]) * 78.0) + b.y * 0.42 + att * s * 7.0 + 3.0 * sin(temps * 3.0 + j.g * 30.0)); but = Vector2(clampf(but.x, -33.0, 33.0), clampf(but.y, -47.0, 47.0))
	if j.p.distance_to(ap) < 9.0: but = j.p + (j.p - ap).normalized() * 9.0; vm = 7.6 # une voiture sur la pelouse : on s'écarte
	for q in J: if q != j: var e := j.p - q.p; var l := e.length(); if l < 1.0 and l > 0.001: j.p += e / l * (1.0 - l) * minf(dt * 5.0, 0.5)
	var w := but - j.p; var dd := w.length(); var vv := w.normalized() * minf(vm, dd * 1.5) if dd > 0.35 else Vector2.ZERO; j.v = j.v.move_toward(vv, dt * 7.5); j.p += j.v * dt; var vi := j.v.length(); var reg := j.v if vi > 1.1 else b - j.p; j.cap = lerp_angle(j.cap, atan2(-reg.x, -reg.y), 1.0 - exp(-dt * 7.0)); j.h = 0.0
	if j.joie > 0.0 and vi < 1.6: j.an = "acclame"; j.ph = fposmod(j.ph + dt * 0.9, 1.0); return
	j.an = "course" if vi > 2.3 else ("marche" if vi > 0.25 else "attente"); j.ph = fposmod(j.ph + (vi * dt / (2.35 if vi > 2.3 else 1.45) if vi > 0.25 else dt / 8.0), 1.0)
