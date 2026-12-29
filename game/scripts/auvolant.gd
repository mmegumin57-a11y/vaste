class_name AuVolant
## Rato vit aux commandes : son corps encaisse les forces, il regarde où il va, tourne le volant en reprenant ses mains, passe les vitesses, se crispe avant un choc et réagit au froid, à la musique ou à la victoire.
const TEMPO := {"mus_brume": 72.0, "mus_horizon": 100.0, "mus_neon": 122.0, "mus_course": 174.0, "mus_couronne": 84.0, "mus_lofi": 82.0}
var jeu: Jeu
var v: Vehicule = null
var c: Perso
var t := 0.0
# ressorts : [valeur, vitesse] ; buste et tête, chacun de côté (x), en hauteur (y) et d'avant en arrière (z)
var b := Vector3.ZERO; var bv := Vector3.ZERO; var h := Vector3.ZERO; var hv := Vector3.ZERO
var vp := Vector3.ZERO; var ac := Vector3.ZERO
var yeux := Vector2.ZERO; var vue := Vector2.ZERO; var torse := 0.0 # regard voulu et regard atteint (cap, hauteur), torsion du buste
var coup_ := {"d": 0.0, "att": 2.0, "p": Vector3.ZERO, "o": Vector2.ZERO, "v": null} # coup d'œil en cours
var peur := 0.0; var peur_v := 0.0; var imp := 9.0; var t_ray := 0.0
var sonne := 0.0; var colere := 0.0; var froid := 0.0; var joie := 0.0; var triste := 0.0; var rythme := 0.0; var t_ryt := 8.0; var calme := 0.0; var arret := 0.0
var rap := 1; var t_lev := 0.0; var une_main := 0.0
var geste := ""; var tg := 0.0; var dg := 1.0; var t_rien := 6.0 # petit geste libre en cours
var pris := [0.0, 0.0]; var rep := [-1.0, -1.0]; var de := [0.0, 0.0] # volant : angle tenu par chaque main (par rapport à sa place), reprise en cours, angle de départ
var w := [0.0, 0.0]; var but := [Vector3.ZERO, Vector3.ZERO]; var pied := 0.0; var dern: Array = [null, null] # levier que chaque main tient ou vient de lâcher
var rng := RandomNumberGenerator.new()
var vu_b := -1 # dernière bosse du toit reportée sur l'habitacle
func _init(j: Jeu) -> void: jeu = j; rng.randomize(); j.courses.terminee.connect(_fini)
func _fini(p: int) -> void:
	if p == 1: joie = 5.0
	elif p <= 3: joie = 2.4
	else: triste = 4.0
func remise(o: Vehicule) -> void: ## il change de véhicule
	c.lache = {"mainG": 0.0, "mainD": 0.0}; _decor(o)
	v = o; b = Vector3.ZERO; bv = b; h = b; hv = b; vp = o.linear_velocity; ac = b; peur = 0.0; sonne = 0.0; colere = 0.0; rap = o.rapport; t_lev = 0.0; geste = ""; w = [0.0, 0.0]; pris = [0.0, 0.0]; rep = [-1.0, -1.0]; une_main = 0.0; calme = 0.0; arret = 0.0; pied = 0.0; vue = Vector2.ZERO; torse = 0.0; coup_.d = 0.0
var deco: Node3D = null; var dvol: Node3D; var dmat: ShaderMaterial; var ang_ := 0.0; var t_deco := 0.0
func _decor(o: Vehicule) -> void: ## vue de l'extérieur, la voiture conduite reçoit la vraie planche de bord, son levier et un volant qui tourne
	if is_instance_valid(deco): deco.queue_free(); var a: Variant = deco.get_meta("v"); if is_instance_valid(a) and (a as Vehicule).m: (a as Vehicule).m.mat.set_shader_parameter("planche", 0.0)
	deco = null; var manche: bool = o.id in ["foudre", "martinet"]; if (not o.d.has("volant") and not manche) or o.eng: return # manche visible à travers la verrière
	deco = Node3D.new(); deco.set_meta("v", o); o.m.corps.add_child(deco); dmat = o.m.mat_dedans(); vu_b = -1; ang_ = 0.0
	if manche: _manches(o); dvol = null; return
	for n in o.m.habillage(): _piece(n, deco, o.id)
	dvol = Node3D.new(); dvol.position = Embarque.v3(o.d.volant.p); deco.add_child(dvol); _piece(o.d.volant.m, dvol)
