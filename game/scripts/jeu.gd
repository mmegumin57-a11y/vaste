class_name Jeu extends Node
## Chef d'orchestre : Rato à pied ou au volant, véhicules sortis, GPS, commandes, aides à l'écran.
var main: Node3D
var essai := Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("--jeu=") or a.begins_with("--course=")) # partie rejouée par un outil d'essai
var cam: CamJeu
var joueur: Joueur
var inter: Interieur # salles « à part » derrière les portes
var echelles: Echelles
var veh: Vehicule
var mien: Vehicule
var cond: Perso
var effets: Effets
var ent: Entretien
var hud: Hud
var gps := PackedVector3Array()
var but := Vector3.INF
var reperes: Array[Dictionary] = []
var rivaux: Array = []
var libre := true
var phares_m := -1 # -1 automatique, 0 éteint, 1 allumé
var gt := 0.0
var explo: Exploration
var autres: Array = [] # modules : trafic, foule, courses... (maj(dt), vehicules())
var t_msg := 0.0
var mode_pied := 0
var trafic: Trafic
var foule: Foule
var faune: Faune
var evenements: Evenements
var alentours: Alentours
var spectacles: Spectacles
var courses: Courses
var piste: PisteEssai # essai d'une pièce avant l'achat
var occupe := false # une activité (course, garage) a la main
var menu: Menu
var garage: Garage
var tactile: Tactile
var t_sauve := 0.0 # secondes depuis la dernière sauvegarde automatique
var porte_ok := true # la porte du garage n'aspire qu'après s'en être éloigné
func hall() -> Garage: ## construit au premier passage
	if garage == null: garage = Garage.new(); garage.jeu = self; main.add_child(garage)
	return garage
var traversent: Array = [] # piétons sur la chaussée : [position, vitesse]
func _ready() -> void:
	Engin.jeu = self
	Cmd.init(); Reseau.init(); Sols.init(); Sauve.init(); cam = main.cam; cam.fixe = false; Cmd.tactile = "--tel" in OS.get_cmdline_user_args() or DisplayServer.is_touchscreen_available() and (OS.has_feature("web") or OS.has_feature("mobile")); if Cmd.tactile: get_window().content_scale_size = Vector2i(960, 540)
	Cmd.inverse = Sauve.d.reglages.inverse; main.atmos.tod = Sauve.d.heure; main.meteo.fixe = false
	Mes.etape("jeu : début")
	effets = Effets.new(); effets.jeu = self; main.add_child(effets); echelles = Echelles.new(); echelles.jeu = self; main.add_child(echelles); ent = Entretien.new(); ent.jeu = self; main.add_child(ent); joueur = Joueur.new(); joueur.jeu = self; main.add_child(joueur); main.sol.foyers.append(joueur); habiller_rato(joueur.p); emb = Embarque.new(self); hud = Hud.new(); hud.jeu = self; add_child(hud); var J := Lieux.mon()
	Mes.etape("jeu : effets, joueur, hud")
	for r: Array in [["garage", J.garage.door, UI.BLEU, true], ["etoile", J.soleil, UI.OR, false], ["etoile", J.astro, UI.VIOLET, false], ["etoile", J.fort, UI.ROUGE, false], ["avion", J.piste.a, Color(0.35, 0.40, 0.48), false], ["drapeau", [2450, 7, 2105], Color(0.12, 0.13, 0.16), false], ["drapeau", [-130, 5, 3560], Color(0.12, 0.13, 0.16), false], ["neige", [30, 408, -2480], UI.BLEU, false], ["neige", [-700, 720, -2800], UI.BLEU, false], ["ancre", [2060, -44, 3600], UI.BLEU, false], ["ancre", [2760, -150, 3764], UI.BLEU, false], ["ancre", [3240, -122, 3500], UI.BLEU, false], ["etoile", [1960, 106, 800], UI.OR, false], ["etoile", [3130, 101, 15], UI.ROUGE, false]]: reperes.append({"i": r[0], "p": Vector2(r[1][0], r[1][2]), "c": r[2], "bord": r[3]})
	var g: Array = J.garage.spawn; main.sol.force(Vector3(g[0], g[1], g[2])); joueur.placer(Vector3(g[0] + 3.2, g[1] + 0.2, g[2] + 2.0), PI); livrer(Sauve.d.actif, Vector3(g[0], g[1] + 0.5, g[2]), PI); cam.suivre(joueur); souris(true)
	Mes.etape("jeu : véhicule")
	trafic = Trafic.new(); trafic.jeu = self; main.add_child(trafic); foule = Foule.new(); foule.jeu = self; main.add_child(foule); inter = Interieur.new(self); main.add_child(inter); courses = Courses.new(); courses.jeu = self; main.add_child(courses); piste = PisteEssai.new(); piste.jeu = self; add_child(piste); auv = AuVolant.new(self); faune = Faune.new(); faune.jeu = self; main.add_child(faune); evenements = Evenements.new(); evenements.jeu = self; main.add_child(evenements); alentours = Alentours.new(); alentours.jeu = self; main.add_child(alentours); spectacles = Spectacles.new(); spectacles.jeu = self; main.add_child(spectacles); explo = Exploration.new(); explo.jeu = self; main.add_child(explo); autres = [trafic, foule, faune, evenements, alentours, spectacles, courses, explo, ent]; menu = Menu.new(); menu.jeu = self; add_child(menu); var so := Sons.new(); so.jeu = self; add_child(so); appliquer_reglages(); var ba := Balises.new(); ba.jeu = self; main.add_child(ba)
	Mes.etape("jeu : trafic, menu, sons")
	if Cmd.tactile: tactile = Tactile.new(); tactile.jeu = self; add_child(tactile)
	if not essai or "--titre" in OS.get_cmdline_user_args(): menu.titre()
