class_name Perso extends Node3D
## Personnage animé (Rato, passager) : maillage à squelette, poses mélangées, couleurs.
static var cache := {}
var sk: Skeleton3D
var J: PackedVector3Array
var par: PackedInt32Array
var mat: ShaderMaterial
var poils: Array[MeshInstance3D] = []
var parts: Array[MeshInstance3D] = []
var anim := "attente"
var ph := 0.0
var vit := 0.0 # vitesse au sol, m/s
var R: Array[Quaternion] = []
var T := Vector3.ZERO
var param := {} # réglages de la pose (vol, char)
var prises := {} # mainG, mainD : [axe de la commande vers le pouce, rayon, force de 0 à 1] ; la cible est alors le milieu de la commande
func tenir(k: String, q: Array, B := Basis.IDENTITY, O := Vector3.ZERO) -> void: ## q : [x, y, z, axe x, y, z, rayon] dans le repère du véhicule ; B et O : rotation de la commande autour d'un point
	cibles[k] = (O + B * (Vector3(q[0], q[1], q[2]) - O) - position) / scale.x; prises[k] = [(B * Vector3(q[3], q[4], q[5])).normalized(), float(q[6]) / scale.x, 1.0]
var cibles := {} # mainG, mainD, piedG, piedD : positions dans le repère du personnage
var regard := 0.0
var nom := ""
var tt := 0.0
var os: OsRato # os d'appoint de Rato : épaules, torsions, doigts, visage
var lod_ := 0
static func lire(n: String) -> Dictionary: ## {J, par, surf:[{nom, V, N, C, B, W, F}]}
	if cache.has(n): return cache[n]
	var b := Donnees.lire("res://assets/models/p_%s.vprs" % n); var nj := b.decode_u32(4); var o := 8; var d := {"J": PackedVector3Array(), "par": PackedInt32Array(), "surf": []}
	for i in nj: d.par.append(b.decode_s32(o)); d.J.append(Vector3(b.decode_float(o + 4), b.decode_float(o + 8), b.decode_float(o + 12))); o += 16
	var ns := b.decode_u32(o); o += 4; var im := b[3] == 0x55 # VPRU : personne réaliste, avec sa place dans l'image
	for s in ns:
		var q := {"nom": b.slice(o, o + 32).get_string_from_ascii()}; var nv := b.decode_u32(o + 32); var ni := b.decode_u32(o + 36); o += 40; q.V = b.slice(o, o + nv * 12); o += nv * 12; q.N = b.slice(o, o + nv * 12); o += nv * 12; q.C = b.slice(o, o + nv * 4); o += nv * 4; q.B = b.slice(o, o + nv * 4); o += nv * 4; q.W = b.slice(o, o + nv * 4); o += nv * 4; if im: q.U = b.slice(o, o + nv * 8); o += nv * 8
		q.F = b.slice(o, o + ni * 4); o += ni * 4; q.nv = nv; d.surf.append(q)
	cache[n] = d; return d
static func maille(q: Dictionary, peau: bool) -> ArrayMesh: ## peau : os du moteur ; sinon os dans CUSTOM0/1 pour la foule
	var a := []; a.resize(Mesh.ARRAY_MAX); var nv: int = q.nv; a[Mesh.ARRAY_VERTEX] = q.V.to_vector3_array(); var N: PackedVector3Array = q.N.to_vector3_array(); a[Mesh.ARRAY_NORMAL] = N; a[Mesh.ARRAY_INDEX] = q.F.to_int32_array(); a[Mesh.ARRAY_CUSTOM2] = q.C; if q.has("U"): a[Mesh.ARRAY_TEX_UV] = q.U.to_vector2_array()
	var fl := (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT)
	if peau:
		var B := PackedInt32Array(); B.resize(nv * 4); var W := PackedFloat32Array(); W.resize(nv * 4); var qb: PackedByteArray = q.B; var qw: PackedByteArray = q.W; for i in nv * 4: B[i] = qb[i]; W[i] = qw[i] / 255.0
		var ln := PackedByteArray(); ln.resize(nv * 4); for i in nv: var n := N[i]; var k := i * 4; ln[k] = int(n.x * 127.0 + 127.5); ln[k + 1] = int(n.y * 127.0 + 127.5); ln[k + 2] = int(n.z * 127.0 + 127.5)
		a[Mesh.ARRAY_BONES] = B; a[Mesh.ARRAY_WEIGHTS] = W; a[Mesh.ARRAY_CUSTOM1] = ln; a[Mesh.ARRAY_CUSTOM3] = q.V.to_float32_array(); fl |= (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) | (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT)
	else: a[Mesh.ARRAY_CUSTOM0] = q.B; a[Mesh.ARRAY_CUSTOM1] = q.W; fl |= (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, fl); return m
