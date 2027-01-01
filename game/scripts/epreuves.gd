class_name Epreuves extends Services
## Les huit grandes salles : forger en rythme, curling, énigmes, thé, constellations, tir à l'arc, gobelets, cloches. Chaque épreuve a trois rangs (bronze, argent, or) ; les huit rangs d'or donnent le titre de maître de Vaste.
const DEF := { # titre, consigne, bouton pendant le jeu, paliers (bronze, argent, or), prix joué
	"forge": ["La Grande Forge", "Frappe quand l'anneau se referme sur le fer", "Frapper", [45, 70, 88]],
	"curling": ["Curling", "Vise, dose, puis balaie pour faire glisser la pierre plus loin", "Lancer", [5, 10, 15]],
	"enigme": ["Les énigmes du bibliothécaire", "Cinq questions, vingt secondes chacune", "", [2, 4, 5]],
	"the": ["Le service du thé", "Garde appuyé pour verser, relâche avant le trait d'or", "Verser", [45, 70, 88]],
	"etoiles": ["Relier les étoiles", "Retiens le dessin, puis touche les étoiles dans l'ordre", "Choisir", [40, 70, 95]],
	"tir": ["Tir à l'arc", "Compense le vent, puis lâche la flèche", "Tirer", [20, 35, 48]],
	"gobelets": ["Les trois gobelets", "Ne quitte pas la perle des yeux", "Choisir", [2, 4, 5]],
	"cloches": ["La mélodie des cloches", "Écoute, puis rejoue la mélodie", "Sonner", [4, 6, 8]]}
const RANG := ["", "Bronze", "Argent", "Or"]
const COUL := [Color(1, 1, 1), Color(0.86, 0.56, 0.34), Color(0.80, 0.84, 0.90), Color(1.0, 0.80, 0.34)]
const QUESTIONS := [ # question, bonne réponse, trois autres
	["Plus je sèche, plus je suis mouillée. Qui suis-je ?", "La serviette", "La pluie", "L'éponge neuve", "La rivière"],
	["Je grandis sans être vivant, l'eau me tue. Qui suis-je ?", "Le feu", "Le sel", "La neige", "Le vent"],
	["J'ai des villes sans maisons et des fleuves sans eau. Qui suis-je ?", "La carte", "Le désert", "Le rêve", "Le miroir"],
	["Plus on m'enlève, plus je deviens grand. Qui suis-je ?", "Le trou", "La montagne", "Le silence", "L'arbre"],
	["Je parle toutes les langues sans jamais avoir appris. Qui suis-je ?", "L'écho", "Le livre", "Le roi", "Le perroquet"],
	["On me brise dès qu'on me nomme. Qui suis-je ?", "Le silence", "La glace", "Le secret", "La promesse"],
	["Je fais le tour de la maison sans jamais bouger. Qui suis-je ?", "Le mur", "Le chat", "Le vent", "L'ombre"],
	["Je monte et je descends sans faire un pas. Qui suis-je ?", "L'escalier", "Le soleil", "La marée", "L'oiseau"],
	["J'ai des dents et je ne mords pas. Qui suis-je ?", "Le peigne", "Le loup", "La neige", "La clé perdue"],
	["Le jour je me cache, la nuit je me montre, et je ne brûle personne. Qui suis-je ?", "L'étoile", "Le hibou", "La bougie", "Le volcan"],
	["Je suis devant toi et tu ne me verras jamais. Qui suis-je ?", "L'avenir", "Le vent", "Le brouillard", "Le nez"],
	["Deux sœurs : l'une engendre l'autre, et l'autre engendre la première. Qui sont-elles ?", "Le jour et la nuit", "La mer et la pluie", "La poule et l'œuf", "La flamme et la fumée"],
	["Quel métal les fondeurs de Roc-Ardent posent-ils sur leurs cheminées ?", "Le cuivre", "L'or", "L'étain", "Le plomb"],
	["Combien de portiques l'allée du Val des Pétales promet-elle ?", "Cent", "Dix", "Mille", "Sept"],
	["Combien de pétales de marbre compte le Palais du Lotus ?", "Vingt-sept", "Douze", "Cinq", "Quarante"],
	["Quel est l'autre nom du garage de Rato ?", "Hélios", "Sélène", "Émeline", "Nacre"]]
const CIEL := [ # nom, étoiles dans l'ordre du tracé
	["La Voile", [Vector2(0.38, 0.72), Vector2(0.50, 0.22), Vector2(0.64, 0.64), Vector2(0.50, 0.70)]],
	["La Clé", [Vector2(0.30, 0.40), Vector2(0.38, 0.28), Vector2(0.45, 0.42), Vector2(0.58, 0.47), Vector2(0.70, 0.53)]],
	["La Couronne", [Vector2(0.30, 0.66), Vector2(0.27, 0.34), Vector2(0.42, 0.50), Vector2(0.52, 0.24), Vector2(0.61, 0.50), Vector2(0.75, 0.36)]],
	["Le Dauphin", [Vector2(0.24, 0.60), Vector2(0.36, 0.40), Vector2(0.48, 0.30), Vector2(0.62, 0.36), Vector2(0.72, 0.52), Vector2(0.78, 0.70), Vector2(0.68, 0.72)]]]