static var cou_ := {}
func _coupe(n: String, vid: String) -> Mesh: ## la cabine détaillée descend plus bas que la caisse : vue de dehors, elle s'arrête au plancher
	if cou_.has(n): return cou_[n]
	var m := Vmsh.load_mesh(n); var B: Array = Modele.cotes().get("bas", {}).get(vid, []); var r: Mesh = m
	if not B.is_empty() and m.get_aabb().position.y < float(B[0]) + 0.02:
		var y := float(B[0]) + 0.02; var a := ArrayMesh.new(); r = a
		for s in m.get_surface_count():
			var A := m.surface_get_arrays(s); var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]; for i in V.size(): if V[i].y < y: V[i].y = y
			A[Mesh.ARRAY_VERTEX] = V; a.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
	cou_[n] = r; return r
func _piece(n: String, p: Node3D, vid := "") -> void: var i := MeshInstance3D.new(); i.mesh = Vmsh.load_mesh(n) if vid == "" else _coupe(n, vid); i.material_override = dmat; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.add_child(i)
static var man_ := {}
func _manches(o: Vehicule) -> void: ## seulement les manches de la cabine détaillée : le reste dépasserait du fuselage
	if not man_.has(o.id):
		var m := Vmsh.load_mesh("k_" + o.id); var r := ArrayMesh.new(); var B: Array[AABB] = []
		for q: Array in Modele.prise(o.id).values(): B.append(AABB(Vector3(q[0] - 0.05, q[1] - 0.24, q[2] - 0.08), Vector3(0.10, 0.36, 0.16)))
		for s in m.get_surface_count():
			var a := m.surface_get_arrays(s); var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var g := PackedInt32Array()
			for t in range(0, ix.size(), 3):
				for b in B:
					if b.has_point(V[ix[t]]) and b.has_point(V[ix[t + 1]]) and b.has_point(V[ix[t + 2]]): g.append_array([ix[t], ix[t + 1], ix[t + 2]]); break
			if not g.is_empty(): a[Mesh.ARRAY_INDEX] = g; r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		man_[o.id] = r
	var i := MeshInstance3D.new(); i.mesh = man_[o.id]; i.material_override = dmat; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; deco.add_child(i)
func _planche(dt: float, fp: bool) -> void:
	vu_b = Habitacle.toit(v.m, dmat, vu_b); var on: bool = not fp and not jeu.emb.geste(); if deco.visible != on or t_deco == 0.0: deco.visible = on; if dvol: v.m.mat.set_shader_parameter("planche", float(on))
	if dvol: ang_ = lerpf(ang_, clampf(-v.braq * lerpf(3.4, 7.0, clampf(absf(v.vit) / 60.0, 0.0, 1.0)), -1.75, 1.75), 1.0 - exp(-dt * 14.0)); if dvol: dvol.basis = Basis(Vector3.RIGHT, -float(v.d.volant.t)) * Basis(Vector3.BACK, ang_ * (0.8 if v.d.volant.y else 1.0))
	t_deco -= dt; if t_deco <= 0.0: t_deco = 0.14; for q: String in ["phares", "feux", "frein", "cadran"]: dmat.set_shader_parameter(q, v.m.mat.get_shader_parameter(q))
func choc(q: float) -> void: ## force ressentie ; appelé par jeu.gd
	if v == null: return
	sonne = maxf(sonne, clampf((q - 3.0) / 13.0, 0.0, 1.0) * 2.6); hv += Vector3(rng.randf_range(-1, 1), 1.0, rng.randf_range(-0.5, 0.5)) * minf(q, 20.0) * 0.10; peur = maxf(peur, 0.6)
	if q > 3.5 and q < 15.0 and rng.randf() < 0.65 and joie <= 0.0: colere = 2.6