static var clairs := {}
static func habiller(m: ShaderMaterial, n: String, k := 0.0) -> void: ## photo d'une personne réaliste (tools/persos/gens_images.py) ; k : force du relief
	if clairs.is_empty(): clairs = JSON.parse_string(FileAccess.get_file_as_string("res://assets/gens/clairs.json"))
	m.set_shader_parameter("photo", Donnees.tex("res://assets/gens/%s.webp" % n)); m.set_shader_parameter("clair", clairs.get(n, 0.2)); if k > 0.0: m.set_shader_parameter("relief", load("res://assets/gens/%s_n.webp" % n)); m.set_shader_parameter("relief_k", k)
static func neuf(n: String, lod := 0, couches := 0) -> Perso:
	var p := Perso.new(); p.nom = n; var f := n + ("_%d" % lod if lod > 0 else ""); var d := lire(f); p.J = d.J.duplicate(); p.par = d.par.duplicate(); p.lod_ = lod; p.sk = Skeleton3D.new(); p.add_child(p.sk)
	for i in p.J.size(): p.sk.add_bone("o%d" % i); if p.par[i] >= 0: p.sk.set_bone_parent(i, p.par[i])
	for i in p.J.size(): var r := Transform3D(Basis.IDENTITY, p.J[i] - (p.J[p.par[i]] if p.par[i] >= 0 else Vector3.ZERO)); p.sk.set_bone_rest(i, r); p.sk.set_bone_pose_position(i, r.origin)
	p.mat = ShaderMaterial.new(); p.mat.shader = load("res://shaders/perso.gdshader"); var rat := 1.0 if n == "rato" else 0.0; p.mat.set_shader_parameter("rat", rat); var te := p.J[4] + (Vector3(0, 0.080, 0) if rat > 0.5 else Vector3(0, 0.098, -0.004)); p.mat.set_shader_parameter("tete", te); p.mat.set_shader_parameter("ech", 1.16 if rat > 0.5 else 1.0); var skin := p.sk.create_skin_from_rest_transforms()
	p.reel = d.surf[0].has("U"); if p.reel: p.mat.shader = load("res://shaders/gens_assis.gdshader"); habiller(p.mat, n)
	for q: Dictionary in d.surf:
		var ck: String = f + "/" + q.nom + "/m"; if not cache.has(ck): cache[ck] = maille(q, true)
		var mi := MeshInstance3D.new(); mi.mesh = cache[ck]; mi.material_override = p.mat; p.sk.add_child(mi); mi.skin = skin; mi.skeleton = NodePath(".."); mi.layers = 1 | (1 << 9); mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; mi.custom_aabb = AABB(Vector3(-1.2, -0.6, -1.4), Vector3(2.4, 2.8, 2.8)); p.parts.append(mi)
		if q.nom == "poil": for c in couches: var m2 := ShaderMaterial.new(); m2.shader = load("res://shaders/poil.gdshader"); m2.set_shader_parameter("couche", (c + 1.0) / couches); m2.set_shader_parameter("tete", te); m2.set_shader_parameter("rat", 1.0); m2.set_shader_parameter("ech", 1.16); var mp := MeshInstance3D.new(); mp.mesh = cache[ck]; mp.material_override = m2; p.sk.add_child(mp); mp.skin = skin; mp.skeleton = NodePath(".."); mp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mp.custom_aabb = mi.custom_aabb; mp.layers = mi.layers; p.poils.append(mp)
	if rat > 0.5: p.os = OsRato.new(p); p.J.resize(23); p.par.resize(23); p.habits({}) # les poses ne connaissent que les 23 os principaux
	p.fourrure = mini(couches, 9) if rat > 0.5 else 0; p.couleurs({}); p.R.resize(p.J.size()); p.R.fill(Quaternion.IDENTITY); return p
