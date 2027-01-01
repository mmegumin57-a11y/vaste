class_name Rue extends RefCounted
## Vie de la rue : s'asseoir sur un banc, regarder une vitrine, s'adosser pour téléphoner, croiser une connaissance, prendre une photo, faire cercle autour d'un jongleur.
const VIT := 21 # état d'un passant occupé ici (à la suite de Humains.REAGIT)
enum { VITRINE, MUR, SALUT, BANC, PUBLIC, JONGLE, PHOTO }
class Acte:
	var k := 0; var t := 0.0; var w := Vector3.ZERO; var reg := Vector3.ZERO; var ph := 0; var an := "attente"; var tg := 0.0; var qui: Foule.Gens; var b := -1; var sc: Spectacle
class Spectacle:
	var p := Vector3.ZERO; var cle := Vector2i.MAX; var n := 0; var g: Foule.Gens; var balles: Array[MeshInstance3D] = []; var bis := 0.0
var F: Foule
var B: Array = [] # bancs : [place, cap] (tools/world/bancs.py)
var cb := {} # carré de 32 m → numéros de bancs
var pris := {} # place de banc (banc × 2 + côté) → passant
var vus := {} # carrés de bancs déjà peuplés
var spec: Array[Spectacle] = []
var ts := 0.0
func _init(f: Foule) -> void:
	F = f; var J: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/bancs.json")); if J == null: return
	for q: Array in J:
		var p := Vector3(q[0], q[1], q[2]); var k := _case(p); if not cb.has(k): cb[k] = []
		cb[k].append(B.size()); B.append([p, float(q[3])])
static func _case(p: Vector3) -> Vector2i: return Vector2i(floori(p.x / 32.0), floori(p.z / 32.0))
static func _av(cap: float) -> Vector3: return Vector3(-sin(cap), 0, -cos(cap))
func _beau() -> bool: return F.jeu.main.atmos.nightf < 0.55 and F.jeu.main.atmos.rain < 0.15

# --- peupler ---
func maj(dt: float, p: Vector3, saut: bool) -> void: ## quatre fois par seconde : bancs et spectacles autour du joueur
	if saut: pris.clear(); vus.clear(); _efface(true)
	for s in spec: _balles(s)
	ts -= dt; if ts > 0.0 and not saut: return
	ts = 0.25; for k: int in pris.keys(): if not is_instance_valid(pris[k]) or not pris[k] in F.gens or pris[k].acte == null or pris[k].acte.b != k: pris.erase(k)
	var R := ceili(F.rayon / 32.0); var c := _case(p); var assis := pris.size(); var vu := {}
	for ij in (2 * R + 1) * (2 * R + 1):
		var i := ij % (2 * R + 1) - R; var j := ij / (2 * R + 1) - R; var k := c + Vector2i(i, j); if not cb.has(k): continue
		vu[k] = true; if vus.has(k) or assis >= (30 if World.hq else 8) or not F.jeu.main.sol.pret(Vector3(k.x * 32.0 + 16.0, p.y, k.y * 32.0 + 16.0)): continue
		vus[k] = true; var rd := RandomNumberGenerator.new(); rd.seed = hash(k)
		for b: int in cb[k]:
			if absf(B[b][0].y - p.y) > 60.0 or rd.randf() > (0.5 if World.hq else 0.35) * F._taux() or F.jeu.main.atmos.rain > 0.3: continue
			var x := rd.randf(); for s in 2: if x < 0.35 or (s == 0) == (x < 0.68): _pose_assis(b * 2 + s, k, rd); assis += 1
	for k: Vector2i in vus.keys(): if not vu.has(k): vus.erase(k)
	_spectacles(p)
func _place(i: int) -> Vector3: var q: Array = B[i / 2]; return q[0] + Vector3(cos(q[1]), 0, -sin(q[1])) * (0.42 if i % 2 else -0.42)
func _pose_assis(i: int, k: Vector2i, rd: RandomNumberGenerator) -> void:
	var g := F._neuf(_place(i)); g.et = VIT; g.cle = Vector2i(200000 + k.x, k.y); g.m = rd.randi() % Foule.MOD.size(); g.ver = true; var a := Acte.new(); g.acte = a; a.k = BANC; a.b = i; a.ph = 3; a.t = rd.randf_range(25.0, 140.0); a.an = _air_assis(i); g.an = a.an; g.ph = rd.randf(); g.cap = B[i / 2][1]; g.h = _haut(g); g.p -= _av(g.cap) * 0.02; pris[i] = g