func _saison() -> void: ## saison choisie dans les réglages, ou qui avance toute seule : deux jours de jeu chacune, en partant de l'été
	var c := int(Sauve.d.reglages.get("saison", 0)); main.meteo.saison = c - 1 if c > 0 else posmod(1 + int(Sauve.d.get("jours", 0)) / 2, 4)
func appliquer_reglages() -> void: ## réglages choisis par le joueur
	_saison()
	var r: Dictionary = Sauve.d.reglages; Cmd.inverse = r.inverse; var q: Qualite = main.qualite
	if int(r.qualite) != (q.niv if not q.auto else -1): q.appliquer(int(r.qualite))
	q.ips = bool(r.get("ips", false)); cam.k_sec = float(r.secousses); trafic.cible_n = int(q.trafic() * float(r.trafic)); Conduite.pilotage = int(r.get("pilotage", 2 if float(r.aide) < 0.25 else 1)); if veh: veh.aide = Conduite.AIDE_CONTRE[Conduite.pilotage]
	Conduite.actives = bool(r.get("vibrations", true))
	Sons.reglages(r)
func pos() -> Vector3: return veh.global_position if is_instance_valid(veh) else joueur.global_position
static func cap_de(v: Node3D) -> float: var f := -v.global_basis.z; return atan2(-f.x, -f.z)
func cap() -> float: return cap_de(veh) if is_instance_valid(veh) else joueur.cap
func cap_cam() -> float: return cap_de(cam)
func souterrain(p: Vector3) -> bool: var r := Reseau.pres(p); return r.has("id") and r.id != "" and r.d < 24.0 and Reseau.R[r.id].o[r.i] == 1
func souris(o: bool) -> void: if not Cmd.tactile and not essai and DisplayServer.get_name() != "headless": Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if o else Input.MOUSE_MODE_VISIBLE
func main_au_joueur(o: bool) -> void: libre = o; joueur.libre = o; souris(o)
func habiller_rato(p: Perso) -> void:
	Garderobe.habiller(p, Sauve.d.rato)

# --- véhicules ---
static func v3(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
func creer(id: String, p: Vector3, yaw: float) -> Vehicule: var v := Vehicule.neuf(id); main.add_child(v); main.sol.foyers.append(v); main.sol.force(p); v.poser(p, yaw); effets.suivre(v); return v
func retirer(v: Vehicule) -> void:
	if not is_instance_valid(v): return
	if cond and cond.get_parent() == v.m.corps: v.m.corps.remove_child(cond)
	main.sol.foyers.erase(v); v.queue_free()
func eau_proche(p: Vector3, prof := 1.6) -> Vector3: # cherche un point d'eau assez profond en spirale
	for r in range(4, 900, 7):
		for a in 24:
			var q := p + Vector3(cos(a * 0.2618), 0, sin(a * 0.2618)) * r; var w := World.water_y(q.x, q.z)
			if World.height(q.x, q.z) < w - prof: return Vector3(q.x, w + 0.4, q.z)
	return Vector3.INF
func endroit(id: String, p: Vector3, yaw: float) -> Array: ## emplacement possible pour ce véhicule, le plus près de p : [position, cap, en vol]
	var g: String = Catalogue.fiche(id).genre; var sol := World.height(p.x, p.z); var eau := World.water_y(p.x, p.z); main.sol.force(p)
	if g in ["bateau", "sousmarin"]:
		if eau > sol + 1.4: return [Vector3(p.x, eau + 0.4, p.z), yaw, false]
		var e := eau_proche(p); return [e, yaw, false] if e != Vector3.INF else Menu.place(id) + [false]
	var h := main.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.2, p + Vector3.DOWN * 900.0, 1 | 16)); var y0: float = h.position.y if not h.is_empty() else sol; var noye := y0 < eau - 0.3; var vide := p.y - maxf(y0, eau)
	if g == "avion": return [p, yaw, true] if vide > 25.0 else Menu.place(id) + [false]
	if not noye and vide < 2.5: return [Vector3(p.x, y0 + 0.6, p.z), yaw, false]
	var r := Reseau.pres(p); if r.has("p") and (r.d < 1500.0 or noye): return [r.p + Vector3.UP * 0.7, atan2(-r.dir.x, -r.dir.z), false]
	return [Vector3(p.x, y0 + 0.7, p.z), yaw, false] if not noye else Menu.place(id) + [false]