const BASE := {0: Color(0.50, 0.33, 0.25), 1: Color(0.040, 0.052, 0.066), 2: Color(0.055, 0.075, 0.12), 3: Color(0.55, 0.55, 0.56), 4: Color(0.6, 0.6, 0.6), 5: Color(0.05, 0.03, 0.02), 6: Color(0.055, 0.026, 0.010), 7: Color(0.155, 0.125, 0.105), 8: Color(0.52, 0.27, 0.25), 9: Color(0.7, 0.7, 0.7), 10: Color(0.018, 0.019, 0.021), 11: Color(0.7, 0.6, 0.4), 12: Color(0.4, 0.4, 0.4), 13: Color(0.03, 0.03, 0.032), 14: Color(0.02, 0.02, 0.02), 15: Color(0.62, 0.62, 0.62)}
const RATO := {0: Color(0.50, 0.255, 0.225), 3: Color(0.36, 0.36, 0.35), 5: Color(0.030, 0.020, 0.018), 6: Color(0.020, 0.009, 0.005), 8: Color(0.47, 0.25, 0.225), 13: Color(0.58, 0.57, 0.54)} # mains roses, paupières sombres, lacets et cordons clairs
var col := {}
var reel := false # personne réaliste (photo), sinon corps peint par le shader
func couleurs(c: Dictionary) -> void: ## {matière: Color}
	col = BASE.duplicate(); if os: col.merge(RATO, true)
	col.merge(c, true); var v := PackedVector3Array(); for i in 16: var q: Color = col[i]; v.append(Vector3(q.r, q.g, q.b))
	if reel: mat.set_shader_parameter("teinter", 1.0 if c.has(1) else 0.0)
	mat.set_shader_parameter("teintes", v); for m in poils: (m.material_override as ShaderMaterial).set_shader_parameter("teintes", v)