func _haut(g: Foule.Gens) -> float: return 0.565 - F.hanche(g) # les fesses sur l'assise
func _air_assis(i: int) -> String:
	if pris.has(i ^ 1): return "bancparle"
	return ["banclas", "banctel", "banctel", "banclas"][F.rng.randi() % 4]
func _spectacles(p: Vector3) -> void:
	for s: Spectacle in spec.duplicate():
		if s.g in F.gens and s.p.distance_to(p) < F.rayon + 25.0 and s.g.acte: s.n = 0; continue
		for m in s.balles: m.queue_free()
		spec.erase(s)
	for g in F.gens: if g.acte and g.acte.k == PUBLIC and g.acte.sc: g.acte.sc.n += 1
	if spec.size() > 0 or not _beau(): return
	for i in mini(10, Foule.ZONES.size()):
		var z: Array = Foule.ZONES[i]; var c := Vector3(z[0], z[1], z[2]); if z[3] < 14 or i % 2 == 1 and i != 9 or c.distance_to(p) > F.rayon - 5.0 or not F.jeu.main.sol.pret(c): continue
		var rd := RandomNumberGenerator.new(); rd.seed = i * 7 + 3
		for e in 14:
			var a := rd.randf() * TAU; var q := F._sol(c + Vector3(cos(a), 0, sin(a)) * z[3] * rd.randf_range(0.35, 0.9)); if q == Vector3.INF or not _rond(q, 3.6): continue
			_jongleur(q, Vector2i(100000 + i, 0), i, rd); return
func _rond(q: Vector3, r: float) -> bool: ## une place dégagée et plate ?
	for i in 8: var u := q + Vector3(cos(i * PI / 4.0), 0, sin(i * PI / 4.0)) * r; var s := F._sol(u); if s == Vector3.INF or absf(s.y - q.y) > 0.25 or F.occupe_mur(s) or not F.hum.entre(q, u): return false
	return true
func _jongleur(q: Vector3, cle: Vector2i, zi: int, rd: RandomNumberGenerator) -> void:
	var s := Spectacle.new(); s.p = q; s.cle = cle; var g := F._neuf(q); g.et = VIT; g.cle = cle; g.z = zi; g.ver = true; g.cap = rd.randf() * TAU; g.an = "jongle"; var a := Acte.new(); a.k = JONGLE; a.sc = s; g.acte = a; s.g = g; spec.append(s)
	for h in F.gens: if h != g and h.p.distance_to(q) < 3.4 and h.et == Foule.STATIQUE: h.p.y = -900.0
	for i in 3:
		var m := MeshInstance3D.new(); var b := SphereMesh.new(); b.radius = 0.037; b.height = 0.074; b.radial_segments = 12; b.rings = 6; var w := StandardMaterial3D.new(); w.albedo_color = [Color(0.62, 0.05, 0.04), Color(0.75, 0.72, 0.66), Color(0.05, 0.12, 0.40)][i]; w.roughness = 0.6; b.material = w; m.mesh = b; F.add_child(m); s.balles.append(m)
	for i in (9 if World.hq else 5):
		var h := F._neuf(q); h.cle = cle; h.z = zi; h.m = (g.m + 1 + i * 3 % (Foule.MOD.size() - 1)) % Foule.MOD.size(); h.et = Foule.FLANE; h.f = q; _regarde(h, s, rd.randf_range(12.0, 70.0)); h.p = h.acte.w; h.acte.ph = 1; h.cap = atan2(h.p.x - q.x, h.p.z - q.z); h.ver = true