var M := Vector3.ZERO # le centre du jeu, dans le monde
var rac: Node3D # objets ajoutés pour l'épreuve
var ob3 := {} # objets nommés
var sc := 0.0; var no := 0; var ph := ""; var tp := 0.0; var der_t := -9.0; var tenu := false
var va2 := {} # valeurs de l'épreuve en cours
var rep: HFlowContainer
func commencer(q: Dictionary) -> void:
	if actif(): return
	if not DEF.has(q.genre): super(q); return
	_debut(q); jeu.joueur.visible = false; M = Interieur.O + Jeu.v3(q.m); rac = Node3D.new(); rac.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; inter.add_child(rac); ob3 = {}; va2 = {}; ph = ""; tenu = false
	var d: Array = DEF[q.genre]; f1 = 52.0
	match q.genre:
		"forge": X1 = _vers(M + Vector3(-0.75, 1.72, 1.35), M + Vector3(0.05, 0.98, 0))
		"curling": X1 = _vers(M + Vector3(0, 2.0, 3.6), M + Vector3(0, -0.5, -4))
		"enigme": X1 = _vers(M + Vector3(0, 1.75, 1.5), M + Vector3(0, 1.25, -0.4)); f1 = 58.0
		"the": X1 = _vers(M + Vector3(-0.12, 0.92, 0.86), M + Vector3(0.05, 0.55, 0)); f1 = 46.0
		"etoiles": X1 = _vers(M + Vector3(0, 1.6, 0), M + Vector3(0, 9.0, -7.0)); f1 = 62.0
		"tir": X1 = _vers(M + Vector3(0, 1.62, 0), M + Vector3(0, 1.5, -20)); f1 = 13.0
		"gobelets": X1 = _vers(M + Vector3(0, 1.50, 1.22), M + Vector3(0, 0.84, -0.12)); f1 = 46.0
		"cloches": X1 = _vers(M + Vector3(0, 1.7, 4.6), M + Vector3(0, 2.0, 0)); f1 = 58.0
	_decor(q.genre); _panneau(d[0], [], [], "Commencer"); b_jouer.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS; _dire(d[0], d[1] + _record(q.genre))
	cartes = Control.new(); cartes.set_anchors_preset(Control.PRESET_FULL_RECT); cartes.mouse_filter = Control.MOUSE_FILTER_IGNORE; cartes.draw.connect(_dessin); add_child(cartes); move_child(cartes, 0)
func finir() -> void:
	if actif() and DEF.has(a.genre) and a.genre == "cloches": for m: Array in inter.mob: (m[0] as Node3D).rotation.x = 0.0
	if is_instance_valid(rac): rac.queue_free()
	rep = null; super()
static func niveau(g: String) -> int: return int((Sauve.d.get("epreuves", {}) as Dictionary).get(g, 0))
static func ors() -> int:
	var n := 0
	for g: String in DEF: if niveau(g) == 3: n += 1
	return n
func _record(g: String) -> String: return "" if niveau(g) == 0 else " · Ton rang : %s" % RANG[niveau(g)]
# ---------- objets
func _objet(m: Mesh, p: Vector3, c: Color, o := {}) -> MeshInstance3D:
	var x := MeshInstance3D.new(); x.mesh = m; var ma := StandardMaterial3D.new(); ma.albedo_color = c; ma.roughness = o.get("ro", 0.5); ma.metallic = o.get("me", 0.0)
	if o.has("em"): ma.emission_enabled = true; ma.emission = o.em; ma.emission_energy_multiplier = o.get("ee", 1.0)
	if c.a < 1.0: ma.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; ma.cull_mode = BaseMaterial3D.CULL_DISABLED
	x.material_override = ma; x.layers = 1 | (1 << 9); x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; (o.get("dans", rac) as Node3D).add_child(x); x.position = p if o.has("dans") else p + M - Interieur.O; return x
static func cyl(r0: float, r1: float, h: float, n := 28) -> CylinderMesh: var m := CylinderMesh.new(); m.bottom_radius = r0; m.top_radius = r1; m.height = h; m.radial_segments = n; m.rings = 1; return m
static func cube(x: float, y: float, z: float) -> BoxMesh: var m := BoxMesh.new(); m.size = Vector3(x, y, z); return m
static func boule(r: float, k := 1.0) -> SphereMesh: var m := SphereMesh.new(); m.radius = r; m.height = r * 2.0 * k; m.radial_segments = 24; m.rings = 12; return m
static func anneau(r: float, e: float) -> TorusMesh: var m := TorusMesh.new(); m.inner_radius = r - e; m.outer_radius = r + e; m.rings = 36; m.ring_segments = 8; return m
func _noeud(p: Vector3) -> Node3D: var n := Node3D.new(); rac.add_child(n); n.position = p + M - Interieur.O; return n
func _decor(g: String) -> void:
	match g:
		"forge":
			ob3.fer = _objet(cube(0.46, 0.035, 0.085), Vector3(0, 0.905, 0), Color(0.25, 0.12, 0.08), {"em": Color(1.0, 0.34, 0.06), "ee": 3.0})
			var h := _noeud(Vector3(0.70, 0.99, 0)); ob3.marteau = h; var ma := _objet(cyl(0.018, 0.022, 0.62, 12), Vector3(-0.29, 0, 0), Color(0.42, 0.26, 0.15), {"dans": h}); ma.rotation.z = PI * 0.5
			_objet(cube(0.085, 0.15, 0.085), Vector3(-0.60, 0, 0), Color(0.34, 0.34, 0.37), {"dans": h, "me": 0.8, "ro": 0.35}); h.rotation.z = -0.9
			var s := CPUParticles3D.new(); s.amount = 40; s.one_shot = true; s.emitting = false; s.explosiveness = 1.0; s.lifetime = 0.7; s.direction = Vector3.UP; s.spread = 75.0; s.initial_velocity_min = 1.4; s.initial_velocity_max = 4.2; s.gravity = Vector3(0, -7, 0); var bo := boule(0.007); bo.radial_segments = 6; bo.rings = 3; var me := StandardMaterial3D.new(); me.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; me.albedo_color = Color(1.0, 0.72, 0.3); bo.material = me; s.mesh = bo; rac.add_child(s); s.position = M - Interieur.O + Vector3(0, 0.94, 0); ob3.feu = s
		"curling":
			ob3.pierres = []; ob3.fleche = _objet(cube(0.035, 0.004, 5.0), Vector3(0, 0.035, 0), Color(0.95, 0.75, 0.25), {"em": Color(0.9, 0.6, 0.15)}); (ob3.fleche as Node3D).visible = false
		"the":
			_objet(cyl(0.052, 0.082, 0.13), Vector3(0, 0.445, 0), Color(0.92, 0.97, 1.0, 0.20), {"ro": 0.03}); _objet(cyl(0.10, 0.11, 0.012), Vector3(0, 0.374, 0), Color(0.23, 0.13, 0.09), {"ro": 0.3})
			ob3.eau = _objet(cyl(0.05, 0.05, 1.0), Vector3(0, 0.39, 0), Color(0.80, 0.48, 0.12, 0.92), {"ro": 0.05}); (ob3.eau as Node3D).scale = Vector3(1, 0.003, 1); ob3.trait = _objet(anneau(0.074, 0.0022), Vector3(0, 0.45, 0), Color(1.0, 0.78, 0.32), {"em": Color(1.0, 0.7, 0.2)})
			var h := _noeud(Vector3(0.245, 0.66, 0)); ob3.theiere = h; var ter := Color(0.10, 0.085, 0.085); var o := {"dans": h, "ro": 0.55, "me": 0.3}; _objet(boule(0.095, 0.78), Vector3.ZERO, ter, o); _objet(cyl(0.05, 0.045, 0.014), Vector3(0, 0.074, 0), ter, o); _objet(boule(0.013), Vector3(0, 0.09, 0), Color(0.75, 0.55, 0.3), o)
			var b := _objet(cyl(0.022, 0.011, 0.13, 14), Vector3(-0.115, 0.030, 0), ter, o); b.rotation.z = 1.0; var an := _objet(anneau(0.082, 0.006), Vector3(0, 0.085, 0), Color(0.45, 0.32, 0.2), o); an.rotation.x = PI * 0.5
			ob3.filet = _objet(cyl(0.0045, 0.0045, 1.0, 8), Vector3.ZERO, Color(0.80, 0.50, 0.14, 0.85), {"ro": 0.05}); (ob3.filet as Node3D).visible = false
		"tir": ob3.fleches = []
		"gobelets":
			ob3.g = []
			for i in 3:
				var n := _noeud(Vector3((i - 1) * 0.27, 0.77, 0)); ob3.g.append(n); _objet(cyl(0.078, 0.055, 0.15), Vector3(0, 0.077, 0), Color(0.62, 0.36, 0.20), {"dans": n, "me": 0.85, "ro": 0.32})
				for y: float in [0.012, 0.128]: _objet(anneau(0.079 if y < 0.05 else 0.060, 0.004), Vector3(0, y, 0), Color(0.86, 0.60, 0.34), {"dans": n, "me": 0.9, "ro": 0.25})
			ob3.perle = _objet(boule(0.027), Vector3(0, 0.797, 0), Color(0.96, 0.93, 0.90), {"ro": 0.08, "em": Color(0.25, 0.23, 0.22)})
		"cloches":
			ob3.c = []
			for i in 5: for m: Array in inter.mob: if m[4].piece == "cloche%d" % i: ob3.c.append(m[0])