func livrer(id: String, p := Vector3.INF, yaw := 0.0) -> Vehicule: ## fait venir un véhicule possédé
	var g: String = Catalogue.fiche(id).genre; var q := p; var marin := g in ["bateau", "sousmarin"]; var dedans: bool = veh != null and p == Vector3.INF; var vl := 0.0
	if q == Vector3.INF:
		var o := pos(); q = o + Basis(Vector3.UP, cap()) * Vector3(2.6, 0.6, -1.0); yaw = cap()
		if marin:
			q = eau_proche(o)
			if q == Vector3.INF: hud.annonce("Pas d’eau à proximité", "Approche-toi de la mer ou du lac", "ancre", UI.ORANGE); return null
		elif dedans: var pl := endroit(id, veh.global_position, yaw); q = pl[0]; yaw = pl[1]
		else:
			var r := Reseau.pres(o)
			if r.has("p") and r.d < 70.0: q = r.p + Vector3.UP * 0.7; yaw = atan2(-r.dir.x, -r.dir.z)
	if dedans:
		var a := veh; vl = a.linear_velocity.length(); veh = null; retirer(a)
		if a == mien: mien = null
	if is_instance_valid(mien): retirer(mien)
	mien = creer(id, q, yaw); Sauve.habiller(mien, id); Entretien.lire(mien); Sauve.d.actif = id; Sauve.note()
	if dedans: monter(mien); mien.linear_velocity = Basis(Vector3.UP, yaw) * Vector3(0, 0, -minf(vl, mien.vtop))
	return mien
const ICO := {"moto": "moto", "motovolante": "moto", "quad": "moto", "bateau": "bateau", "sousmarin": "ancre", "aeroglisseur": "bateau", "avion": "avion", "helico": "helico", "jetpack": "helico", "soucoupe": "helico", "attelage": "moto", "traineau": "neige", "vis": "reglages"}
var sort_t := 0.0
var emb: Embarque # gestes pour monter et descendre
func camera_pieton() -> void: ## la vue passe sur Rato sans changer de direction
	if cam.cible == joueur: return
	var z := cam.global_basis.z; cam.enchainer(0.55); cam.mode = mode_pied; cam.suivre(joueur); cam.coupe = false; cam.lac = 0.0; cam.yaw = atan2(z.x, z.z); cam.pit = -0.14; cam.pied_p = 1.0; cam.pied_d = 3.4; cam.pied_y = joueur.global_position.y + 1.62
func monter(v: Vehicule, doux := false) -> void: ## doux : après l'animation, la caméra glisse jusqu'au véhicule
	if emb and emb.actif(): emb.oublier()
	if doux and cam.mode != 2: cam.enchainer(0.70); cam.yaw = 0.0; cam.pit = 0.0
	if is_instance_valid(veh): veh.joueur = false
	if not v.has_meta("senti"): v.set_meta("senti", true); v.choc.connect(_senti.bind(v)); v.crevaison.connect(func() -> void: if v == veh: hud.annonce("Pneu crevé", "Arrête-toi pour changer la roue", "pneu", UI.ORANGE, 4.5); Sons.son("petarade2", 0.5)); v.en_feu.connect(func() -> void: if v == veh: hud.annonce("Moteur en feu", "Descends, ou bouton ↻ pour réparer" if Cmd.tactile else "E pour descendre · R pour réparer", "info", UI.ORANGE, 5.0)); v.culbute.connect(func() -> void: if v == veh: cam.secouer(0.5); ralentir()); v.roue_perdue.connect(func() -> void: if v == veh: hud.annonce("Roue arrachée", "Bouton ↻ pour réparer" if Cmd.tactile else "R pour réparer", "info", UI.ORANGE)); v.atterri.connect(func(q: float) -> void: _choc_ressenti(v, q * 0.8)); v.avarie.connect(func(n: String, q: String) -> void: if v == veh: hud.annonce(n, q, ICO.get(v.genre, "info"), UI.ACCENT if n == "Amarré" else UI.ORANGE, 4.0)); v.chute_moto.connect(func(s: String) -> void: if v == veh: ejecte(v, s)); v.figure.connect(func(n: String, q: String) -> void: if v == veh and courses.etat == "": hud.annonce(n, q, "moto", UI.ACCENT, 2.2))
	if joueur.visible: mode_pied = cam.mode
	Entretien.lire(v)
	if v.has_meta("auto"): trafic.prendre(v)
	veh = v; v.joueur = true; v.figer = false; v.freeze = false; v.moteur_on = true; joueur.visible = false; joueur.process_mode = Node.PROCESS_MODE_DISABLED; joueur.collision_layer = 0; main.sol.foyers.erase(joueur)
	if not v in main.sol.foyers: main.sol.foyers.append(v)
	effets.suivre(v); _asseoir(v); cond.visible = true; cam.suivre(v); v.aide = Conduite.AIDE_CONTRE[Conduite.pilotage]; var f := v.c; hud.annonce(f.nom, f.marque, ICO.get(v.genre, "voiture"), UI.RARE[int(f.etoiles)] if f.etoiles > 3 else Color(0.30, 0.34, 0.40), 2.2)
	if Sons.I and not doux: Sons.I.jouer("porte")
func _senti(q: float, _p: Vector3, v: Vehicule) -> void:
	_choc_ressenti(v, q * Conduite.CAM_CHOC); if v == veh: auv.choc(q)
	if v == veh and q > 5.0 and courses.etat == "": foule.hum.accident(_p, q, null)
	if v == veh and q > Conduite.RALENTI: ralentir()
	if v == veh and courses.etat == "" and q > (v.dr.seuil(EJECTE.moto) if v.dr else float(EJECTE.get(v.genre, 1e9))): ejecte(v)
func _choc_ressenti(v: Vehicule, q: float) -> void: ## un choc ou un atterrissage secoue la caméra et fait vibrer, seulement pour le véhicule conduit
	if v == veh: cam.secouer(clampf(q, 0.0, 0.75)); Conduite.choc(clampf(q * 1.4, 0.0, 1.0))