func _regarde(g: Foule.Gens, s: Spectacle, t: float) -> void: ## rejoint le cercle, à une place libre
	var a := Acte.new(); a.k = PUBLIC; a.sc = s; a.t = t; a.reg = s.p; var av := _av(s.g.cap); var best := 1e9; var r0 := g.p - s.p
	for i in 13:
		var d := av.rotated(Vector3.UP, (i - 6) * 0.30); var q := s.p + d * (2.7 + 0.35 * fposmod(i * 0.618, 1.0)); var c := q.distance_to(g.p) if r0.length() > 0.5 else F.rng.randf() * 5.0
		for h in F.gens: if h != g and h.acte and h.acte.k == PUBLIC and h.acte.w.distance_to(q) < 0.6: c = 1e9
		if c < best: best = c; a.w = q
	if best > 1e8: return
	s.n += 1; g.acte = a; g.et = VIT; g.duo = null
const TJ := 0.66 # jonglage à trois balles : durée du tour d'une main ; une balle est tenue 0,40 s puis vole 0,59 s
static func main_jongle(c: int, u: float) -> Vector3: ## main droite (1) ou gauche (−1) ; u = 0 au lancer, vers l'intérieur
	var v := fposmod(u, 1.0); var i := Vector3(0.11, 1.06, -0.33); var e := Vector3(0.27, 1.04, -0.31); var q := i.lerp(e, smoothstep(0.0, 1.0, v / 0.394)) + Vector3.UP * 0.05 * sin(PI * v / 0.394) if v < 0.394 else e.lerp(i, smoothstep(0.0, 1.0, (v - 0.394) / 0.606)) - Vector3.UP * 0.10 * sin(PI * (v - 0.394) / 0.606)
	return Vector3(q.x * c, q.y, q.z)
func _balles(s: Spectacle) -> void:
	var g := s.g; if g.acte == null or g.an != "jongle": for m in s.balles: m.visible = false; return
	var x := Transform3D(Basis(Vector3.UP, g.cap).scaled(Vector3.ONE * F.taille(g)), g.p); var T := s.bis / TJ * 2.0 # en demi-tours : la balle i part au lancer numéro i + 3n
	for i in 3:
		var n := floorf((T - i) / 3.0); var m := int(n) * 3 + i; var u := T - m; var c := 1 if posmod(m, 2) == 0 else -1; var vol := 3.0 - (1.0 - 0.394) * 2.0; var q: Vector3 # u : demi-tours depuis le lancer
		if u < vol: var f := u / vol; var tv := vol * TJ * 0.5; q = main_jongle(c, 0.0).lerp(main_jongle(-c, 0.394), f) + Vector3.UP * 4.9 * tv * tv * f * (1.0 - f)
		else: q = main_jongle(-c, 0.394 + (u - vol) * 0.5)
		s.balles[i].visible = true; s.balles[i].global_position = x * (q + Vector3(0, 0.055, -0.03))
func _efface(_t: bool) -> void:
	for s in spec: for m in s.balles: m.queue_free()
	spec.clear()