var plus := {}; var plus_t := Vector3.ZERO; var vif := 12.0; var lache := {"mainG": 0.0, "mainD": 0.0} # ajouts d'auvolant.gd : {os: rotation}, décalage des hanches ; vitesse de réponse
func maj(dt: float) -> void: ## une image d'animation
	tt += dt; var pas := 1.45 if anim == "marche" else (2.7 if anim == "course" else 0.0)
	if pas > 0.0: ph += dt * vit / pas * TAU
	else: ph += dt * ({"attente": 1.5, "nage": 4.0}.get(anim, 1.6) as float)
	var P := Pose.calc(J, anim, ph, param.merged({"t": sin(tt * 2.0), "tt": tt})); var Q: Array[Quaternion] = P[0]; var t: Vector3 = P[1]; var w := 1.0 - exp(-dt * vif) if dt < 0.5 else 1.0
	if J.size() > 17: # queue : ondule et traîne
		var qu: String = queue if queue != "" else {"volant": "pedales" if cibles.has("piedG") else "genoux", "assis": "genoux", "banc": "genoux", "moto": "levee"}.get(anim, "")
		if qu != "": _queue_tenue(Q, qu)
		else: for i in 6: Q[17 + i] = Quaternion.from_euler(Vector3(0.10 * sin(tt * 1.7 - i * 0.7) - 0.06 * minf(vit, 7.0) * (0.5 if i < 2 else -0.08), 0.16 * sin(tt * 1.3 - i * 0.8) + 0.10 * sin(ph - i * 0.6) * minf(vit * 0.3, 1.0), 0.0))
	if regard != 0.0: Q[3] = Quaternion(Vector3.UP, regard * 0.4) * Q[3]; Q[4] = Quaternion(Vector3.UP, regard * 0.6) * Q[4]
	for k: int in plus: Q[k] = (plus[k] as Quaternion) * Q[k]
	t += plus_t
	if os: _atteindre(Q, t)
	for k: String in cibles:
		var o: int = {"mainG": 5, "mainD": 8, "piedG": 11, "piedD": 14}[k]; var gauche := k.ends_with("G"); var ci: Vector3 = cibles[k]
		if os and o < 11: ci = _paume(ci, _epaule(Q, t, o), gauche); Q[o + 2] = Quaternion(Vector3.UP, (-1.0 if gauche else 1.0) * (1.30 if anim == "moto" else (0.8 if anim == "char" else 0.25))) # c'est la paume qui tient, pas le poignet
		Pose.ik(J, par, Q, t, o, ci, _pole(gauche) if o < 11 else Vector3((-0.12 if gauche else 0.12) + float(param.get("genou", 0.0)) * (0.75 if (float(param.get("genou", 0.0)) > 0.0) != gauche else 0.10), 0.6, -1.0), null)
		if os and o < 11:
			var pr: Array = prises.get(k, []); var g := 0 if gauche else 1; var pw: float = pr[2] if pr.size() > 2 else 0.0; os.tient[g] = [pr[1], pw] if pw > 0.0 else [0.02, 0.0]
			if pw > 0.0: # la main s'aligne sur ce qu'elle tient
				var m := _tenue(_epaule(Q, t, o), o, cibles[k], pr, gauche); var lib := Q[o + 2]; Pose.ik(J, par, Q, t, o, ci.lerp(m[0], pw), _pole(gauche), null); Q[o + 2] = lib.slerp(((Q[0] * Q[1] * Q[2] * Q[o] * Q[o + 1]).inverse() * (m[1] as Quaternion)).normalized(), pw)
	for i in J.size(): R[i] = R[i].slerp(Q[i], w); sk.set_bone_pose_rotation(i, R[i])
	T = T.lerp(t, w); sk.set_bone_pose_position(0, J[0] + T)
	if os: os.maj(dt)
var coudes := 0.55 # écartement des coudes : plus petit dans un baquet étroit
func _pole(gauche: bool) -> Vector3: return Vector3(-coudes if gauche else coudes, -0.8, 0.25)
var av_: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO] # sens de chaque avant-bras à l'image d'avant : le calcul repart de là et reste court
func _tenue(ep: Vector3, o: int, p: Vector3, pr: Array, gauche: bool, tours := 2) -> Array: ## place du poignet et orientation de la main pour que la paume touche la commande et que les doigts l'entourent
	var s := -1.0 if gauche else 1.0; var l1 := J[o].distance_to(J[o + 1]); var l2 := J[o + 1].distance_to(J[o + 2]); var g := 0 if gauche else 1; var u := av_[g]; var W := p; var B := Basis.IDENTITY; var po := _pole(gauche)
	if u == Vector3.ZERO: u = (p - ep).normalized(); tours = 4
	for n in tours: # la main prolonge l'avant-bras, qui dépend lui-même de la main
		var a: Vector3 = pr[0]; var k := a.dot(u); if absf(k) > 0.55: a = (a - u * (k - signf(k) * 0.55)).normalized() # un poignet ne se casse pas plus
		var h: Vector3 = u if pr.size() < 4 else u + pr[3]; var f := (h - a * h.dot(a)).normalized(); var x := a.cross(f) * -1.0; B = Basis(x, -f, -a); W = p - B * Vector3(-s * (0.016 + float(pr[1])), -0.070, 0.0)
		var d := W - ep; var L := clampf(d.length(), 0.08, l1 + l2 - 0.002); d = d.normalized(); var c := (L * L + l1 * l1 - l2 * l2) / (2.0 * L); u = (ep + d * L - (ep + d * c + (po - d * po.dot(d)).normalized() * sqrt(maxf(l1 * l1 - c * c, 0.0)))).normalized()
	av_[g] = u; return [W, B.get_rotation_quaternion()]