var _ral: Tween; var _ral_t := -99999 # ralenti en cours, heure du dernier
func ralentir() -> void: ## une demi-seconde au ralenti sur les plus gros chocs, jamais en course
	if courses.etat != "" or courses.auto or not bool(Sauve.d.reglages.get("ralenti", true)) or Time.get_ticks_msec() - _ral_t < 12000: return
	_ral_t = Time.get_ticks_msec(); if _ral: _ral.kill()
	Engine.time_scale = 0.25; _ral = create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS); _ral.tween_interval(0.5); _ral.tween_property(Engine, "time_scale", 1.0, 0.35)
const EJECTE := {"moto": 6.5, "quad": 9.0} # force du choc qui fait tomber Rato
var vites: Array[Vector3] = [] # vitesses des derniers instants : un choc arrête le véhicule avant qu'on le sache
func ejecte(v: Vehicule, sorte := "choc") -> void: ## Rato passe par-dessus le guidon, le véhicule continue sans lui
	var e := v.linear_velocity; for x in vites: if x.length() > e.length(): e = x
	var c := cond; if not c.is_inside_tree(): return
	var X := c.global_transform; var y := cap_de(v); var sv := v.linear_velocity; _quitter(v, X.origin, y); v.linear_velocity = sv; v.main = 0.0; joueur.p.global_transform = X; joueur.p.R = c.R.duplicate(); joueur.p.T = c.T
	if v.dr: v.dr.tomber(-signf(v.global_basis.x.y + 0.001), sorte)
	joueur.renverser(e * 0.90 + Vector3.UP * 0.35 if sorte == "glissade" else e * 0.72 + Vector3.UP * clampf(1.2 + e.length() * 0.10, 1.5, 4.5) * (0.6 if sorte == "arriere" else 1.0)); joueur.p.position = Vector3.ZERO; joueur.p.rotation = Vector3(0, y, 0); cam.secouer(0.6)
func mettre_au_volant(id: String, p: Vector3, yaw: float, avec := {}) -> Vehicule: ## remplace le véhicule du joueur (course, essai) sans changer le véhicule favori ; avec : tenue essayée, pas enregistrée
	if is_instance_valid(veh): var a := veh; veh = null; if a != mien and a.has_meta("auto"): a.joueur = false; if cond.get_parent(): cond.get_parent().remove_child(cond)
	if is_instance_valid(mien): retirer(mien)
	mien = creer(id, p, yaw); Sauve.habiller(mien, id, avec); Entretien.lire(mien); joueur.visible = false; monter(mien); return mien
func asseoir_pilote(v: Vehicule, n: int) -> void: ## pilote adverse
	var c := Perso.neuf(Foule.MOD[n % Foule.MOD.size()], 1 if World.hq else 2, 0); var k: Color = COMBI[n % COMBI.size()]; c.couleurs({1: k, 2: k.darkened(0.25)}); _asseoir(v, c); v.set_meta("pilote", c); if v.genre in ["moto", "motovolante"]: pil.append(v)
const COMBI := [Color(0.42, 0.03, 0.04), Color(0.03, 0.10, 0.34), Color(0.03, 0.03, 0.035), Color(0.55, 0.55, 0.54), Color(0.50, 0.30, 0.02), Color(0.03, 0.24, 0.16)]
func _asseoir(v: Vehicule, cond_: Perso = null) -> void:
	if cond_ == null:
		if cond == null: cond = Perso.neuf("rato", 0 if World.hq else 1, 0); habiller_rato(cond)
		cond_ = cond
	var cond := cond_
	if cond.get_parent(): cond.get_parent().remove_child(cond)
	cond.queue = ""; v.m.corps.add_child(cond); if v.eng: v.eng.rato = cond; v.eng.asseoir(cond); cond.maj(9.0); return
	var g := v.genre; var mo: bool = g in ["moto", "quad", "motovolante"] or v.c.son == "jetski"; cond.anim = "moto" if mo else "volant"; cond.prises = {}; cond.coudes = 0.0 if v.id == "monoplace" else 0.55; if cond.os: cond.os.plie = {"tempest": 1.5, "aero": 0.5, "foudre": 0.3}.get(v.id, 0.0)
	var s := v3(v.d.siege); cond.scale = Vector3.ONE * (1.0 if mo or g == "helico" or (g == "bateau" and v.id != "lame") else 0.86 if v.id == "tempest" else 0.92); cond.position = s - Vector3(-0.02 if v.id == "tempest" else 0.0, cond.J[0].y * cond.scale.y - (0.10 if mo else 0.06) + (0.025 if v.id == "tempest" else 0.0), 0); cond.rotation = Vector3.ZERO; cond.vit = 0.0; cond.cibles = {}; _mains(v, cond); cond.maj(9.0)
func _yeux(dt: float) -> void: ## deux-roues, quad, jet-ski : la vue part des yeux de Rato, penché sur son guidon
	if not dedans or not (cond.anim == "moto" or veh.id == "monoplace") or not is_instance_valid(cam.hab) or veh.eng: return
	if veh.id == "monoplace": cam.hab.oeil = cond.transform * (cond.sk.get_bone_global_pose(4).origin + Vector3(0, 0.10, -0.10)); return
	var o := cond.transform * (cond.sk.get_bone_global_pose(4).origin + Vector3(0, 0.13, -0.07)); cam.hab.guidon = true; cam.hab.oeil = o if not cam.hab.has_meta("yeux") else (cam.hab.oeil as Vector3).lerp(o, 1.0 - exp(-dt * 9.0)); cam.hab.set_meta("yeux", 1)