# --- envies d'un passant qui marche ---
func envie(g: Foule.Gens) -> void: ## une occupation à portée, choisie selon ce qu'il y a autour de lui
	var r := F.rng; g.te = r.randf_range(9.0, 28.0); if g.v > 2.3 or g.et == Foule.MARCHE and g.p.distance_to(F.C[g.b]) < 5.0: g.te = 3.0; return
	for s in spec: if s.n < (14 if World.hq else 7) and s.p.distance_to(g.p) < 13.0 and s.p.distance_to(g.p) > 2.5 and r.randf() < 0.7: _regarde(g, s, r.randf_range(12.0, 40.0)); return
	var pluie: bool = F.jeu.main.atmos.rain > 0.3
	if not pluie and r.randf() < 0.5:
		var c := _case(g.p)
		for j in 9: for b: int in cb.get(c + Vector2i(j % 3 - 1, floori(j / 3.0) - 1), []):
			if B[b][0].distance_to(g.p) > 7.0 or absf(B[b][0].y - g.p.y) > 0.6: continue
			for s in 2:
				var i := b * 2 + s; if pris.has(i): continue
				var a := Acte.new(); a.k = BANC; a.b = i; a.w = _place(i) + _av(B[b][1]) * 0.50; a.t = r.randf_range(20.0, 70.0); g.acte = a; g.et = VIT; pris[i] = g; return
	var f := _av(g.cap)
	if r.randf() < 0.6: # une connaissance arrive en face
		for h in F.gens:
			if h == g or h.et != g.et or h.duo or h.z != g.z or h.v > 2.3 or h.re or h.et != Foule.MARCHE and h.et != Foule.FLANE: continue
			var w := h.p - g.p; w.y = 0.0; var l := w.length(); if l < 3.0 or l > 9.0 or w.dot(f) < l * 0.7 or _a_un_duo(h) or not F.hum.entre(g.p, h.p): continue
			var t := r.randf_range(7.0, 18.0); var m := (g.p + h.p) * 0.5; for q: Array in [[g, h, -1.0], [h, g, 1.0]]: var a := Acte.new(); a.k = SALUT; a.qui = q[1]; a.w = m + w / l * 0.47 * q[2]; a.t = t; a.tg = r.randf_range(0.0, 0.35); q[0].acte = a; q[0].et = VIT
			return
	var es := F.get_world_3d().direct_space_state; var cote := f.cross(Vector3.UP)
	for s: float in ([1.0, -1.0] if r.randf() < 0.5 else [-1.0, 1.0]):
		var d := cote * s; var q := es.intersect_ray(PhysicsRayQueryParameters3D.create(g.p + Vector3.UP * 1.45, g.p + Vector3.UP * 1.45 + d * 4.5, 1)); if q.is_empty() or absf(q.normal.y) > 0.2 or q.normal.dot(d) > -0.8: continue
		var bas := es.intersect_ray(PhysicsRayQueryParameters3D.create(g.p + Vector3.UP * 0.5, g.p + Vector3.UP * 0.5 + d * 4.5, 1)); if bas.is_empty() or absf(bas.position.distance_to(g.p) - q.position.distance_to(g.p)) > 0.45: continue
		var n: Vector3 = q.normal; n.y = 0.0; n = n.normalized(); var a := Acte.new(); a.reg = q.position; var centre: bool = Vector2(g.p.x - 430.0, g.p.z - 2330.0).length() < 420.0
		if centre and r.randf() < 0.65: a.k = VITRINE; a.w = q.position + n * r.randf_range(0.75, 1.1); a.t = r.randf_range(5.0, 14.0)
		else: a.k = MUR; a.w = q.position + n * 0.30; a.reg = q.position + n * 9.0; a.t = r.randf_range(12.0, 40.0)
		a.w.y = g.p.y; if F.occupe_mur(a.w + n * 0.12) or es.intersect_ray(PhysicsRayQueryParameters3D.create(a.w + Vector3.UP, a.w + Vector3.DOWN, 1)).is_empty(): continue
		for h in F.gens: if h != g and h.acte and h.acte.w.distance_to(a.w) < 0.8: return
		g.acte = a; g.et = VIT; return
func _a_un_duo(h: Foule.Gens) -> bool: ## quelqu'un l'accompagne ?
	for g in F.gens: if g.duo == h: return true
	return false

# --- à chaque image ---
func _fin(g: Foule.Gens) -> void: ## il reprend sa route
	var a := g.acte; g.acte = null; g.h = 0.0; g.te = F.rng.randf_range(12.0, 40.0); if a and a.b >= 0: pris.erase(a.b)
	if g.z >= 0: g.et = Foule.FLANE; g.f = g.p; g.t = 0.0; return
	g.cle = Vector2i.MAX; if g.a < 0: var c := F._coin_proche(g.p); if c >= 0 and F.C[c].distance_to(g.p) < 60.0: g.a = c; g.b = c
	if g.a >= 0: g.et = Foule.MARCHE; g.blo = 0.0
	else: g.et = Foule.STATIQUE; g.an = "attente"; g.cle = Vector2i(200000 + _case(g.p).x, _case(g.p).y)
func _joue(g: Foule.Gens, a: Acte, L: Array, dt: float) -> void: ## enchaîne des gestes, chacun quelques secondes
	a.tg -= dt; if a.tg <= 0.0: a.an = L[F.rng.randi() % L.size()]; a.tg = F.rng.randf_range(3.5, 8.0)
	F.hum._geste(g, a.an, dt)