# ---------- déroulé commun
func _jouer() -> void:
	if not DEF.has(a.get("genre", "")): super(); return
	if etat == "attente": _debuter()
	elif etat == "joue": _coup(Vector2(-1, -1))
func _debuter() -> void:
	if Time.get_ticks_msec() * 0.001 - der_t < 0.25: return
	der_t = Time.get_ticks_msec() * 0.001; etat = "joue"; sc = 0.0; no = 0; tp = 0.0; va2 = {"k": 0}; b_jouer.text = DEF[a.genre][2]; b_jouer.visible = DEF[a.genre][2] != ""; Sons.clic(); kx = 1.0
	match a.genre:
		"forge": ph = "anneau"; va2.d = 1.7; tp = -0.6
		"curling": for s: Dictionary in ob3.pierres: (s.n as Node3D).queue_free()
	match a.genre:
		"curling": ob3.pierres = []; _pierre()
		"enigme": va2.L = range(QUESTIONS.size()); (va2.L as Array).shuffle(); _question()
		"the": _tasse()
		"etoiles": va2.err = 0; _constellation()
		"tir": for n: Node3D in ob3.fleches: n.queue_free()
		"gobelets": _manche()
		"cloches": va2.S = []; _ajouter(); _ajouter(); _ajouter()
	if a.genre == "tir": ob3.fleches = []; _fleche()
func _bilan(txt: String) -> void: ## fin d'une épreuve : rang, gain, et titre si les huit sont en or
	etat = "attente"; ph = ""; der_t = Time.get_ticks_msec() * 0.001; b_jouer.text = "Rejouer"; b_jouer.visible = true; b_jouer.disabled = false; var S: Array = DEF[a.genre][3]; var r := 0
	for i in 3: if sc >= float(S[i]): r = i + 1
	var av := niveau(a.genre); var g := [10, 40, 80, 120][r] as int
	if r > av:
		for i in range(av + 1, r + 1): g += [0, 200, 500, 1200][i]
		if not Sauve.d.has("epreuves"): Sauve.d["epreuves"] = {}
		Sauve.d.epreuves[a.genre] = r; Sauve.note()
	Sauve.gagner(g); Sons.son("ovation" if r == 3 else "credit" if r > 0 else "refus", 0.6)
	_dire("%s%s · + %s crédits" % [txt, " · Rang %s%s" % [RANG[r], " (nouveau)" if r > av else ""] if r > 0 else "", UI.nombre(g)], "Rang d'or dans %d salles sur %d" % [ors(), DEF.size()] if r == 3 else "Il faut %d pour le rang %s" % [int(S[r]), RANG[r + 1]], COUL[r])
	if ors() == DEF.size() and not Sauve.d.get("maitre", false): Sauve.d["maitre"] = true; Sauve.gagner(25000); jeu.hud.annonce("Maître de Vaste", "Les huit salles en or · + 25 000 crédits", "etoile", UI.OR)