var auv: AuVolant
var dedans := false; # vue conducteur : son corps, sans la tête
func _dedans(o: bool) -> void:
	if o == dedans: return
	dedans = o
	cond.sk.set_bone_pose_scale(4, Vector3.ONE * (0.001 if o else 1.0))
	var om := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if o and cond.anim != "moto" else GeometryInstance3D.SHADOW_CASTING_SETTING_ON # dans un habitacle, son ombre ne se voit pas
	for m: MeshInstance3D in cond.sk.find_children("*", "MeshInstance3D", true, false): if not cond.poils.has(m): m.cast_shadow = om
func _mains(v: Vehicule, cond_: Perso = null) -> void: ## mains sur le guidon ou le volant, pieds sur les repose-pieds
	if v.eng: v.eng.tenir(cond_ if cond_ else self.cond, get_process_delta_time()); return
	var cond: Perso = cond_ if cond_ else self.cond; var d := v.d; var o := cond.position; var k := cond.scale.x; var guidon: bool = v.genre in ["moto", "quad", "motovolante"]
	for s: float in [-1.0, 1.0]:
		var n := "mainD" if s > 0.0 else "mainG"
		if d.has("volant"):
			var B := Basis(Vector3.RIGHT, -float(d.volant.t)) * Basis(Vector3.BACK, (cam.hab.ang if cond == self.cond and cam.mode == 2 and is_instance_valid(cam.hab) and cam.hab.vol else clampf(-v.braq * 3.2, -1.2, 1.2)) * (0.8 if d.volant.y else 1.0)); var a := AuVolant.place(d.volant); var r: float = d.volant.r
			if cond.os: cond.tenir(n, AuVolant.jante(d.volant, s, a), B, v3(d.volant.p))
			else: cond.cibles[n] = (v3(d.volant.p) + B * Vector3(s * cos(a) * r, sin(a) * r, 0.03) - o) / k
		elif d.has("main"):
			var m := v3(d.main) if v.id != "ecume" or dedans else Vector3(0.165, 1.03, -0.01); var q := Vector3((0.0 if guidon else o.x) + s * m.x, m.y + 0.03, m.z + 0.03)
			var pr: Array = Modele.prise("ecume_ext" if v.id == "ecume" and not dedans else v.id).get("D" if s > 0.0 else "G", [])
			if cond.os and pr.size() > 0: cond.tenir(n, pr, Basis(Vector3(0, 0.92, 0.40).normalized(), -v.braq * 1.1) if d.has("pivot") else Basis.IDENTITY, v3(d.pivot) if d.has("pivot") else Vector3.ZERO); m = Vector3.INF
			if d.has("pivot"): var pv := v3(d.pivot); q = pv + Basis(Vector3(0, 0.92, 0.40).normalized(), -v.braq * 1.1) * (q - pv)
			if m != Vector3.INF: cond.cibles[n] = (q - o) / k
		if d.has("volant") and v.id != "monoplace" and v.id != "puce": # pieds sur les pédales : le droit passe de l'accélérateur au frein
			var S := v3(d.siege); var fr := smoothstep(0.05, 0.4, v.frein) if s > 0.0 else 0.0; var q := Vector3(S.x + (lerpf(0.125, 0.015, fr) if s > 0.0 else -0.115), S.y - (0.09 if v.id == "scarabee" else 0.15) + 0.03 * sin(fr * PI), S.z - 0.62 - (0.035 * maxf(clampf(v.gaz, 0.0, 1.0) * (1.0 - fr), fr * v.frein) if s > 0.0 else 0.0)); cond.cibles["piedD" if s > 0.0 else "piedG"] = (q - o) / k
		if d.has("pied"): var p := v3(d.pied) if v.dr == null else v.dr.repose(v3(d.pied), s, k); cond.cibles["piedD" if s > 0.0 else "piedG"] = (Vector3((0.0 if guidon else o.x) + s * p.x, p.y + 0.07, p.z) - o) / k
	if v.eng == null: _vivre(v, cond)
func _vivre(v: Vehicule, c: Perso) -> void: ## le corps répond à la machine : virage, freinage, vitesse, pente, bosses
	var dt := minf(get_process_delta_time(), 0.05); var P: Dictionary = c.param; var B := v.global_basis; var mo := c.anim == "moto"; var s := absf(v.vit); var la := v.dir * minf(s / 9.0, 1.0)
	if v.genre in ["moto", "motovolante"]: la = clampf(atan2(-B.x.y, maxf(B.y.y, 0.1)) * 1.25 + v.dir * 0.35 * minf(s / 9.0, 1.0), -1.0, 1.0)
	elif v.genre == "avion": la = clampf(v.dir * 0.8 - B.x.y * 0.5, -1.0, 1.0)
	elif mo: la *= 0.8
	P["lat"] = lerpf(P.get("lat", 0.0), la, 1.0 - exp(-dt * (7.0 if mo else 4.0))); if not mo: c.param = P; return
	var air := v.genre == "moto" and v.air > 0.08; var tape := 0.0; for i in v.comp.size(): tape = maxf(tape, absf(v.comp[i] - float(v.get_meta("cp%d" % i, v.comp[i])))); v.set_meta("cp%d" % i, v.comp[i])
	var le := 1.0 if air else clampf(tape * 9.0 + (0.45 if v.surface > 0 and s > 6.0 else 0.0), 0.0, 1.0)
	for q: Array in [["genou", P.lat, 9.0], ["tuck", smoothstep(16.0, 50.0, s) * (0.35 + 0.65 * v.gaz) * (1.0 - v.frein) * (1.0 - 0.5 * absf(float(P.lat))), 3.0], ["frein", v.frein * minf(s / 6.0, 1.0) * float(v.vit > 0.0), 8.0], ["leve", le, 10.0 if le > float(P.get("leve", 0.0)) else 3.5], ["pente", asin(clampf(-B.z.y, -1.0, 1.0)), 5.0]]: P[q[0]] = lerpf(P.get(q[0], 0.0), q[1], 1.0 - exp(-dt * q[2]))
	P["plane"] = v.dr.plane if v.dr else 0.0; c.param = P