func pas(g: Foule.Gens, dt: float) -> void:
	var a := g.acte; var H := F.hum; if a == null: _fin(g); return
	match a.k:
		VITRINE, MUR, PUBLIC:
			a.t -= dt
			if a.ph == 0:
				if H._marche(g, a.w, g.v, dt): a.ph = 1
				elif g.blo > 2.5: _fin(g)
				return
			if a.t <= 0.0 or (a.k == PUBLIC and not a.sc in spec): _fin(g); return
			if a.k != MUR and g.p.distance_to(a.w) > 0.6: a.ph = 0; return
			if not H._tourne(g, a.reg if a.k != PUBLIC else a.sc.p, dt, 3.5): H._geste(g, "pietine", dt)
			else: _joue(g, a, ["regarde", "regarde", "attente", "montre"] if a.k == VITRINE else (["adosse", "adosse", "telephone"] if a.k == MUR else ["applaudit", "attente", "attente", "croise", "regarde", "filme"]), dt)
		SALUT:
			var h := a.qui; if h.acte == null or h.acte.qui != g or h.et != VIT or h.p.distance_to(g.p) > 12.0: _fin(g); return
			match a.ph:
				0: # il le reconnaît et lui fait signe
					a.tg -= dt; if a.tg > 0.0: g.an = "attente"; return
					if H._tourne(g, h.p, dt, 5.0): H._geste(g, "coucou", dt)
					else: H._geste(g, "pietine", dt)
					if a.tg < -1.1: a.ph = 1; a.tg = 0.0
				1:
					if H._marche(g, a.w, g.v, dt): a.ph = 2
					elif g.blo > 2.5: _fin(g)
				2:
					a.t -= dt; if not H._tourne(g, h.p, dt): H._geste(g, "pietine", dt)
					elif h.acte.ph < 2: H._geste(g, "attente", dt)
					else: _joue(g, a, ["parle", "parle", "rit"] if (int(a.t / 4.0) + (1 if g.s > h.s else 0)) % 2 == 0 else ["attente", "croise", "rit"], dt)
					if a.t <= 0.0: a.ph = 3; a.tg = 1.1; h.acte.t = minf(h.acte.t, 0.0)
				3: a.tg -= dt; H._geste(g, "coucou", dt); if a.tg <= 0.0: _fin(g)
		BANC:
			var cap: float = B[a.b / 2][1]; var s := _place(a.b) - _av(cap) * 0.02; var dv := s + _av(cap) * 0.42
			match a.ph:
				0:
					if H._marche(g, a.w, g.v, dt): a.ph = 1
					elif g.blo > 2.5: _fin(g)
				1:
					if H._tourne(g, g.p + _av(cap) * 4.0, dt): a.ph = 2; a.tg = 0.0; a.an = _air_assis(a.b)
					else: H._geste(g, "pietine", dt)
				2, 4: # s'assied, ou se relève : le buste passe devant les pieds
					a.tg = minf(a.tg + dt / 0.95, 1.0); var u := smoothstep(0.0, 1.0, a.tg if a.ph == 2 else 1.0 - a.tg); g.cap = lerp_angle(g.cap, cap, 1.0 - exp(-dt * 8.0)); g.an = "assoit"; g.ph = u * 0.96; var v := dv.lerp(s, u); g.p.x = v.x; g.p.z = v.z; g.h = 0.0
					if a.tg >= 1.0:
						if a.ph == 2: a.ph = 3; g.h = _haut(g); g.an = a.an; g.an_ = a.an
						else: _fin(g)
				3:
					a.t -= dt; if g.p.distance_to(s) > 0.6: _fin(g); return # une voiture l'a fait bondir
					g.p.x = s.x; g.p.z = s.z; g.h = _haut(g); g.cap = cap; H._geste(g, a.an, dt); a.tg -= dt; if a.tg < 0.0: a.tg = F.rng.randf_range(9.0, 22.0); a.an = _air_assis(a.b)
					if a.t <= 0.0 and g.p.distance_to(F.jeu.pos()) < 60.0: a.ph = 4; a.tg = 0.0; g.h = 0.0
		JONGLE: a.sc.bis += dt; g.an = "jongle"; g.ph = fposmod(a.sc.bis / TJ, 1.0)
		PHOTO: _joue(g, a, ["filme"] if a.ph == 0 else ["coucou", "attente", "rit"], dt)