func maj(dt: float) -> void:
	super(dt)
	if not actif() or not DEF.has(a.genre): return
	if etat == "joue":
		tp += dt; var ap: bool = tenu or Input.is_action_pressed("action") or is_instance_valid(b_jouer) and b_jouer.button_pressed
		match a.genre:
			"forge": _forge(dt)
			"curling": _curling(dt, ap)
			"enigme": if ph == "question" and tp > 20.0: _repondre(-1)
			"the": _the(dt, ap)
			"etoiles": _etoiles()
			"tir": _tir(dt)
			"gobelets": _gobelets(dt)
			"cloches": _cloches()
	if a.genre == "cloches": for i in (ob3.c as Array).size(): var u := t - float(va2.get("s%d" % i, -9.0)); (ob3.c[i] as Node3D).rotation.x = 0.30 * exp(-u * 1.5) * sin(u * 5.2) if u < 5.0 else 0.0
	if a.genre == "forge": var h: Node3D = ob3.marteau; h.rotation.z = lerpf(h.rotation.z, -0.9, 1.0 - exp(-dt * 5.0))
	if is_instance_valid(cartes): cartes.queue_redraw()
func _unhandled_input(e: InputEvent) -> void:
	if not DEF.has(a.get("genre", "")): super(e); return
	if e is InputEventMouseMotion and etat == "joue" and a.genre == "tir" and e.button_mask & 1: _glisse_vise(e.relative)
	if e is InputEventScreenDrag and etat == "joue" and a.genre == "tir": _glisse_vise(e.relative)
	var p: bool = e is InputEventScreenTouch or e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT
	if not p: return
	tenu = e.pressed and etat == "joue"
	if e.pressed and etat == "joue" and a.genre != "tir": _coup(e.position)
func _glisse_vise(r: Vector2) -> void: va2.vise += Vector2(r.x, -r.y) * 0.0022
func _coup(p: Vector2) -> void: ## un appui : bouton, touche (p négatif) ou doigt sur l'écran
	var n := Time.get_ticks_msec() * 0.001
	if n - der_t < 0.07: return
	der_t = n
	match a.genre:
		"forge": _frappe()
		"curling": _pousse()
		"etoiles": if ph == "trace": _etoile(p)
		"tir": if ph == "vise": _lache()
		"gobelets": if ph == "choix": _soulever(p)
		"cloches": if ph == "joue": _sonner(p)
func _ecran3(p: Vector3) -> Vector2: return jeu.cam.unproject_position(p)
func _choisi(p: Vector2, P: Array, rmax: float) -> int: ## au doigt : le plus proche ; à la touche : celui qui est désigné
	if p.x < 0.0: return int(va2.k)
	var b := -1; var d := rmax
	for i in P.size(): var l := (P[i] as Vector2).distance_to(p); if l < d: d = l; b = i
	return b
func _touches(n: int) -> void:
	if Input.is_action_just_pressed("gauche"): va2.k = posmod(int(va2.k) - 1, n); Sons.son("clic", 0.3, 1.3)
	if Input.is_action_just_pressed("droite"): va2.k = posmod(int(va2.k) + 1, n); Sons.son("clic", 0.3, 1.3)
# ---------- forge
func _forge(_dt: float) -> void:
	var fer: MeshInstance3D = ob3.fer; (fer.material_override as StandardMaterial3D).emission_energy_multiplier = 3.0 - 1.6 * no / 12.0 + 0.3 * sin(t * 7.0)
	if tp > float(va2.d) + 0.24: _note(0, "Trop tard")
func _frappe() -> void:
	if ph != "anneau" or tp < 0.15: return
	var e := absf(tp - float(va2.d)); (ob3.marteau as Node3D).rotation.z = 0.0; Sons.son("heurt1", 0.7, randf_range(1.5, 1.7)); (ob3.feu as CPUParticles3D).restart()
	if e < 0.065: _note(100, "Parfait")
	elif e < 0.14: _note(65, "Bien")
	elif e < 0.24: _note(25, "Un peu faible")
	else: _note(0, "Trop tôt")
func _note(p: int, s: String) -> void:
	sc += p / 12.0; no += 1; var f: Node3D = ob3.fer; f.scale = Vector3(1.0 + no * 0.035, 1.0 - no * 0.02, 1.0 - no * 0.012); _dire(s, "Coup %d sur 12 · %d points" % [no, int(sc)], UI.VERT if p > 50 else UI.BLANC if p > 0 else UI.ORANGE); tp = 0.0
	va2.d = maxf(1.45 - no * 0.06, 0.78) + [0.0, 0.18, -0.08][randi() % 3]
	if no >= 12: _bilan("%d points sur 100" % int(sc))
# ---------- curling : la cible est à 24 m
func _pierre() -> void:
	var n := _noeud(Vector3(0, 0.03, 0)); _objet(cyl(0.145, 0.145, 0.10, 36), Vector3(0, 0.05, 0), Color(0.42, 0.43, 0.46), {"dans": n, "ro": 0.22}); _objet(cyl(0.147, 0.147, 0.022, 36), Vector3(0, 0.05, 0), Color(0.72, 0.73, 0.76), {"dans": n, "ro": 0.6}); var c := Color(0.80, 0.12, 0.10); _objet(cyl(0.085, 0.080, 0.014), Vector3(0, 0.107, 0), c, {"dans": n, "ro": 0.3}); _objet(cyl(0.012, 0.012, 0.055, 12), Vector3(0, 0.135, 0.05), c, {"dans": n, "ro": 0.3}); var po := _objet(cyl(0.013, 0.013, 0.15, 12), Vector3(0, 0.162, 0.0), c, {"dans": n, "ro": 0.3}); po.rotation.x = PI * 0.5
	ob3.pierres.append({"n": n, "p": Vector2.ZERO, "v": Vector2.ZERO, "vis": true}); ph = "vise"; tp = 0.0; X1 = _vers(M + Vector3(0, 2.0, 3.6), M + Vector3(0, -0.5, -4)); b_jouer.text = "Viser"; _dire("Pierre %d sur 5" % (no + 1), "Appuie quand la flèche montre la bonne direction")