func _epaule(Q: Array[Quaternion], t: Vector3, o: int) -> Vector3: return J[0] + t + Q[0] * (J[1] - J[0] + Q[1] * (J[2] - J[1] + Q[2] * (J[o] - J[2])))
func _paume(c: Vector3, ep: Vector3, gauche: bool) -> Vector3: return c - (c - ep).normalized() * 0.058 + (Vector3((-0.030 if gauche else 0.030), 0.0, 0.0) if anim == "volant" else Vector3.ZERO)
func _atteindre(Q: Array[Quaternion], t: Vector3) -> void: ## commandes trop loin : le dos se penche jusqu'à ce que les mains y arrivent
	var lb := J[5].distance_to(J[6]) + J[6].distance_to(J[7]) - 0.022; var pl := 0.0
	for n in 5:
		var m := 0.0
		for o in [5, 8]:
			var k := "mainG" if o == 5 else "mainD"
			if cibles.has(k): var ep := _epaule(Q, t, o); var tn: bool = prises.has(k) and prises[k][2] > 0.5; m = maxf(m, (_tenue(ep, o, cibles[k], prises[k], o == 5, 1)[0] as Vector3).distance_to(ep) - lb + 0.012 if tn else _paume(cibles[k], ep, o == 5).distance_to(ep) - lb - float(lache[k]) * 0.8)
		if m <= 0.001 or pl > 0.88: break
		var a := minf(m * 2.6, 0.9 - pl); pl += a; Q[1] = Q[1] * Quaternion(Vector3.RIGHT, -a * 0.6); Q[2] = Q[2] * Quaternion(Vector3.RIGHT, -a * 0.4)
	Q[3] = Q[3] * Quaternion(Vector3.RIGHT, pl * 0.45); Q[4] = Q[4] * Quaternion(Vector3.RIGHT, pl * 0.5)
var queue := "" # position imposée de la queue ; "" : selon l'animation
const QUEUE := { # direction de chaque segment, dans le repère du personnage : rien ne traverse le siège ni la machine
	"genoux": [Vector3(0.16, 0.03, 0.04), Vector3(0.045, 0.055, -0.19), Vector3(-0.145, -0.02, -0.135), Vector3(-0.195, -0.01, -0.04), Vector3(0.035, -0.025, -0.17), Vector3(0.27, -0.06, 0.08)], # enroulée autour de la hanche, posée sur les cuisses
	"pedales": [Vector3(0.157, 0.062, 0.04), Vector3(0.05, 0.090, -0.17), Vector3(-0.15, 0.0, -0.125), Vector3(-0.195, 0.0, -0.04), Vector3(0.035, 0.015, -0.17), Vector3(0.27, -0.01, 0.06)], # la même, plus haute : les cuisses montent quand les pieds sont sur les pédales
	"levee": [Vector3(0, 0.84, 0.54), Vector3(0, 0.66, 0.75), Vector3(0, 0.40, 0.92), Vector3(0, 0.14, 0.99), Vector3(0, -0.08, 1.0), Vector3(0, -0.12, 1.0)], # au-dessus de la selle, flotte derrière
	"basse": [Vector3(0, -1.0, 0.02), Vector3(0, -1.0, -0.06), Vector3(0, -1.0, 0.0), Vector3(0, -0.72, 0.62), Vector3(0, 0.05, 1.0), Vector3(0, 0.35, 0.9)]} # sous le réacteur dorsal, loin des tuyères