func _pilotes(dt: float) -> void: ## les adversaires à moto bougent aussi, quand ils sont assez près pour qu'on les voie
	for i in range(pil.size() - 1, -1, -1):
		var v: Variant = pil[i]
		if not is_instance_valid(v): pil.remove_at(i); continue
		if (v as Vehicule).global_position.distance_squared_to(cam.global_position) < 2500.0 and v.has_meta("pilote"): var c: Perso = v.get_meta("pilote"); _mains(v, c); c.maj(dt)
var pil: Array = []
func descendre() -> void:
	var v := veh
	if v == null: return
	if v.eng: # l'engin s'accroupit, se pose ou s'arrête d'abord
		var q := v.eng.sortie(); if q == "attends": sort_t = 5.0; return
		if q != "": _message(q); return
	var lance := v.linear_velocity.length() > 5.0
	if lance and not (v.genre in ["voiture", "moto", "quad", "motovolante", "traineau", "vis"] and v.au_sol > 0): _message("Ralentis pour descendre"); return
	if lance: _message("" if emb.demander_saut() else "Appuie encore pour sauter en marche"); return
	var gp := v.global_position
	if (v.genre in ["avion", "helico"] or v.en_vol) and gp.y - maxf(World.height(gp.x, gp.z), World.water_y(gp.x, gp.z)) > 4.5 and v.au_sol == 0: _message("Pose-toi pour descendre"); return
	if v.linear_velocity.length() < 5.0 and not v.en_vol: emb.descendre(); return
	var w: float = v.d.la * 0.5 + (0.55 if v.genre != "marcheur" else 2.6); var s := v3(v.d.siege); var es := v.get_world_3d().direct_space_state; var q := v.global_transform * Vector3(-w, 0.3, s.z)
	for x: float in [-w, w]:
		var r := PhysicsRayQueryParameters3D.create(v.global_transform * Vector3(0, 1.1, s.z), v.global_transform * Vector3(x * 1.25, 1.1, s.z), 1)
		if es.intersect_ray(r).is_empty(): q = v.global_transform * Vector3(x, 0.3, s.z); break
	if not souterrain(q): q.y = maxf(q.y, World.height(q.x, q.z) + 0.05)
	_quitter(v, q, cap_de(v))
	if Sons.I: Sons.I.jouer("porte")
func _quitter(v: Vehicule, q: Vector3, yaw: float, doux := false) -> void:
	if emb.actif(): emb.oublier()
	sort_t = 0.0; veh = null; v.joueur = false; v.gaz = 0.0; v.frein = 0.0; v.dir = 0.0; v.main = 1.0; v.monte = 0.0; v.tang = 0.0
	if cond.get_parent(): cond.get_parent().remove_child(cond)
	joueur.visible = true; joueur.process_mode = Node.PROCESS_MODE_INHERIT; joueur.collision_layer = 4; joueur.forme.disabled = false; main.sol.foyers.append(joueur); joueur.placer(q, yaw); effets.phares(null, 0.0, 1.0)
	if doux: camera_pieton()
	else: cam.mode = mode_pied; cam.suivre(joueur)
func replacer() -> void: ## remet sur la route la plus proche
	if ent.occupe(): return
	if piste.actif:
		await hud.fondu(1.0, 0.12)
		if piste.actif: piste.recommencer(); await get_tree().create_timer(0.1).timeout
		hud.fondu(0.0, 0.2); return
	if veh and courses.etat in ["", "course"]: veh.reparer(); ent.depanne(veh)
	if courses.etat == "course": courses.replacer(); return
	if courses.etat != "": return
	var p := pos(); var yaw := cap(); await hud.fondu(1.0, 0.15)
	if veh and veh.genre in ["bateau", "sousmarin"]:
		var e := eau_proche(p)
		if e != Vector3.INF: p = e
	else:
		var r := Reseau.pres(p)
		if r.has("p"): var d: Vector3 = r.dir; d = d if d.dot(Basis(Vector3.UP, yaw) * Vector3.FORWARD) >= 0.0 else -d; p = r.p + Vector3.UP * 0.7; yaw = atan2(-d.x, -d.z)
	main.sol.force(p)
	if veh: veh.poser(p, yaw); veh.immerge = 0.0
	else: joueur.placer(p, yaw)
	cam.coupe = true; await get_tree().create_timer(0.1).timeout; hud.fondu(0.0, 0.25)
func ejecter(p: Vector3, _d: Vector3) -> void: foule.ajouter(p, pos() + Vector3(0.1, 0, 0.1)) ## le conducteur s'en va
func _message(s: String) -> void: hud.sous.text = s; t_msg = 2.2
func itineraire(p: Vector3) -> void: but = p; gps = Reseau.chemin(pos(), p) if p != Vector3.INF else PackedVector3Array(); gt = 0.0
func temps_icone() -> String:
	var a: Atmos = main.atmos; var p := pos()
	if a.rain > 0.25: return "neige" if World.biome(p.x, p.z) == 3 else ("orage" if a.storm > 0.6 else "pluie")
	if a.cover > 0.68: return "nuage"
	return "lune" if a.tod < 6.2 or a.tod > 20.2 else "soleil"