func _pousse() -> void:
	if tp < 0.2: return
	if ph == "vise": ph = "force"; tp = 0.0; b_jouer.text = "Lancer"; _dire("Dose la force", "Vise la bande claire de la jauge"); Sons.clic()
	elif ph == "force":
		var s: Dictionary = ob3.pierres.back(); var l := lerpf(15.0, 29.0, _jauge()); s.v = Vector2(sin(float(va2.ang)), -cos(float(va2.ang))) * sqrt(2.0 * 1.0 * l); s.vis = false; ph = "glisse"; tp = 0.0; b_jouer.text = "Balayer"; (ob3.fleche as Node3D).visible = false; _dire("Elle glisse…", "Garde appuyé pour balayer : la pierre va plus loin"); Sons.son("frotte", 0.35, 0.8)
func _jauge() -> float: return 0.5 - 0.5 * cos(tp * 2.6)
func _curling(dt: float, ap: bool) -> void:
	var S: Array = ob3.pierres; var s: Dictionary = S.back(); var fl: Node3D = ob3.fleche
	if ph == "vise": va2.ang = sin(tp * 1.7) * 0.085; fl.visible = true; fl.rotation.y = -float(va2.ang); fl.position = M - Interieur.O + Vector3(sin(float(va2.ang)) * 2.7, 0.034, -cos(float(va2.ang)) * 2.7)
	if ph != "glisse": return
	var mu := 0.80 if ap and tp > 0.3 else 1.0; var bouge := false
	for q: Dictionary in S:
		var v: Vector2 = q.v; var l := v.length()
		if l < 0.02: q.v = Vector2.ZERO; continue
		bouge = true; q.v = v / l * maxf(l - mu * dt, 0.0); q.p += q.v * dt; q.p.x += 0.006 * dt * l
		for r: Dictionary in S:
			if r == q: continue
			var d: Vector2 = r.p - q.p
			if d.length() < 0.29 and d.length() > 0.001: var n := d.normalized(); var w := (q.v as Vector2).dot(n) - (r.v as Vector2).dot(n); if w > 0.0: q.v -= n * w * 0.93; r.v += n * w * 0.93; q.p -= n * (0.29 - d.length()); Sons.son("heurt1", clampf(w * 0.3, 0.1, 0.8), 0.8)
		q.p.x = clampf(q.p.x, -2.1, 2.1); q.p.y = maxf(q.p.y, -27.6); (q.n as Node3D).position = M - Interieur.O + Vector3(q.p.x, 0.03, q.p.y); (q.n as Node3D).rotation.y += dt * 0.25 * l
	var c := M + Vector3(s.p.x * 0.6, 0, s.p.y); var pr := smoothstep(-14.0, -23.0, s.p.y); X1 = X1.interpolate_with(_vers(c + Vector3(0, lerpf(1.5, 3.4, pr), lerpf(2.8, 3.1, pr)), Vector3(M.x, M.y, c.z - lerpf(1.6, -0.2, pr))), 1.0 - exp(-dt * 4.0))
	if ap and int(tp * 6.0) != int((tp - dt) * 6.0): Sons.son("frotte", 0.16, 1.8)
	if not bouge: no += 1; _maison()
func _maison() -> void:
	sc = 0.0
	for q: Dictionary in ob3.pierres: var d := (q.p as Vector2).distance_to(Vector2(0, -24)); sc += 5.0 if d < 0.30 else 4.0 if d < 0.75 else 3.0 if d < 1.36 else 1.0 if d < 1.97 else 0.0
	if no >= 5: _bilan("%d points" % int(sc)); return
	ph = "pause"; _dire("%d points" % int(sc), "Encore %d pierres" % (5 - no)); var k := no; await get_tree().create_timer(1.4).timeout
	if actif() and etat == "joue" and a.genre == "curling" and k == no: _pierre()
# ---------- énigmes
func _question() -> void:
	ph = "question"; tp = 0.0; var q: Array = QUESTIONS[va2.L[no]]; _dire(q[0], "Énigme %d sur 5 · %d juste%s" % [no + 1, int(sc), "s" if sc > 1.0 else ""]); info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; info.custom_minimum_size.x = 640.0
	if is_instance_valid(rep): rep.queue_free()
	rep = HFlowContainer.new(); rep.alignment = FlowContainer.ALIGNMENT_CENTER; rep.add_theme_constant_override("h_separation", 10); rep.add_theme_constant_override("v_separation", 10); rep.custom_minimum_size.x = 640.0; var O := [1, 2, 3, 4]; O.shuffle(); va2.O = O
	for i in 4: rep.add_child(UI.bouton(q[O[i]], "", _repondre.bind(i), "verre", 54.0))
	var L := bas.get_child(0); L.add_child(rep); L.move_child(rep, 1); (rep.get_child(0) as Control).grab_focus.call_deferred()
func _repondre(i: int) -> void:
	if ph != "question": return
	ph = "pause"; var q: Array = QUESTIONS[va2.L[no]]; var ok: bool = i >= 0 and va2.O[i] == 1; no += 1; if ok: sc += 1.0
	Sons.son("credit" if ok else "refus", 0.5); _dire("Bien vu" if ok else "C'était : %s" % q[1], "%d juste%s sur %d" % [int(sc), "s" if sc > 1.0 else "", no], UI.VERT if ok else UI.ORANGE); for b: Button in rep.get_children(): b.disabled = true
	var k := no; await get_tree().create_timer(1.5).timeout
	if not actif() or etat != "joue" or a.genre != "enigme" or k != no: return
	if no >= 5: rep.queue_free(); rep = null; _bilan("%d énigmes sur 5" % int(sc))
	else: _question()