func ouvert() -> bool: return v.genre in ["moto", "quad", "motovolante", "attelage", "jetpack"] or v.id in ["scarabee", "monoplace", "puce", "ecume", "riviera"] or v.c.son == "jetski"
func maj(o: Vehicule, p: Perso, dt: float) -> void:
	dt = minf(dt, 0.05); c = p; if o != v: remise(o)
	if dt <= 0.0: return
	t += dt; var B := v.global_basis.orthonormalized(); var s := absf(v.vit); var fp: bool = jeu.dedans; var volant: bool = v.d.has("volant") and v.eng == null; var guidon := c.anim == "moto"; var libre: bool = v.eng == null
	_corps(B, dt); _danger(B, s, dt); _humeur(s, dt); _regard(B, s, dt, volant)
	# buste et tête
	var kb := 0.55 if fp else 1.0; var fr := froid * 0.014 * sin(t * 88.0) * (0.5 + 0.5 * sin(t * 2.3)); var bt := 0.0
	if rythme > 0.0: bt = pow(absf(sin(t * PI * _bps())), 3.0) * rythme
	var ga := 0.35 if guidon else 1.0; var tete := Quaternion(Vector3.UP, vue.x * 0.62) * Pose.e(vue.y * 0.6 + h.z * 0.85 - h.y * 0.5 - bt * 0.13 - triste_k() * 0.42 - peur * 0.22, 0.0, -h.x * 1.3 + _sonne().x)
	var cou := Pose.e(-b.z * 0.45 * kb * ga, 0.0, b.x * 0.75 * kb * ga) * Quaternion(Vector3.UP, vue.x * 0.38) * Pose.e(vue.y * 0.4 + h.z * 0.45 - peur * 0.12 - bt * 0.05 - triste_k() * 0.20 + _sonne().y, 0.0, -h.x * 0.6)
	var res := sin(t * 1.5) * 0.008
	c.plus = {1: Pose.e((b.z * 0.55 + peur * 0.05) * kb * ga, torse * 0.45 * float(not fp), -b.x * 0.55 * kb * ga), 2: Pose.e((b.z * 0.45 + peur * 0.05 + res) * kb * ga + fr, torse * 0.55 * float(not fp), -b.x * 0.45 * kb * ga + fr * 0.6), 3: cou, 4: tete}
	c.plus_t = Vector3(0, clampf(b.y, -0.05, 0.05) * (0.4 if fp else 1.0) + absf(fr) * 0.1, 0); c.vif = 22.0
	# mains
	var a: Array[Vector3] = [c.cibles.get("mainG", Vector3.ZERO), c.cibles.get("mainD", Vector3.ZERO)]
	if volant: _volant(a, dt)
	if deco: _planche(dt, fp)
	if c.os: c.os.ferm = [NAN, NAN]; c.os.tape = 0.0
	if libre and (volant or guidon or v.d.has("main")): _mains(a, s, dt, volant, guidon)
	if c.cibles.has("mainG"): c.cibles["mainG"] = a[0]; c.cibles["mainD"] = a[1]
	if v.genre == "moto": _pied(s, dt)
	c.mat.set_shader_parameter("cabine", 0.0 if ouvert() or fp else (0.9 if World.hq else 0.5))
	_visage(s, dt)
func _corps(B: Basis, dt: float) -> void: ## deux masses sur ressorts : le buste, puis la tête qui le suit en retard
	var x := (v.linear_velocity - vp) / dt; vp = v.linear_velocity; if x.length() > 160.0: x = x.normalized() * 160.0
	ac = ac.lerp(B.transposed() * x, 1.0 - exp(-dt * 16.0)); var n := 3; var e := dt / n
	var but_b := Vector3(clampf(-ac.x * 0.013, -0.26, 0.26), clampf(-ac.y * 0.0016, -0.05, 0.05), clampf(-ac.z * 0.016, -0.42, 0.20)) # freiner jette en avant, accélérer plaque au siège
	for i in n:
		bv += ((but_b - b) * 95.0 - bv * 11.0) * e; b += bv * e
		hv += ((b * 0.75 + Vector3(but_b.x, but_b.y * 2.0, but_b.z) * 0.35 - h) * 120.0 - hv * 9.5) * e; h += hv * e
	b = b.clamp(Vector3(-0.32, -0.07, -0.50), Vector3(0.32, 0.07, 0.24)); h = h.clamp(Vector3(-0.34, -0.12, -0.40), Vector3(0.34, 0.12, 0.30))