func proche() -> Vehicule: ## véhicule à portée de Rato
	var b: Vehicule = null; var d := 2.7 if joueur.nage else 1.9; # dans l'eau, la houle écarte sans cesse Rato du bateau
	var L: Array = [mien]
	for m: Node in autres: if m.has_method("vehicules"): L.append_array(m.vehicules())
	for v: Variant in L:
		if not is_instance_valid(v): continue
		var q: Vector3 = v.global_transform.affine_inverse() * (joueur.global_position + Vector3.UP * 0.5); var e := Vector3(maxf(absf(q.x) - v.d.la * 0.5, 0.0), maxf(absf(q.y - v.d.h * 0.5) - v.d.h * 0.5, 0.0), maxf(absf(q.z) - v.d.l * 0.5, 0.0)).length()
		if e < d: d = e; b = v
	return b
func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: Cmd.regard += e.relative * 0.0021 * float(Sauve.d.reglages.sensi)
	elif e is InputEventMouseButton and e.pressed and libre and not Cmd.tactile and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: souris(true)
func _physics_process(_dt: float) -> void:
	var at: Atmos = main.atmos; Avaries.vent = Vector3(at.wdir.x, 0, at.wdir.y).normalized() * (1.2 + 2.0 * at.cover + 8.0 * at.storm)
	Vehicule.solide = courses.etat != ""; if Vehicule.solide and _ral and _ral.is_running(): _ral.kill(); Engine.time_scale = 1.0
	if not is_instance_valid(veh): return
	if libre and not emb.geste() and not ent.occupe(): Cmd.vehicule(veh)
	vites.append(veh.linear_velocity); if vites.size() > 10: vites.pop_front()
	veh.mouille = main.atmos.rain; Sols.hum = main.atmos.hum
func _process(dt: float) -> void:
	if veh and not is_instance_valid(veh): veh = null
	if veh:
		Conduite.vibrer(veh, dt); _dedans(cam.mode == 2 and not emb.geste() and (veh.d.has("volant") or veh.d.has("main") or veh.eng != null)); _mains(veh); auv.maj(veh, cond, dt); cond.maj(dt); _yeux(dt); cond.visible = (cam.mode != 2 or dedans) and not emb.geste(); var nu: bool = main.atmos.nightf > 0.25 or main.atmos.rain > 0.45 or (veh.genre == "sousmarin" and veh.global_position.y < -16.0); var on := nu if phares_m < 0 else phares_m == 1; veh.m.feu = move_toward(veh.m.feu, 1.0 if on else 0.0, dt * 5.0); effets.phares(veh, maxf(main.atmos.nightf, smoothstep(-14.0, -60.0, veh.global_position.y)), dt)
		if not piste.actif: Sauve.d.stats.km += veh.linear_velocity.length() * dt * 0.001; Sauve.d.stats.vmax = maxf(Sauve.d.stats.vmax, absf(veh.vit) * 3.6); Sauve.note()
		if veh.immerge > 2.6 and veh.genre in ["voiture", "quad", "moto", "attelage"]: veh.immerge = 0.0; hud.annonce("Véhicule repêché", "", "ancre", UI.ACCENT); replacer()
	elif joueur.nage or effets.ph.visible: effets.torche(joueur.global_position + Vector3.UP * 0.9, -cam.global_basis.z, joueur.nage and joueur.global_position.y < -14.0, dt)
	if pil.size() > 0: _pilotes(dt)
	if sort_t > 0.0: # Rato attend de pouvoir descendre ; accélérer annule
		sort_t -= dt; if veh == null or veh.eng == null or veh.gaz > 0.3 or veh.monte > 0.3: sort_t = 0.0
		elif veh.eng.pret(): sort_t = 0.0; descendre()
	emb.maj(dt)
	if libre: _touches()
	else: cam.arriere = false
	Mes.deb()
	inter.maj(dt)
	for m: Node in autres: if not inter.actif or m == foule: m.maj(dt); Mes.fin(m.get_script().get_global_name())
	gt += dt
	if but != Vector3.INF:
		var p := pos()
		if Vector2(p.x - but.x, p.z - but.z).length() < 22.0: hud.annonce("Tu es arrivé", "", "epingle", UI.VIOLET); itineraire(Vector3.INF)
		elif gt > 1.0 and gps.size() > 2:
			gt = 0.0; var i := Reseau.proche(gps, p)
			if gps[i].distance_to(p) > 70.0: gps = Reseau.chemin(p, but)
			elif i > 0: gps = gps.slice(i)
	t_msg -= dt
	if t_msg < 0.0 and hud.sous.text != "": hud.sous.text = ""
	Mes.deb(); hud.maj(dt); Mes.fin("hud")
	if not occupe and float(Sauve.d.heure) > 20.0 and main.atmos.tod < 4.0: Sauve.d["jours"] = int(Sauve.d.get("jours", 0)) + 1; _saison() # minuit passé
	if not occupe: Sauve.d.heure = main.atmos.tod; Sauve.note() # l'écran titre et les courses imposent leur propre heure
	t_sauve += dt
	if t_sauve > 60.0: t_sauve = 0.0; Sauve.ecrire()
	if tactile: tactile.maj()