func _queue_tenue(Q: Array[Quaternion], n: String) -> void:
	var G := Q[0]; var D: Array = QUEUE[n]; var vi := 0.02 if n in ["genoux", "pedales"] else 0.09; var la := float(param.get("lat", 0.0))
	for i in 6:
		var u := (J[18 + i] - J[17 + i]).normalized() if i < 5 else Vector3(0, 0.42, 0.90).normalized(); var d: Vector3 = (D[i] as Vector3).normalized()
		d = (d + Vector3(sin(tt * 1.6 - i * 0.8) * vi + (0.0 if n in ["genoux", "pedales"] else -la * 0.10 * i), cos(tt * 2.1 - i * 0.9) * vi * 0.5, 0.0) * minf(i * 0.4, 1.0)).normalized(); var r := Quaternion(G * u, d) * G; Q[17 + i] = (G.inverse() * r).normalized(); G = r
func poser(Q: Array[Quaternion], t: Vector3) -> void: ## pose toute faite, sans lissage (allure.gd)
	for i in J.size(): R[i] = Q[i]; sk.set_bone_pose_rotation(i, Q[i])
	T = t; sk.set_bone_pose_position(0, J[0] + t)
	if os: os.maj(get_process_delta_time())
func oreilles(o: Vector3) -> void: if os: os.ore = o ## déplacement du bout des oreilles
var accs := {}
func accessoire(k: String, n: String) -> void: ## k : tete, yeux ; n : nom ou ""
	if accs.has(k): accs[k].queue_free(); parts.erase(accs[k]); accs.erase(k)
	if n == "": return
	_mettre(k, "acc_" + n)
func _mettre(k: String, f: String) -> void: ## accroche une pièce au squelette
	var ck := "piece/" + f; if not cache.has(ck): cache[ck] = maille(lire(f).surf[0], true)
	var mi := MeshInstance3D.new(); mi.mesh = cache[ck]; mi.material_override = mat; sk.add_child(mi); mi.skin = parts[0].skin; mi.skeleton = NodePath(".."); mi.layers = 1 | (1 << 9); mi.custom_aabb = parts[0].custom_aabb; accs[k] = mi; parts.append(mi)
const TENUE := {"haut": "hab_sweat", "bas": "hab_jean", "pieds": "hab_baskets"}
var fourrure := 0 # couches de poil sur les bras et les jambes nus
var mis := {} # {emplacement : fichier}
func habits(h: Dictionary) -> void: ## vêtements de Rato, séparés du corps (fiches : garderobe.gd) ; ne refait que ce qui change
	var t := TENUE.duplicate(); t.merge(h, true)
	for k: String in t:
		if mis.get(k, "") == t[k]: continue
		mis[k] = t[k]; if accs.has(k): accs[k].queue_free(); parts.erase(accs[k]); accs.erase(k)
		for m: MeshInstance3D in poils.filter(func(x: MeshInstance3D) -> bool: return x.get_meta("de", "") == k): poils.erase(m); m.queue_free()
		if t[k] == "": continue
		_mettre(k, t[k] + ("_%d" % lod_ if lod_ > 0 else "")); if not k.begins_with("peau"): continue
		for c in fourrure: # même fourrure que la tête, avec moins de couches
			var m2 := ShaderMaterial.new(); m2.shader = load("res://shaders/poil.gdshader"); m2.set_shader_parameter("couche", (c + 1.0) / fourrure); m2.set_shader_parameter("rat", 1.0); m2.set_shader_parameter("ech", 1.16); m2.set_shader_parameter("tete", mat.get_shader_parameter("tete")); m2.set_shader_parameter("teintes", mat.get_shader_parameter("teintes"))
			var mp := MeshInstance3D.new(); mp.mesh = accs[k].mesh; mp.material_override = m2; sk.add_child(mp); mp.skin = parts[0].skin; mp.skeleton = NodePath(".."); mp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mp.custom_aabb = parts[0].custom_aabb; mp.layers = accs[k].layers; mp.visible = poils[0].visible if not poils.is_empty() else true; mp.set_meta("de", k); poils.append(mp)
func coupe(y: float) -> void: ## le pantalon et le poil s'arrêtent à cette hauteur : ils rentrent dans la botte
	mat.set_shader_parameter("coupe", y); for m in poils: (m.material_override as ShaderMaterial).set_shader_parameter("coupe", y)
func couches_visibles(v: bool) -> void: for m in poils: m.visible = v