func _danger(B: Basis, s: float, dt: float) -> void: ## il voit venir le mur
	t_ray -= dt; imp -= dt
	if t_ray <= 0.0:
		t_ray = 0.06; var V := v.linear_velocity; var l := V.length()
		if l > 8.0 and v.genre != "avion":
			var o := v.global_transform * Vector3(0, minf(0.75, v.d.h * 0.6), 0); var q := PhysicsRayQueryParameters3D.create(o, o + V * 0.62 + V / l * float(v.d.l) * 0.5, 3); q.exclude = [v.get_rid(), jeu.joueur.get_rid()]; var r := v.get_world_3d().direct_space_state.intersect_ray(q)
			if not r.is_empty() and absf(r.normal.y) < 0.55:
				var vo: Vector3 = r.collider.linear_velocity if r.collider is RigidBody3D else Vector3.ZERO; var f := -(V - vo).dot(r.normal)
				if f > 8.0: imp = maxf((o.distance_to(r.position) - float(v.d.l) * 0.5) / maxf((V - vo).length(), 1.0), 0.0) + 0.02
		if v.air > 0.7 and v.genre in ["voiture", "quad", "attelage"]: imp = maxf(imp, 0.25) if imp > 0.25 else imp; peur_v = 0.6
		else: peur_v = 0.0
	var k := maxf(1.0 if imp > -0.15 and imp < 0.62 else 0.0, peur_v); peur = lerpf(peur, k, 1.0 - exp(-dt * (16.0 if k > peur else 2.6)))
func _humeur(s: float, dt: float) -> void:
	sonne = maxf(sonne - dt, 0.0); joie = maxf(joie - dt, 0.0); triste = maxf(triste - dt, 0.0); if s < 12.0 or colere < 2.5: colere = maxf(colere - dt, 0.0)
	var W: PackedFloat32Array = jeu.main.meteo.W; var fr := clampf(W[3] * 1.3 - 0.2, 0.0, 1.0) * (1.0 if ouvert() else 0.35); if ouvert(): fr = maxf(fr, jeu.main.atmos.rain * 0.5)
	froid = lerpf(froid, fr if v.genre != "sousmarin" else 0.0, 1.0 - exp(-dt * 0.8)); arret = arret + dt if s < 0.6 else 0.0
	calme = calme + dt if peur < 0.1 and absf(v.dir) < 0.12 and v.frein < 0.1 and s > 7.0 and s < 45.0 and v.derape < 0.05 else 0.0
	t_ryt -= dt; var mus: bool = Sons.I != null and TEMPO.has(Sons.I.air_) and (jeu.courses.etat == "")
	if t_ryt < 0.0: t_ryt = rng.randf_range(9.0, 16.0) if rythme < 0.01 else rng.randf_range(12.0, 26.0); set_meta("ryt", rythme < 0.01)
	rythme = move_toward(rythme, 1.0 if mus and bool(get_meta("ryt", false)) and (calme > 2.0 or arret > 1.0) and peur < 0.1 and colere <= 0.0 else 0.0, dt * 0.9)
func _bps() -> float: return float(TEMPO.get(Sons.I.air_ if Sons.I else "", 90.0)) / 60.0 * (0.5 if Sons.I and Sons.I.air_ == "mus_course" else 1.0)
func triste_k() -> float: return smoothstep(0.0, 0.6, triste) * smoothstep(4.0, 3.4, triste)
func _sonne() -> Vector2: var k := minf(sonne * 0.7, 1.0); return Vector2(sin(t * 5.2), cos(t * 4.1)) * 0.20 * k # la tête tourne en rond après un gros choc
func _regard(B: Basis, s: float, dt: float, volant: bool) -> void:
	var o := Vector2.ZERO; var tq := 0.0; var vi := 7.0; coup_.att -= dt; coup_.d -= dt
	var recule := v.vit < -0.7 or (v.frein > 0.3 and s < 0.7 and v.vit < 0.05 and v.genre in ["voiture", "quad"])
	if peur > 0.3: o = Vector2(0, -0.03); vi = 18.0
	elif recule and v.genre in ["voiture", "quad", "bateau"]: var dr := 1.0 if v.d.siege[0] <= 0.05 else -1.0; o = Vector2(-1.55 * dr, -0.02); tq = -0.62 * dr; vi = 5.5 # par-dessus l'épaule
	elif sonne > 0.6: o = Vector2(0.25 * sin(t * 3.0), -0.25)
	else:
		if s > 6.0: var l := B.transposed() * v.linear_velocity; o.x = clampf(atan2(-l.x, maxf(-l.z, 2.0)) * 0.85, -0.8, 0.8) # en glisse, il regarde où il va vraiment
		o.x += -v.dir * (0.10 if c.anim == "moto" else 0.38) * minf(s / 8.0, 1.0); o.y = -0.02
		if coup_.d > 0.0:
			if is_instance_valid(coup_.v): coup_.p = (coup_.v as Node3D).global_position + Vector3.UP
			o = _vers(B, coup_.p) if coup_.p != Vector3.ZERO else coup_.o; vi = 9.0
		elif coup_.att <= 0.0 and absf(v.dir) < 0.4 and v.derape < 0.1: _coup_oeil(B, s)
	yeux = o; vue = vue.lerp(o, 1.0 - exp(-dt * vi)); torse = lerpf(torse, tq, 1.0 - exp(-dt * 5.0))
	if c.os: c.os.vise = ((o - vue) * 0.8).clamp(Vector2(-0.45, -0.2), Vector2(0.45, 0.2)); if (o - vue).length() > 0.08 or coup_.d > 0.0: c.os.t_oeil = 0.25 # les yeux partent avant la tête