# ---------- thé
func _tasse() -> void: ph = "verse"; tp = 0.0; va2.niv = 0.0; va2.f = 0.0; va2.but = randf_range(0.52, 0.90); va2.deb = false; (ob3.trait as Node3D).position.y = M.y - Interieur.O.y + 0.388 + 0.112 * float(va2.but); (ob3.trait as Node3D).scale = Vector3.ONE * lerpf(0.76, 1.05, float(va2.but)); _dire("Tasse %d sur 5" % (no + 1), "Verse jusqu'au trait d'or")
func _the(dt: float, ap: bool) -> void:
	var f: float = va2.f; if ph == "verse":
		if ap and tp > 0.3: va2.deb = true; f = minf(f + dt * 0.55, 0.30 + no * 0.055)
		else: f = f * exp(-dt * 5.5)
		va2.f = f; va2.niv = float(va2.niv) + f * dt * 1.35; var e := float(va2.niv) - float(va2.but)
		if va2.deb and (not ap and f < 0.012 or float(va2.niv) > 1.04):
			ph = "pause"; e = absf(e); var p := 0 if float(va2.niv) > 1.0 else 100 if e < 0.025 else 75 if e < 0.055 else 40 if e < 0.11 else 0; sc += p / 5.0; no += 1; Sons.son("verre", 0.2, 1.8 if p > 50 else 0.9); _dire("Ça déborde" if float(va2.niv) > 1.0 else "Parfait" if p == 100 else "Bien servi" if p == 75 else "Presque" if p == 40 else "Loin du trait", "%d points" % int(sc), UI.VERT if p > 50 else UI.ORANGE); var k := no; _suite_the(k)
	else: va2.f = f * exp(-dt * 8.0)
	var h: Node3D = ob3.theiere; h.rotation.z = lerpf(h.rotation.z, 0.62 if float(va2.f) > 0.012 or ap and ph == "verse" else 0.0, 1.0 - exp(-dt * 7.0)); var ni := clampf(float(va2.niv), 0.004, 1.02); var eau: Node3D = ob3.eau; var r := lerpf(1.02, 1.36, ni * 0.5); eau.scale = Vector3(r, 0.112 * ni, r); eau.position.y = M.y - Interieur.O.y + 0.386 + 0.056 * ni
	var fi: Node3D = ob3.filet; fi.visible = float(va2.f) > 0.012 and h.rotation.z > 0.25; var bec := h.to_global(Vector3(-0.170, 0.065, 0)) - Interieur.O; var bs := M.y - Interieur.O.y + 0.386 + 0.112 * ni; var lo := maxf(bec.y - bs, 0.02); fi.position = Vector3(bec.x, bs + lo * 0.5, bec.z); fi.scale = Vector3(0.5 + float(va2.f) * 2.6, lo, 0.5 + float(va2.f) * 2.6)
func _suite_the(k: int) -> void:
	await get_tree().create_timer(1.3).timeout
	if not actif() or etat != "joue" or a.genre != "the" or k != no: return
	if no >= 5: _bilan("%d points sur 100" % int(sc))
	else: _tasse()
# ---------- constellations
func _constellation() -> void: ph = "montre"; tp = 0.0; va2.i = 0; va2.k = 0; _dire(CIEL[no][0], "Retiens l'ordre du dessin")
func _ciel() -> Rect2: var s := cartes.size; var h := s.y * 0.66; var w := minf(h * 1.6, s.x * 0.9); return Rect2(Vector2(s.x * 0.5 - w * 0.5, s.y * 0.03), Vector2(w, h))
func _points() -> Array: var R := _ciel(); return (CIEL[no][1] as Array).map(func(v: Vector2) -> Vector2: return R.position + v * R.size)
func _etoiles() -> void:
	if ph == "montre" and tp > 1.6 + 0.55 * (CIEL[no][1] as Array).size(): ph = "trace"; tp = 0.0; _dire(CIEL[no][0], "À toi : touche les étoiles dans l'ordre")
	if ph == "trace": _touches((CIEL[no][1] as Array).size())
func _etoile(p: Vector2) -> void:
	var i := _choisi(p, _points(), 60.0); if i < 0: return
	if i == int(va2.i): va2.i += 1; Sons.son("bip", 0.35, 1.0 + 0.12 * i)
	elif i > int(va2.i): va2.err += 1; Sons.son("refus", 0.4); _dire(CIEL[no][0], "Ce n'est pas la suivante · %d erreur%s" % [va2.err, "s" if va2.err > 1 else ""], UI.ORANGE)
	if va2.i < (CIEL[no][1] as Array).size(): return
	no += 1; ph = "pause"; sc = maxf(no * 25.0 - va2.err * 8.0, 0.0); Sons.son("etoile", 0.5)
	if no >= CIEL.size(): _bilan("%d points sur 100" % int(sc)); no = CIEL.size() - 1; return
	_dire("%s brille" % CIEL[no - 1][0], "Constellation suivante", UI.VERT); no -= 1; await get_tree().create_timer(1.2).timeout
	if actif() and etat == "joue" and a.genre == "etoiles" and ph == "pause": no += 1; _constellation()
# ---------- tir à l'arc : cible de 1,22 m à 20 m
func _fleche() -> void: ph = "vise"; tp = 0.0; va2.vise = Vector2(randf_range(-0.3, 0.3), randf_range(-0.25, 0.25)); va2.vent = randf_range(-1.0, 1.0); va2.o = randf() * TAU; _dire("Flèche %d sur 6 · %d points" % [no + 1, int(sc)], "Vent : %s" % _vent())
func _vent() -> String: var v: float = va2.vent; return "aucun" if absf(v) < 0.15 else "%s vers la %s" % ["léger" if absf(v) < 0.5 else "fort", "droite" if v > 0.0 else "gauche"]
func _tir(dt: float) -> void:
	if ph == "vise":
		var d := Vector2(Input.get_axis("gauche", "droite"), Input.get_axis("frein", "gaz") if InputMap.has_action("gaz") else Input.get_axis("reculer", "avancer") if InputMap.has_action("avancer") else 0.0); va2.vise = (va2.vise as Vector2 + d * dt * 0.55).clamp(Vector2(-1, -0.9), Vector2(1, 0.9)); var u := tp + float(va2.o); var k := 0.05 + no * 0.012; va2.r = (va2.vise as Vector2) + Vector2(sin(u * 1.3) + 0.5 * sin(u * 2.9), cos(u * 1.05) + 0.5 * sin(u * 2.3)) * k
	elif ph == "vol":
		var f: Node3D = (ob3.fleches as Array).back(); var x := minf(tp / 0.42, 1.0); var b: Vector2 = va2.imp; f.position = M - Interieur.O + Vector3(0.12, 1.5, -0.8).lerp(Vector3(b.x, 1.5 + b.y, -19.86), x) + Vector3(0, 0.28 * x * (1.0 - x), 0)
		if x >= 1.0:
			var l := b.length(); var p := 10 - int(l / 0.061) if l < 0.61 else 0; sc += p; no += 1; ph = "pause"; Sons.son("heurt1", 0.6, 0.7); _dire("%d points" % p if p > 0 else "À côté", "Total : %d" % int(sc), UI.VERT if p > 7 else UI.BLANC); var n := no; await get_tree().create_timer(1.3).timeout
			if not actif() or etat != "joue" or a.genre != "tir" or n != no: return
			if no >= 6: _bilan("%d points sur 60" % int(sc))
			else: _fleche()