func _touches() -> void:
	cam.arriere = Input.is_action_pressed("arriere")
	if piste.actif: piste.touches(); _vues(); return
	var c: Vehicule = null; var le := {}; var peut_voler: bool = veh != null and veh.c.vol and veh.genre != "motovolante"
	if emb.actif():
		hud.proposer("", ""); if Input.is_action_just_pressed("action") and Engine.get_process_frames() - menu.ferme_f >= 3: emb.passer()
		return
	if inter.actif: _touches_salle(); return
	if veh == null: c = proche() if not joueur.occupe() else null; le = joueur.echelle_pres() if not c else {}; hud.proposer("E", ("Conduire · " + str(c.c.nom)) if c else (("Descendre par l’échelle" if le.haut else "Monter à l’échelle") if le else ""))
	elif peut_voler and veh.linear_velocity.length() < 60.0: hud.proposer("F", "Décoller" if not veh.en_vol else "Rouler")
	elif veh and veh.eng and veh.eng.invite() != "": hud.proposer("F", veh.eng.invite())
	else: hud.proposer("", "")
	var lieu := _activite(peut_voler)
	if ent.occupe() and ent.tache != "plein": hud.proposer("", ""); return
	if lieu == "" and veh:
		var sv := ent.invite(veh)
		if sv != "": hud.proposer("T", sv)
	else: ent.geste = ""
	if Engine.get_process_frames() - menu.ferme_f < 3: return # la touche qui vient de fermer un menu ne doit pas en rouvrir un
	if Input.is_action_just_pressed("garage"): menu.entrer_garage(); return
	if Input.is_action_just_pressed("carte"): hud.carte(); return
	if Input.is_action_just_pressed("menu"): menu.ouvrir("pause"); return
	if Input.is_action_just_pressed("action"):
		if lieu != "": _entrer(lieu)
		elif veh and ent.occupe(): pass
		elif veh: descendre()
		elif c:
			if joueur.basse > 0: joueur.baisser(0)
			if c.dr and c.dr.couche != 0.0: c.dr.relever(); await get_tree().create_timer(0.95).timeout; if veh or emb.actif() or not is_instance_valid(c): return
			emb.monter(c)
		elif le: joueur.esc.echelle(le.e, le.haut)
	if Input.is_action_just_pressed("service") and veh: ent.agir(veh)
	_vues()
	if Input.is_action_just_pressed("reset") and not (veh == null and joueur.occupe()): replacer()
func _vues() -> void: ## touches qui marchent partout, même pendant un essai sur piste
	if Input.is_action_just_pressed("camera"): cam.mode = (cam.mode + 1) % 3; cam.coupe = true
	if Input.is_action_just_pressed("phares") and veh: phares_m = 0 if veh.m.feu > 0.5 else 1
	if Input.is_action_just_pressed("voler") and veh:
		if veh.c.vol and veh.genre != "motovolante": veh.voler(not veh.en_vol)
		elif veh.eng: veh.eng.action()
func _touches_salle() -> void: ## dans un intérieur : sortir, jouer, regarder
	var q: Array = inter.invite() if not joueur.occupe() else []; hud.proposer(q[0] if q else "", q[1] if q else "")
	if Engine.get_process_frames() - menu.ferme_f < 3: return
	if Input.is_action_just_pressed("menu"): menu.ouvrir("pause"); return
	if Input.is_action_just_pressed("action") and q: inter.agir(q[2]); return
	if Input.is_action_just_pressed("camera"): cam.mode = (cam.mode + 1) % 3; cam.coupe = true
func _activite(peut_voler: bool) -> String: ## départ de course ou porte du garage à portée : renvoie son nom
	if courses.etat != "" or occupe: return ""
	if veh == null: var po: Array = inter.porte_pres(pos()); if not po.is_empty(): hud.proposer("E", "Entrer · " + str(po[5])); return "salle"
	var p := pos(); var g: Array = Lieux.mon().garage.door; var d := Vector2(p.x - float(g[0]), p.z - float(g[2])).length(); var lent := veh == null or veh.linear_velocity.length() < 22.0
	var ex := explo.chercher(p); if ex != "": hud.proposer("E", ex); return "explo"
	if d > 16.0: porte_ok = true
	if d < 7.0 and porte_ok and lent and absf(p.y - float(g[1])) < 6.0: porte_ok = false; menu.entrer_garage(); return ""
	if d < 16.0 and lent and not peut_voler: hud.proposer("E", "Entrer au garage"); return "garage"
	if not lent: return ""
	for m: Array in courses.marques:
		var q: Vector3 = m[1]; if Vector2(p.x - q.x, p.z - q.z).length() < 13.0 and absf(p.y - q.y) < (12.0 if Courses.trace(m[0]).g != "air" else 90.0): hud.proposer("E", Courses.C[m[0]].nom); return m[0]
	return ""
func _entrer(l: String) -> void:
	if l == "garage": menu.entrer_garage(); return
	if l == "explo": explo.agir(); return
	if l == "salle": inter.entrer(inter.porte_pres(pos())); return
	menu.c_id = l; menu.c_vid = ""; menu.ouvrir("courses")
func _notification(q: int) -> void:
	if q == NOTIFICATION_WM_CLOSE_REQUEST or q == NOTIFICATION_APPLICATION_PAUSED or q == NOTIFICATION_APPLICATION_FOCUS_OUT: Sauve.ecrire()