func _vers(B: Basis, p: Vector3) -> Vector2: var d := B.transposed() * (p - v.global_transform * (Embarque.v3(v.d.siege) + Vector3.UP * 0.6)); return Vector2(clampf(atan2(-d.x, -d.z), -1.35, 1.35), clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.35, 0.30))
func _coup_oeil(B: Basis, s: float) -> void: ## un voisin, un rétroviseur, le paysage
	coup_.p = Vector3.ZERO; coup_.v = null; var m := 15.0; var X := v.global_transform.affine_inverse(); var L: Array = []
	for n: Node in jeu.autres: if n.has_method("vehicules"): L.append_array(n.vehicules())
	for q: Variant in L:
		if not is_instance_valid(q) or q == v: continue
		var d: Vector3 = X * (q as Node3D).global_position; if d.length() < m and absf(d.x) > 1.2 and d.z < 5.0 and d.z > -13.0: m = d.length(); coup_.v = q; coup_.p = (q as Node3D).global_position
	if m > 14.9:
		for q in jeu.trafic.autos: var d: Vector3 = X * q.pos; if d.length() < m and absf(d.x) > 1.2 and d.z < 5.0 and d.z > -13.0: m = d.length(); coup_.p = q.pos + Vector3.UP
	if m < 14.9: coup_.d = rng.randf_range(0.6, 1.1); coup_.att = rng.randf_range(3.0, 5.5); return
	var g: bool = v.d.siege[0] < 0.05; var R := [[Vector2(-0.62 if g else 0.62, 0.14), 0.45], [Vector2(0.75, -0.10), 0.5], [Vector2(-0.80, -0.10), 0.5]]; var e: Array = R[rng.randi() % 3]
	if s < 1.0: e = [Vector2(rng.randf_range(-0.9, 0.9), rng.randf_range(-0.10, 0.18)), rng.randf_range(0.9, 2.2)]
	coup_.o = e[0]; coup_.d = e[1]; coup_.att = float(e[1]) + (rng.randf_range(1.2, 3.0) if s < 1.0 else rng.randf_range(4.0, 8.0))
# --- mains ---
static func place(q: Dictionary) -> float: return deg_to_rad(float(q.a) if q.y else maxf(float(q.a), 24.0)) ## angle des mains : au-dessus des branches
static func jante(q: Dictionary, s: float, a: float) -> Array: ## point de la jante, axe vers le pouce et rayon
	var th := a if s > 0.0 else PI - a; var u := bord(q, th); return [float(q.p[0]) + u[0].x, float(q.p[1]) + u[0].y, float(q.p[2]), s * u[1].x, s * u[1].y, 0.0, q.b]
static func bord(q: Dictionary, th: float) -> Array[Vector2]: ## point de la jante à l'angle th du volant et sa tangente : certains volants ont un bas ou des côtés plats
	var F: Array = Modele.prise(q.m).get("r", []); if F.is_empty() or q.y: return [Vector2.from_angle(th) * float(q.r), Vector2.from_angle(th).orthogonal() * -1.0]
	var P := func(t: float) -> Vector2: var x := fposmod(t, TAU) / TAU * F.size(); var i := int(x) % F.size(); return Vector2.from_angle(t) * lerpf(F[i], F[(i + 1) % F.size()], x - floorf(x))
	return [P.call(th), ((P.call(th + 0.12) as Vector2) - (P.call(th - 0.12) as Vector2)).normalized()]