func _lache() -> void:
	if tp < 0.3: return
	var n := _noeud(Vector3(0.12, 1.5, -0.8)); var c := _objet(cyl(0.008, 0.008, 0.72, 8), Vector3(0, 0, 0.30), Color(0.74, 0.58, 0.38), {"dans": n}); c.rotation.x = PI * 0.5; for i in 3: var pl := _objet(cube(0.004, 0.05, 0.13), Vector3(0, 0, 0.57), Color(0.85, 0.16, 0.12), {"dans": n}); pl.rotation.z = i * TAU / 3.0; pl.translate_object_local(Vector3(0, 0.025, 0))
	ob3.fleches.append(n); va2.imp = (va2.r as Vector2) + Vector2(float(va2.vent) * 0.30, 0); ph = "vol"; tp = 0.0; Sons.son("envol", 0.25, 2.4)
# ---------- gobelets
func _manche() -> void: ph = "montre"; tp = 0.0; va2.ordre = [0, 1, 2]; va2.sous = randi() % 3; va2.n = 0; va2.k = 1; va2.ech = []; _dire("Manche %d sur 5" % (no + 1), "Regarde où est la perle"); for i in 3: _pos(i, Vector3((i - 1) * 0.27, 0, 0))
func _pos(g: int, p: Vector3) -> void: (ob3.g[g] as Node3D).position = M - Interieur.O + Vector3(0, 0.77, 0) + p
func _gobelets(_dt: float) -> void:
	var pe: Node3D = ob3.perle; var g: Node3D = ob3.g[va2.sous]
	if ph == "montre":
		var l := 0.17 * smoothstep(0.1, 0.45, tp) * (1.0 - smoothstep(1.2, 1.6, tp)); g.position.y = M.y - Interieur.O.y + 0.77 + l; pe.visible = true; pe.position = Vector3(g.position.x, M.y - Interieur.O.y + 0.799, g.position.z)
		if tp > 1.7: ph = "melange"; tp = 0.0; va2.n = 0; va2.ech = [[0, 1], [1, 2], [0, 2]].pick_random(); pe.visible = false; _dire("Manche %d sur 5" % (no + 1), "Suis le bon gobelet")
	elif ph == "melange":
		var du := maxf(0.46 - no * 0.062, 0.20); var x := minf(tp / du, 1.0); var u := x * x * (3.0 - 2.0 * x); var E: Array = va2.ech; var O: Array = va2.ordre
		for s in 2: var de: int = E[s]; var ve: int = E[1 - s]; _pos(O[de], Vector3(lerpf(de - 1.0, ve - 1.0, u) * 0.27, 0, sin(u * PI) * (0.13 if s == 0 else -0.13)))
		if x >= 1.0:
			var m: int = O[E[0]]; O[E[0]] = O[E[1]]; O[E[1]] = m; va2.n += 1; tp = 0.0; Sons.son("frotte", 0.10, 1.9); va2.ech = [[0, 1], [1, 2], [0, 2]].pick_random()
			if va2.n >= 5 + no * 2: ph = "choix"; va2.k = 1; _dire("Où est la perle ?", "Touche un gobelet, ou gauche, droite puis Choisir")
	elif ph == "choix": _touches(3)
	elif ph == "montre2":
		var l2 := 0.17 * smoothstep(0.0, 0.3, tp); (ob3.g[va2.ordre[va2.pris]] as Node3D).position.y = M.y - Interieur.O.y + 0.77 + l2; if tp > 0.6: g.position.y = maxf(g.position.y, M.y - Interieur.O.y + 0.77 + 0.17 * smoothstep(0.6, 0.9, tp))
		pe.visible = true; pe.position = Vector3(g.position.x, M.y - Interieur.O.y + 0.799, g.position.z)
		if tp > 1.8:
			no += 1; if no >= 5: _bilan("%d perles sur 5" % int(sc))
			else: _manche()
func _soulever(p: Vector2) -> void:
	var P: Array = []; for i in 3: P.append(_ecran3(M + Vector3((i - 1) * 0.27, 0.85, 0)))
	var i := _choisi(p, P, 150.0); if i < 0: return
	va2.pris = i; ph = "montre2"; tp = 0.0; var ok: bool = va2.ordre[i] == va2.sous; if ok: sc += 1.0
	Sons.son("credit" if ok else "refus", 0.5); _dire("Bien vu" if ok else "Raté", "%d perle%s sur %d" % [int(sc), "s" if sc > 1.0 else "", no + 1], UI.VERT if ok else UI.ORANGE)
# ---------- cloches
const TON := [0.62, 0.74, 0.83, 0.99, 1.24]
func _ajouter() -> void: va2.S.append(randi() % 5); ph = "ecoute"; tp = -0.7; va2.i = 0; va2.k = 2; _dire("Écoute", "%d notes" % (va2.S as Array).size())
func _tinte(i: int) -> void: va2["s%d" % i] = t; Sons.son("cloche", 0.55, TON[i])
func _cloches() -> void:
	var S: Array = va2.S; var du := maxf(0.78 - S.size() * 0.03, 0.46)
	if ph == "ecoute" and tp >= int(va2.i) * du:
		if va2.i >= S.size(): ph = "joue"; tp = 0.0; va2.i = 0; _dire("À toi", "Touche les cloches, ou gauche, droite puis Sonner")
		else: _tinte(S[va2.i]); va2.i += 1
	elif ph == "joue": _touches(5)