func _loc(p: Vector3) -> Vector3: return (p - c.position) / c.scale.x # du véhicule au personnage
func _volant(a: Array[Vector3], dt: float) -> void: ## chaque main suit la jante, puis lâche et la reprend plus loin : on ne croise jamais les bras
	var q: Dictionary = v.d.volant; var hab := jeu.cam.hab if jeu.dedans and is_instance_valid(jeu.cam.hab) and jeu.cam.hab.vol else null; var ang: float = (hab.ang if hab else ang_) * (0.8 if q.y else 1.0); var B := Basis(Vector3.RIGHT, -float(q.t)); var a0 := place(q)
	for g in 2:
		var s := 2.0 * g - 1.0; var dep: float = ang - pris[g] # écart entre la main et sa place de repos
		if rep[g] < 0.0 and rep[1 - g] < 0.0 and absf(dep) > 0.95 and not q.y: rep[g] = 0.0; de[g] = dep
		var le := 0.0
		if rep[g] >= 0.0: rep[g] += dt / 0.24; var u: float = minf(rep[g], 1.0); u = u * u * (3.0 - 2.0 * u); dep = lerpf(de[g], 0.0 - signf(de[g]) * 0.30, u); le = sin(u * PI) * 0.055; if rep[g] >= 1.0: rep[g] = -1.0; pris[g] = ang - dep
		elif absf(ang) < 0.10 and absf(dep) > 0.12 and rep[1 - g] < 0.0: pris[g] = lerpf(pris[g], ang, 1.0 - exp(-dt * 5.0)); dep = ang - pris[g]
		if g == 1 and une_main > 0.0: dep += une_main * 1.05
		var th := (a0 if g == 1 else PI - a0) + dep - ang; var u := bord(q, th); var R := Basis(Vector3.BACK, ang); a[g] = _loc(Embarque.v3(q.p) + B * (R * Vector3(u[0].x, u[0].y, le))); var n: String = ["mainG", "mainD"][g]; if c.prises.has(n): c.prises[n] = [B * (R * Vector3(s * u[1].x, s * u[1].y, 0)), float(q.b) / c.scale.x, 1.0 - minf(le / 0.03, 1.0)]