func _sonner(p: Vector2) -> void:
	var P: Array = []; for i in 5: P.append(_ecran3(M + Vector3((i - 2) * 1.3, 1.95, 0)))
	var i := _choisi(p, P, 130.0); if i < 0: return
	va2.k = i; var S: Array = va2.S; _tinte(i)
	if S[va2.i] != i: ph = "pause"; Sons.son("refus", 0.4); _bilan("%d notes retenues" % int(sc)); return
	va2.i += 1
	if va2.i >= S.size():
		sc = S.size(); no += 1
		if sc >= 9.0: _bilan("Neuf notes, mélodie entière"); return
		ph = "pause"; _dire("Juste", "%d notes" % S.size(), UI.VERT); var k := no; await get_tree().create_timer(1.1).timeout
		if actif() and etat == "joue" and a.genre == "cloches" and k == no: _ajouter()
# ---------- repères dessinés par-dessus l'image
func _dessin() -> void:
	if not DEF.has(a.get("genre", "")): _ecran(); return
	if etat != "joue": return
	var s := cartes.size; var or_ := Color(1.0, 0.82, 0.42)
	match a.genre:
		"forge":
			if ph == "anneau" and tp > 0.0: var c := _ecran3(M + Vector3(0, 0.93, 0)); var k := 1.0 - tp / float(va2.d); var r := 46.0 + maxf(k, -0.12) * 210.0; cartes.draw_arc(c, 46.0, 0, TAU, 64, Color(1, 1, 1, 0.85), 3.0, true); cartes.draw_arc(c, r, 0, TAU, 72, or_ if absf(tp - float(va2.d)) < 0.065 else Color(1.0, 0.62, 0.25, 0.9), 5.0, true)
		"curling":
			if ph == "force": _barre(_jauge(), (24.0 - 15.0) / 14.0, 0.07)
		"enigme":
			if ph == "question": var w := s.x * 0.34; cartes.draw_style_box(UI.boite(Color(1, 1, 1, 0.2), 4.0), Rect2(s.x * 0.5 - w * 0.5, s.y * 0.06, w, 8)); cartes.draw_style_box(UI.boite(or_ if tp < 14.0 else UI.ORANGE, 4.0), Rect2(s.x * 0.5 - w * 0.5, s.y * 0.06, w * maxf(1.0 - tp / 20.0, 0.02), 8))
		"etoiles":
			var P := _points(); var n := P.size() if ph != "trace" else int(va2.i); if ph == "montre": n = clampi(int((tp - 0.3) / 0.4) + 1, 0, P.size())
			for i in range(1, n): cartes.draw_line(P[i - 1], P[i], Color(0.72, 0.86, 1.0, 0.75), 2.5, true)
			for i in P.size(): var on := i < n; var b := 1.0 + 0.12 * sin(t * 3.0 + i * 1.7); cartes.draw_circle(P[i], 17.0 * b, Color(0.55, 0.75, 1.0, 0.16)); cartes.draw_circle(P[i], (7.0 if on else 5.5) * b, or_ if on and ph == "trace" else Color(0.94, 0.97, 1.0)); if ph == "trace" and i == int(va2.k) and not Cmd.tactile: cartes.draw_arc(P[i], 24.0, 0, TAU, 32, Color(1, 1, 1, 0.55), 2.0, true)
		"tir":
			if ph == "vise" and va2.has("r"): var r: Vector2 = va2.r; var c := _ecran3(M + Vector3(r.x, 1.5 + r.y, -19.9)); cartes.draw_arc(c, 26.0, 0, TAU, 40, Color(1, 1, 1, 0.9), 2.5, true); cartes.draw_circle(c, 3.5, Color(1.0, 0.3, 0.2)); for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]: cartes.draw_line(c + d * 20.0, c + d * 34.0, Color(1, 1, 1, 0.9), 2.5, true)
			if va2.has("vent"): var c := Vector2(s.x * 0.5, s.y * 0.09); var l := float(va2.vent) * 90.0; cartes.draw_style_box(UI.boite(Color(0.05, 0.06, 0.09, 0.6), 18.0), Rect2(c - Vector2(120, 18), Vector2(240, 36))); if absf(l) > 8.0: cartes.draw_line(c, c + Vector2(l, 0), or_, 5.0, true); var e := c + Vector2(l, 0); var g := signf(l) * 11.0; cartes.draw_colored_polygon(PackedVector2Array([e + Vector2(g, 0), e + Vector2(-g * 0.3, -9), e + Vector2(-g * 0.3, 9)]), or_)
			cartes.draw_circle(Vector2(s.x * 0.5, s.y * 0.09), 4.0, UI.BLANC)
		"gobelets", "cloches":
			if (ph == "choix" or ph == "joue") and not Cmd.tactile: var c := _ecran3(M + (Vector3((int(va2.k) - 1) * 0.27, 0.95, 0) if a.genre == "gobelets" else Vector3((int(va2.k) - 2) * 1.3, 2.75, 0))) + Vector2(0, -34.0 - 5.0 * sin(t * 4.0)); cartes.draw_colored_polygon(PackedVector2Array([c + Vector2(0, 15), c + Vector2(-13, -7), c + Vector2(13, -7)]), or_)
func _barre(v: float, but: float, e: float) -> void:
	var s := cartes.size; var h := s.y * 0.42; var r := Rect2(s.x * 0.5 + 170.0, s.y * 0.18, 26, h); cartes.draw_style_box(UI.boite(Color(0.04, 0.05, 0.08, 0.75), 13.0), r.grow(5)); cartes.draw_style_box(UI.boite(Color(0.35, 0.85, 0.5, 0.9), 4.0), Rect2(r.position.x, r.position.y + h * (1.0 - but - e), 26, h * e * 2.0)); var y := r.position.y + h * (1.0 - v); cartes.draw_style_box(UI.boite(UI.BLANC, 4.0), Rect2(r.position.x - 9, y - 4, 44, 8))