func _mains(a: Array[Vector3], s: float, dt: float, volant: bool, guidon: bool) -> void:
	var S := Embarque.v3(v.d.siege); var o: Array = [null, null]; var vit := 8.0; var ferm := [NAN, NAN]; var bar: Array = [null, null]; var cx := S.x if not guidon else 0.0; var hp := S.y + (0.0 if not guidon else 0.04) # hanches
	var cote := -1.0 if S.x > 0.05 else 1.0; var gi := 1 if cote > 0.0 else 0 # main du côté du levier
	t_lev -= dt
	if volant and not String(Modele.data()[v.id].volant.m).split("_")[1] in ["super", "proto", "kart", "course"] and absf(S.x) > 0.2: # levier au plancher
		var pl := Modele.prise(v.id); var lv: Array = pl.get("lev", []); var fm: Array = pl.get("frein", [])
		if v.rapport != rap: if absf(v.braq) < 0.16 and v.derape < 0.2 and rep[gi] < 0.0: t_lev = 0.62 if t_lev <= 0.0 else maxf(t_lev, 0.36); set_meta("lv", 1.0 if v.rapport % 2 == 0 else -1.0)
		if v.main > 0.3 and s > 3.0 and fm.size() > 0: o[gi] = Vector3(fm[0], fm[1], fm[2]); vit = 17.0; ferm[gi] = 0.95; bar[gi] = [Vector3(fm[3], fm[4], fm[5]), fm[6], Vector3(cote * 1.6, 0.2, 0)] # la main se pose par-dessus
		elif t_lev > 0.0 and lv.size() > 0: o[gi] = Vector3(lv[0], lv[1], lv[2] + float(get_meta("lv", 1.0)) * 0.012 * smoothstep(0.42, 0.26, t_lev)); vit = 15.0; ferm[gi] = 0.7; bar[gi] = [Vector3(-cote, 0.25, -0.1).normalized(), lv[3]]
	rap = v.rapport
	if v.vit < -0.7 and volant and absf(S.x) > 0.2 and jeu.dedans == false: o[gi] = Vector3(cote * 0.20, S.y + 0.52, S.z + 0.16); ferm[gi] = 0.25; vit = 6.0 # la main sur le dossier d'à côté pour reculer
	# conduite tranquille : une main en haut du volant, l'autre sur la cuisse
	var tq := volant and calme > 7.0 and jeu.courses.etat == "" and rythme < 0.05; une_main = move_toward(une_main, float(tq), dt * (0.9 if tq else 3.5))
	if une_main > 0.05 and o[0] == null: o[0] = Vector3(cx - 0.13, hp + 0.15, S.z - 0.30); ferm[0] = 0.15; vit = 4.0
	_gestes(o, ferm, s, cx, hp, S, guidon, dt)
	if peur > 0.35: o = [null, null] if geste != "bras" else o; vit = 14.0
	for g in 2:
		if o[g] != null: but[g] = (but[g] as Vector3).lerp(o[g], 1.0 - exp(-dt * vit * 1.4)) if w[g] > 0.02 else o[g]
		if bar[g] != null: dern[g] = bar[g]
		elif o[g] != null: dern[g] = null
		w[g] = move_toward(w[g], 1.0 if o[g] != null else 0.0, dt * vit * 0.42); var k: float = w[g]; k = k * k * (3.0 - 2.0 * k); c.lache["mainD" if g == 1 else "mainG"] = k
		var pn: String = ["mainG", "mainD"][g]
		if k > 0.0 and c.prises.has(pn): # il lâche la commande, puis serre le levier
			if k < 0.5 or dern[g] == null: c.prises[pn][2] = minf(c.prises[pn][2], maxf(1.0 - 2.0 * k, 0.0))
			else: c.prises[pn] = [dern[g][0], float(dern[g][1]) / c.scale.x, 2.0 * k - 1.0] + (dern[g] as Array).slice(2)
		if k > 0.0: var d := _loc(but[g]); a[g] = a[g].lerp(d, k) + Vector3(0, sin(k * PI) * 0.045, 0); if c.os: c.os.ferm[g] = ferm[g] if k > 0.6 else (0.35 if k > 0.1 else NAN)
	if c.os and rythme > 0.3: c.os.tape = rythme * _bps() # les doigts battent la mesure
func _gestes(o: Array, ferm: Array, s: float, cx: float, hp: float, S: Vector3, guidon: bool, dt: float) -> void: ## colère, victoire, froid, et ce qu'on fait quand on attend
	if v.genre in ["avion", "helico", "sousmarin"]: return # cabine étroite : il garde les mains aux commandes
	tg += dt; var haut := ouvert() # le poing peut dépasser du toit
	var T := c.transform * (c.sk.get_bone_global_pose(4).origin + c.plus_t) # les gestes se placent par rapport à sa tête
	if joie > 0.0 and s < 22.0:
		geste = "bras"; var f := absf(sin(t * 6.5)); var P := T + (Vector3(-0.27, 0.26 + f * 0.13, -0.08) if haut else Vector3(-0.17, -0.07 + f * 0.09, -0.27)); o[0] = P; ferm[0] = 1.0
		if joie > 1.6 and s < 2.0: o[1] = Vector3(2.0 * T.x - P.x, P.y, P.z); ferm[1] = 1.0
		return
	if colere > 0.0 and colere < 2.4 and s < 14.0:
		geste = "colere"; var f := pow(absf(sin(t * 8.0)), 0.6)
		if colere > 1.2 or guidon: o[0] = T + (Vector3(-0.27, 0.17 + 0.07 * sin(t * 15.0), -0.20) if haut else Vector3(-0.17, 0.06 * sin(t * 15.0), -0.27)); ferm[0] = 1.0 # il brandit le poing
		else: o[1] = Vector3(cx + 0.10, hp + 0.34 + 0.13 * f, S.z - 0.40); ferm[1] = 1.0 # puis tape sur le volant
		return
	if sonne > 0.2 and sonne < 1.9 and s < 6.0: geste = "tete"; o[1] = T + Vector3(0.09 + 0.02 * sin(t * 9.0), 0.15, 0.0); ferm[1] = 0.1; return # il se frotte le crâne
	if geste in ["bras", "colere", "tete"]: geste = ""; t_rien = 4.0
	if arret < 1.2 or (Input.is_action_pressed("avancer") and jeu.libre) or jeu.courses.etat == "feux": geste = ""; t_rien = maxf(t_rien, 2.5); return
	t_rien -= dt
	if geste == "" and t_rien <= 0.0: # à l'arrêt, il s'occupe
		var L := ["gratte", "etire", "montre", "nez"]; if froid > 0.3: L = ["souffle", "souffle", "nez"]
		geste = L[rng.randi() % L.size()]; tg = 0.0; dg = {"gratte": 1.7, "etire": 2.4, "montre": 1.8, "nez": 1.2, "souffle": 3.4}[geste]
	if geste != "" and tg > dg: geste = ""; t_rien = rng.randf_range(4.0, 9.0) * (0.5 if froid > 0.3 else 1.0)
	match geste:
		"gratte": o[1] = T + Vector3(0.12, 0.09 + 0.016 * sin(t * 24.0), 0.04); ferm[1] = 0.45 # derrière l'oreille
		"nez": o[1] = T + Vector3(0.03 + 0.02 * sin(t * 14.0), -0.02, -0.22); ferm[1] = 0.6
		"montre": o[0] = T + Vector3(-0.04, -0.22, -0.27); ferm[0] = 0.6; coup_.o = Vector2(0.05, -0.55); coup_.p = Vector3.ZERO; coup_.v = null; coup_.d = 0.2
		"etire": var k := sin(minf(tg / dg, 1.0) * PI); for g in 2: o[g] = T + (Vector3((2 * g - 1) * (0.20 + 0.10 * k), 0.10 + 0.32 * k, -0.10) if haut else Vector3((2 * g - 1) * (0.12 + 0.06 * k), -0.10, -0.30 - 0.12 * k)); ferm[g] = lerpf(0.9, -0.6, k)
		"souffle": var f := 0.018 * sin(t * 19.0); for g in 2: o[g] = T + Vector3((2 * g - 1) * 0.045, -0.09 + f * (2 * g - 1), -0.24); ferm[g] = 0.30 # il se frotte les mains devant le museau
func _pied(s: float, dt: float) -> void: ## moto arrêtée : un pied par terre
	pied = move_toward(pied, 1.0 if s < 1.4 and v.au_sol > 0 and v.gaz < 0.3 else 0.0, dt * 4.0); if pied <= 0.0 or not c.cibles.has("piedG"): return
	var k := pied * pied * (3.0 - 2.0 * pied); c.cibles["piedG"] = (c.cibles["piedG"] as Vector3).lerp(_loc(Vector3(-0.34, 0.09, float(v.d.siege[2]) - 0.10)), k) + Vector3(0, sin(k * PI) * 0.05, 0); c.param["genou"] = lerpf(float(c.param.get("genou", 0.0)), 0.0, k)
func _visage(s: float, _dt: float) -> void:
	if c.os == null: return
	var os := c.os; var pl := 0.0 if not ouvert() else maxf(jeu.main.atmos.rain * 0.7, smoothstep(28.0, 70.0, s) * 0.45); os.tend = NAN; os.gueule = 0.0; os.souffle = 0.0
	if peur > 0.35: os.tend = 1.0 if imp < 0.12 and imp > -0.12 else 0.0; os.gueule = 0.30 * peur
	elif joie > 0.0: os.gueule = 0.24 + 0.12 * sin(t * 13.0); os.tend = 0.35
	elif colere > 0.0: os.gueule = 0.16 + 0.14 * absf(sin(t * 9.0)); os.tend = 0.38
	elif sonne > 0.3: os.tend = 0.55; os.gueule = 0.10
	elif triste > 0.5: os.tend = 0.5
	elif geste == "etire": os.gueule = 0.45 * sin(minf(tg / dg, 1.0) * PI); os.tend = sin(minf(tg / dg, 1.0) * PI)
	elif pl > 0.05: os.tend = clampf(pl, 0.1, 0.6)
	if froid > 0.35 and os.gueule < 0.05: os.gueule = 0.035 * absf(sin(t * 44.0)) * froid # il claque des dents
	os.ore = Vector3(-h.x * 0.10, -0.035 * peur - 0.02 * minf(colere, 1.0), 0.05 * peur + 0.04 * float(ouvert()) * smoothstep(10.0, 45.0, s) + 0.03 * minf(colere, 1.0)) # oreilles couchées par la peur, la colère ou le vent
