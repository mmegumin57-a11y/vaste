class_name Menu extends CanvasLayer
## Tous les menus : titre, garage (accueil, véhicules, atelier, Rato, invocation, boutique), courses, carte, statistiques, réglages, pause.
const COUL := ["b3121a", "d8320c", "e8720c", "f0b010", "f4e04a", "63a50c", "1c7a3c", "0c7a6a", "18a8c0", "1f6fd8", "14306e", "3a2a9a", "7a2ab0", "c8389a", "f08ab0", "6a3a1c", "c8a878", "e8e6de", "f4f4f4", "a8acb2", "5a5e64", "2c3036", "101114", "0a1018"]
const NEONS := ["ff2a3a", "ff7a18", "ffd23a", "4aff5a", "24f0d0", "2a9aff", "7a4aff", "ff3ac8", "f4f8ff"]
const FIN := [["Verni", 0.0, 0.0, 0.0, 0.0], ["Métallisé", 0.65, 0.0, 0.0, 0.0], ["Nacré", 0.45, 0.0, 1.0, 0.0], ["Satiné", 0.35, 0.5, 0.0, 0.0], ["Mat", 0.1, 1.0, 0.0, 0.0], ["Chrome", 1.0, 0.0, 0.0, 0.0], ["Usé", 0.1, 0.55, 0.0, 1.0]]
const PHARES := ["ffd070", "ffb040", "bcd8ff", "78a8ff", "b48cff", "ff9ad0", "9affc0"]
const PAGES := ["fins", "stickers", "sticker", "formes", "creations", "plaque", "klaxon"] # sous-pages de l'atelier où rien ne s'achète
const PERF := [["moteur", "Moteur", "vitesse", "Puissance et vitesse de pointe"], ["pneus", "Pneus", "pneu", "Adhérence en virage"], ["freins", "Freins", "frein", "Distance de freinage"], ["turbo", "Nitro", "eclair", "À installer, puis recharge plus vite"]]
const LIEUX := [["Garage Hélios", "garage", [100, 402, PI], 0], ["Port-Solane", "boutique", [430, 2560, 0.0], 1], ["Vieux-Port", "ancre", [60, 2700, PI], 1], ["Circuit de la Cala", "drapeau", [2470, 2140, 0.6], 6], ["Lac des Brumes", "brume", [-1500, 90, 1.4], 4], ["Académie des Étoiles", "etoile", [-2500, -420, 1.1], 4], ["Arbre-Soleil", "soleil", [980, -1600, 0.4], 5], ["Col de la Couronne", "neige", [-1024, -1980, 0.0], 3], ["Île de Nacre", "drapeau", [-130, 3560, 0.0], 6], ["Village de Cimeblanche", "neige", [62, -2350, 0.6], 3], ["Station de Cimeblanche", "neige", [-634, -2700, 1.2], 3], ["Pyramides", "etoile", [2140, 698, -2.9], 2], ["Arkaïne", "etoile", [3084, 107, -1.3], 2], ["Grand Canyon", "vitesse", [3060, -371, -0.8], 2], ["Mer de sable", "pneu", [2740, 1270, 0.8], 2], ["Cratère Ardent", "eclair", [2890, -2560, 0.3], 8], ["Jungle de Sélène", "moto", [-2100, 1500, 0.0], 7], ["Aérodrome", "avion", [800, 1262, -1.22], 0], ["Casino du Grand Soleil", "credit", [640, 2990, 0.0], 1], ["Stade des Sept Étoiles", "drapeau", [1185, 2500, -1.6], 1], ["Val des Pétales", "soleil", [-578, -3892, 0.6], 4], ["Landes et château du Loch", "brume", [-4620, -400, 0.6], 5], ["Piste du Record", "vitesse", [4600, 700, 0.0], 2], ["Port-Basalte", "eclair", [3537, -4900, 0.0], 8], ["Rizières et village flottant", "soleil", [4400, 2800, 0.0], 6], ["Village des pêcheurs", "ancre", [-4950, 2250, 0.0], 7], ["Thalassa, la cité engloutie", "ancre", [2060, 3410, PI], 6, -20.0], ["Chutes de Thalassa", "ancre", [2060, 3960, 0.0], 6, -170.0], ["Trou bleu et sa grotte", "ancre", [3240, 3462, PI], 6, -14.0], ["Station Abysse", "ancre", [2842, 3842, 0.86], 6, -128.0]] # quatre valeurs : à terre ; une cinquième : profondeur, on y va en sous-marin
var jeu: Node
var G: Garage
var R: Control
var flou: ColorRect
var voile: ColorRect
var page := ""
var pile: Array = []
var dans := false # dans le garage
var ouvert := false
var sel := ""
var filtre := 0
var c_id := "cala"
var c_niv := 1
var c_vid := ""
var ban := 0
var onglet := 0
var suite := {} # atelier à rouvrir après un essai sur piste
var dernier := {} # dernier achat de l'atelier, annulable jusqu'à la sortie du garage : id, k, v, avant, code, paye, nom
var retour_ici := [] # position avant la téléportation au garage
var occupe := false
var carte: CarteVue
var saute := false
signal touche

func _ready() -> void:
	layer = 9; process_mode = Node.PROCESS_MODE_ALWAYS; flou = ColorRect.new(); flou.material = UI.flou(); flou.color = Color(0.04, 0.05, 0.07, 0.55); UI.plein(flou); flou.visible = false; add_child(flou)
	R = UI.plein(Control.new()); R.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(R); voile = ColorRect.new(); voile.color = Color(0, 0, 0, 0); voile.mouse_filter = Control.MOUSE_FILTER_IGNORE; UI.plein(voile); add_child(voile)
func fondu(a: float, d := 0.25) -> void: var w := create_tween(); w.tween_property(voile, "color:a", a, d); await w.finished
func bas() -> bool: return R.size.y < 700.0 # écran de téléphone

# --- écran titre ---
const LAC := [Vector3(-1510.0, 79.0, 435.0), Vector3(-2000.0, 195.0, 900.0)] # la route longe le lac, l’Académie en face
const ACADEMIE := Vector3(-2766.0, 90.0, -260.0)
var dialogue: Control; var b_passer: Button
var ferme_f := -9 # image où le menu s’est fermé
var heure_t := 18.15
var vedette: Vehicule
const PLANS := [6.5, 5.5, 5.0, 6.0, 5.0] # durée de chaque plan de l'écran-titre
var tour: PackedVector3Array # route du lac, un point tous les deux mètres
var piste_t := 0.0 # mètres parcourus
func _sur_tour(m: float) -> Vector3: var f := clampf(m * 0.5, 0.0, tour.size() - 1.01); var i := int(f); return tour[i].lerp(tour[i + 1], f - i)
func _cap_tour(m: float) -> Vector3: var d := _sur_tour(m + 5.0) - _sur_tour(m - 5.0); return d.normalized() if d.length() > 0.1 else Vector3.FORWARD
func _rouler(dt: float) -> void: ## la voiture suit la route du lac, à droite, et braque dans les virages
	var v := 25.0; piste_t += v * dt; if piste_t > tour.size() * 2.0 - 60.0: piste_t = 12.0
	var d := _cap_tour(piste_t); var r := d.cross(Vector3.UP).normalized(); var q := _cap_tour(piste_t + 14.0); var p := _sur_tour(piste_t) + r * 2.2; var w := vedette.get_world_3d().direct_space_state; var H: Array[Vector3] = [] # posée sur la chaussée, dévers compris
	for o: Vector3 in [d * 1.35, d * -1.35, r * 0.8, r * -0.8]: var t := w.intersect_ray(PhysicsRayQueryParameters3D.create(p + o + Vector3.UP * 2.5, p + o + Vector3.DOWN * 2.5, 1, [vedette.get_rid()])); H.append(t.position if t.has("position") else p + o)
	p = (H[0] + H[1] + H[2] + H[3]) * 0.25; var av := (H[0] - H[1]).normalized(); var ht := (H[2] - H[3]).cross(av).normalized(); vedette.global_transform = Transform3D(Basis.looking_at(av, ht), p); for i in vedette.comp.size(): vedette.comp[i] = vedette.det
	jeu._mains(vedette); vedette.vit = v; vedette.braq = clampf(-d.signed_angle_to(q, Vector3.UP) * 0.5, -0.4, 0.4); for i in vedette.rot.size(): vedette.rot[i] += v * dt / vedette.wr[i]
func _plan(n: int, k: float, pose: Transform3D, cam: Camera3D) -> void: ## une caméra par plan, comme à la télévision
	var p := vedette.global_position; var d := -vedette.global_basis.z; var r := vedette.global_basis.x; var c: Vector3; var o: Vector3; var f := 40.0; var u := ACADEMIE - p; u.y = 0.0; u = u.normalized(); var h := (d * 0.5 + u * 0.5).normalized() if d.dot(u) > -0.2 else d # entre la route et l’Académie
	match n:
		0: c = p - h * lerpf(12.5, 10.0, k) - r * lerpf(0.4, 1.8, k) + Vector3.UP * lerpf(2.6, 2.1, k); o = c + h * 100.0 + Vector3.UP * 2.0; f = 40.0 # poursuite, l'Académie au fond
		1: c = pose.origin; o = p + Vector3.UP * 0.7; f = clampf(620.0 / maxf(c.distance_to(p), 1.0), 16.0, 52.0) # bord de route : elle arrive et passe
		2: c = p + d * lerpf(6.2, 5.2, k) - r * lerpf(2.8, 1.6, k) + Vector3.UP * 0.85; o = p + Vector3.UP * 0.65; f = 46.0 # devant, au ras du sol
		3: c = p - h * lerpf(27.0, 17.0, k) + Vector3.UP * lerpf(13.0, 7.0, k); o = p + h * 22.0 + Vector3.UP * 3.0; f = 50.0 # vue du ciel
		_: c = p - d * lerpf(1.0, -0.4, k) - r * 2.7 + Vector3.UP * 0.62; o = p + d * 3.4 - r * 0.5 + Vector3.UP * 0.55; f = 58.0 # contre la roue
	if n != 4: c.y = maxf(c.y, World.height(c.x, c.z) + 0.8)
	cam.fov = f; cam.global_position = c; cam.look_at(o, Vector3.UP)
func _volet() -> void: ## plaque penchée qui traverse l'écran à chaque changement de plan
	var z := R.size; var P := Polygon2D.new(); var l := z.x * 0.62; var e := z.y * UI.PENTE; P.color = UI.ACCENT; P.polygon = PackedVector2Array([Vector2(e, 0), Vector2(l + e, 0), Vector2(l, z.y), Vector2(0, z.y)]); P.position.x = z.x * 1.1; R.add_child(P); R.move_child(P, 0)
	var w := P.create_tween(); w.tween_property(P, "position:x", -l - e - 40.0, 0.42).set_trans(Tween.TRANS_SINE); w.tween_callback(P.queue_free)
func titre() -> void: ## une supercar roule au bord du lac des Brumes, face à l'Académie, filmée sous plusieurs angles
	ouvert = true; page = "titre"; jeu.main_au_joueur(false); jeu.souris(false); jeu.hud.visible = false; jeu.occupe = true; voile.color.a = 1.0; var m: Node3D = jeu.main; m.atmos.tod = heure_t; m.meteo.imposer("brume", 1e6); m.meteo.brusque(); var cam: Camera3D = m.cam; cam.fixe = true; jeu.trafic.suspendre(true)
	tour = Reseau.lisse(Reseau.chemin(LAC[0], LAC[1]), 2.0); piste_t = 12.0
	m.sol.force(tour[6]); vedette = jeu.creer("aurion", tour[6] + Vector3.UP * 0.6, 0.0); vedette.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC; vedette.freeze = true; vedette.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; vedette.m.feu = 1.0; jeu._asseoir(vedette); jeu.cond.visible = true
	var t := UI.ombre(UI.texte("VASTE", 170 if not bas() else 112, 850), 0.30, 20); R.add_child(UI.fondu_bord(false, 380.0, 0.38)); R.add_child(UI.fondu_bord(true, 260.0, 0.60)); R.add_child(t); UI.ancre(t, Control.PRESET_TOP_LEFT, 64, 34 if not bas() else 16)
	var a := PanelContainer.new(); a.add_theme_stylebox_override("panel", UI.marges(UI.boite(UI.BLANC, 4), 30, 15)); a.mouse_filter = Control.MOUSE_FILTER_IGNORE; a.add_child(UI.texte("Appuie pour jouer", 28, 700, UI.NOIR)); R.add_child(a); UI.ancre(a, Control.PRESET_BOTTOM_LEFT, 74, -52); var w := a.create_tween().set_loops(); w.tween_property(a, "position:x", 10.0, 0.7).as_relative().set_trans(Tween.TRANS_SINE); w.tween_property(a, "position:x", -10.0, 0.7).as_relative().set_trans(Tween.TRANS_SINE)
	var ch: Chargement = m.charg if is_instance_valid(m.charg) else null; _rouler(0.0)
	for i in 50:
		_plan(0, 0.0, Transform3D(), cam); if ch: ch.avance(0.62 + 0.38 * i / 50.0)
		await get_tree().process_frame
	if ch: voile.color.a = 0.0; ch.finir()
	else: fondu(0.0, 1.0)
	var n := 0; var x := 0.0; var pose := Transform3D(); var volet := false
	while page == "titre":
		var dt := minf(get_process_delta_time(), 0.05); x += dt; _rouler(dt)
		if x > PLANS[n] - 0.21 and not volet: volet = true; _volet()
		if x > PLANS[n]:
			x = 0.0; volet = false; n = (n + 1) % PLANS.size()
			if n == 1: var q := piste_t + 78.0; var e := _cap_tour(q).cross(Vector3.UP).normalized(); pose.origin = _sur_tour(q) - e * 3.4 + Vector3.UP * 1.25
		_plan(n, x / PLANS[n], pose, cam)
		if appui_t and voile.color.a <= 0.6 and not is_instance_valid(ch): appui_t = false; _quitter_titre()
		await get_tree().process_frame
var appui_t := false # touché pendant l’ouverture : on part dès que l’image est visible
func _quitter_titre() -> void:
	if occupe: return
	if voile.color.a > 0.6 or is_instance_valid(jeu.main.charg): appui_t = true; return
	Sons.clic(); occupe = true; await fondu(1.0, 0.5); page = ""; _vide(); jeu.retirer(vedette); jeu.trafic.suspendre(false); jeu.main.atmos.tod = Sauve.d.heure; jeu.main.meteo.fixe = false; jeu.main.meteo.reste = 60.0; jeu.main.cam.fixe = false; ouvert = false; occupe = false; entrer_garage()

# --- ouverture et fermeture ---
func entrer_garage(p := "accueil") -> void: ## depuis le monde : fondu, monde en pause, hall
	if occupe or ouvert and dans: return
	occupe = true; jeu.occupe = true; jeu.main_au_joueur(false); jeu.souris(false); await fondu(1.0, 0.28)
	var re: bool = jeu.piste.actif
	if re: jeu.piste.finir()
	else: var v: Vehicule = jeu.veh if is_instance_valid(jeu.veh) else null; retour_ici = [jeu.pos(), jeu.cap(), v != null]; dernier = {}
	jeu.hud.visible = false; get_tree().paused = true; jeu.main.monde(false); G = jeu.hall(); G.ouvrir(); dans = true; ouvert = true; pile.clear(); flou.visible = false
	if re and Sauve.d.poss.has(suite.get("sel", "")): _reprendre()
	else: aller(p, false)
	for i in 3: await get_tree().process_frame
	occupe = false; fondu(0.0, 0.45)
	if not Sauve.alerte.is_empty(): _bulle(Sauve.alerte[0], Sauve.alerte[1], "info", UI.ORANGE, 7.0); Sauve.alerte = []
func essayer_piste() -> void: ## emmène la pièce choisie sur le circuit, sans la payer ; entrer_garage() ramène exactement ici
	if occupe or essai.is_empty(): return
	occupe = true; Sauve.ecrire(); suite = {"sel": sel, "onglet": onglet, "rayon": rayon, "champ": champ, "pile": pile.duplicate(), "essai": essai.merged({"muet": false, "avant": false}, true)}; await fondu(1.0, 0.18); _vide(); G.fermer(); jeu.main.monde(true); get_tree().paused = false; dans = false; ouvert = false; page = ""; jeu.hud.visible = true
	jeu.piste.lancer(sel, essai); essai = {}; jeu.cam.make_current(); jeu.cam.fixe = false; jeu.cam.coupe = true; jeu.main_au_joueur(true); for i in 6: await get_tree().process_frame
	occupe = false; fondu(0.0, 0.3)
func _reprendre() -> void: ## retour d'essai : même page, même pièce prête à acheter
	sel = suite.sel; onglet = suite.onglet; rayon = suite.rayon; champ = suite.champ; pile = suite.pile; essai = suite.essai; page = "atelier"; _vide(); _p_atelier()
func sortir_garage(ici := false) -> void: ## vers le monde, au volant du véhicule choisi
	if occupe: return
	occupe = true; dernier = {}; await fondu(1.0, 0.25); _vide(); G.fermer(); jeu.main.monde(true); jeu.joueur.visible = jeu.veh == null; get_tree().paused = false; dans = false; ouvert = false; page = ""; jeu.hud.visible = true; jeu.occupe = false
	var id: String = Sauve.d.actif; var d := place(id); var p: Vector3 = d[0]; var y: float = d[1]
	var vol := false; if ici and not retour_ici.is_empty(): d = jeu.endroit(id, retour_ici[0], retour_ici[1]); p = d[0]; y = d[1]; vol = d[2]
	Entretien.au_garage(id); jeu.main.sol.force(p); var nv: Vehicule = jeu.mettre_au_volant(id, p, y)
	if vol: nv.linear_velocity = -nv.global_basis.z * 75.0; nv.spool = 0.8
	jeu.cam.make_current(); jeu.cam.fixe = false; jeu.cam.coupe = true; jeu.main_au_joueur(true)
	for i in 6: await get_tree().process_frame
	occupe = false; fondu(0.0, 0.5); Sauve.ecrire()
static func place(id: String) -> Array: ## où livrer un véhicule : [position, cap]
	var J := Lieux.mon(); var g: String = Catalogue.fiche(id).genre
	if g in ["bateau", "sousmarin"]: var b: Array = J.berths[1]; return [Vector3(b[0], 0.4, float(b[2]) + 14.0), PI]
	if g == "avion": var a: Array = J.piste.a; var x: Array = J.piste.x; return [Vector3(float(a[0]) + x[0] * 60.0, float(a[1]) + 0.6, float(a[2]) + x[2] * 60.0), atan2(-float(x[0]), -float(x[2]))]
	if g == "helico": var h: Array = J.garage.heli; return [Vector3(h[0], float(h[1]) + 0.6, h[2]), PI]
	var s: Array = J.garage.spawn; return [Vector3(s[0], float(s[1]) + 0.6, s[2]), PI]
func ouvrir(p: String) -> void: ## dans le monde : pause et fond flouté
	if occupe or ouvert: return
	ouvert = true; dans = false; jeu.main_au_joueur(false); jeu.souris(false); jeu.hud.visible = false; if jeu.courses.etat != "": jeu.courses.hud.visible = false
	get_tree().paused = true; flou.visible = true; flou.modulate.a = 0.0; create_tween().tween_property(flou, "modulate:a", 1.0, 0.18); pile.clear(); aller(p, false)
func fermer() -> void:
	if not ouvert or dans or occupe: return
	ouvert = false; ferme_f = Engine.get_process_frames(); _vide(); page = ""; flou.visible = false; get_tree().paused = false; jeu.hud.visible = true; jeu.courses.hud.visible = true; jeu.main_au_joueur(not jeu.courses.etat in ["feux", "arrivee"]); Sauve.ecrire()
func _vide() -> void:
	if vu != "" and not essaie: vu = ""; if is_instance_valid(G) and G.rato: jeu.habiller_rato(G.rato) # il repose le vêtement essayé
	essaie = false
	carte = null
	for c in R.get_children(): R.remove_child(c); c.queue_free()
func aller(p: String, empiler := true) -> void:
	if empiler and page != "" and page != p: pile.append(page)
	if G and G.modele: G.modele.deco_vif = false
	essai = {}; if p != "atelier" or page != p: rayon = ""; champ = ""
	page = p; Sons.son("page", 0.45); _vide(); call("_p_" + p)
func retour() -> void:
	if occupe: return
	if page == "atelier" and rayon in ["sticker", "formes"]: Sons.son("page", 0.45); _page("stickers"); return
	if page == "atelier" and (rayon != "" or not essai.is_empty() and not essai.get("muet", false)): Sons.son("page", 0.45); rayon = ""; essai = {}; _rafraichir(); return # sous-page : on revient à la liste
	if not pile.is_empty(): page = ""; aller(pile.pop_back(), false)
	elif not dans: fermer()
	elif page != "accueil": aller("accueil", false)
func _input(e: InputEvent) -> void:
	if not ouvert: return
	if page == "titre":
		if e is InputEventMouseButton and e.pressed or e is InputEventScreenTouch and e.pressed or e is InputEventKey and e.pressed and not e.echo or e is InputEventJoypadButton and e.pressed: get_viewport().set_input_as_handled(); _quitter_titre()
		return
	if occupe:
		if e is InputEventMouseButton and e.pressed or e.is_action_pressed("saut") or e.is_action_pressed("ui_accept"):
			if e is InputEventMouseButton and is_instance_valid(b_passer) and b_passer.get_global_rect().grow(8.0).has_point(e.position): saute = true
			touche.emit()
		if e.is_action_pressed("menu"): saute = true; touche.emit()
		return
	if e.is_action_pressed("menu") or (e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_B):
		get_viewport().set_input_as_handled()
		if is_instance_valid(dialogue) and not dialogue.is_queued_for_deletion(): dialogue.queue_free()
		else: retour()
	elif e.is_action_pressed("carte") and page == "carte": get_viewport().set_input_as_handled(); retour()

# --- éléments communs ---
func _haut(t: String, sous := "", dos := true) -> void:
	var L := UI.ligne(16); if dos: L.add_child(UI.bouton("", "retour", retour, "verre", 56))
	var c := UI.colonne(-2, [UI.ombre(UI.texte(t, 36, 800))]); if sous != "": c.add_child(UI.ombre(UI.texte(sous, 18, 600, Color(1, 1, 1, 0.96)), 0.95, 12))
	c.alignment = BoxContainer.ALIGNMENT_CENTER; L.add_child(c); R.add_child(L); UI.ancre(L, Control.PRESET_TOP_LEFT, 30, 24); _monnaies()
func _monnaies() -> void:
	soldes = [UI.texte(Sauve.montant("credits"), 21, 700), UI.texte(Sauve.montant("eclats"), 21, 700)]; var p := UI.verre(24, 18, 9); p.add_child(UI.ligne(9, [UI.icone("credit", 26, UI.TEINTE.credit), soldes[0], UI.vide(8), UI.icone("eclat", 26, UI.TEINTE.eclat), soldes[1]])); R.add_child(p); UI.ancre(p, Control.PRESET_TOP_RIGHT, -30, 28)
func _zone() -> Control: ## surface qui fait tourner le plateau
	R.add_child(UI.fondu_bord(false, 190.0, 0.42)); R.add_child(UI.fondu_bord(true, 380.0, 0.62)); var z := UI.plein(Control.new()); z.mouse_filter = Control.MOUSE_FILTER_STOP; R.add_child(z); z.gui_input.connect(func(e: InputEvent) -> void:
		if page == "atelier" and rayon == "sticker": _glisser(e); return
		if e is InputEventMouseButton:
			if e.button_index == MOUSE_BUTTON_LEFT: G.glisse = e.pressed
			elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP: G.zoom = clampf(G.zoom - 0.06, 0.62, 1.25)
			elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN: G.zoom = clampf(G.zoom + 0.06, 0.62, 1.25)
		elif e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT: G.tourner(e.relative)
		elif e is InputEventMagnifyGesture: G.zoom = clampf(G.zoom / e.factor, 0.62, 1.25)); return z
func _identite(id: String, y: float, x := 36.0) -> void: ## nom, marque, étoiles, indice
	var f := Catalogue.fiche(id); var p := Sauve.perso(id); var ip := UI.verre(12, 11, 3, Color(1, 1, 1, 0.14)); ip.add_child(UI.texte("Indice %d" % roundi(Courses.indice(id, p)), 18, 700)); var l := UI.ligne(10, [UI.etoiles(f.etoiles, 24), UI.vide(2), ip]); if int(p.get("rang", 0)) > 0: var r := UI.verre(12, 11, 3, Color(UI.OR, 0.30)); r.add_child(UI.texte("Rang %d" % int(p.rang), 18, 700)); l.add_child(r)
	var c := UI.colonne(1, [l, UI.ombre(UI.texte(f.nom, 52 if not bas() else 42, 800), 0.6, 12), UI.ombre(UI.texte("%s · %s" % [f.marque, Catalogue.type(id)], 21, 500, Color(1, 1, 1, 0.80)))]); R.add_child(c); UI.ancre(c, Control.PRESET_BOTTOM_LEFT, x, y); UI.apparait(c, 14.0)
func _valeurs(id: String, p: Dictionary, tout := false) -> Array: ## performances réelles, améliorations et rang compris : [nom, texte, part de la barre, nombre, unité, décimales]
	var f := Catalogue.fiche(id); var v := Vehicule.valeurs(id, p); var mph: bool = Sauve.d.reglages.unite == "mph"; var M: Array = [["Vitesse", UI.vitesse(v.vmax), float(v.vmax) / 430.0, float(v.vmax) * (0.621371 if mph else 1.0), "mph" if mph else "km/h", 0], ["Accélération", "%d ch" % int(float(v.kw) * 1.36), sqrt(minf(float(v.kw) / float(f.kg), 1.0)), float(v.kw) * 1.36, "ch", 0], ["Adhérence", "%.2f g" % float(v.grip), float(v.grip) / 2.5, float(v.grip), "g", 2]]
	if not tout: M.append(["Tout-terrain", "", maxf(float(f.off), 0.04), 0.0, "", 0]); return M
	M.append(["Freinage", "+%d %%" % roundi((v.frein - 1.0) * 100.0), (v.frein - 1.0) / 0.21, v.frein * 100.0, "%", 0])
	if not Modele.atelier(id).is_empty(): var a := Vehicule.appui_pieces(p, float(f.off)); M.append(["Appui", "+%d %%" % roundi(a * 100.0), a / 0.18, a * 100.0, "%", 0])
	if Catalogue.nitro(id) > 0 or int(p.get("turbo", 0)) > 0: M.append(["Recharge nitro", "+%d %%" % roundi((v.turbo - 1.0) * 100.0), (v.turbo - 1.0) / 0.66, v.turbo * 100.0, "%", 0])
	return M
func _mesures(id: String, tout := false, avec := {}) -> Control: ## barres de performances ; avec : réglages essayés, la différence s'affiche en vert ou en rouge
	var L := UI.colonne(9 if not bas() else 5); var A := _valeurs(id, Sauve.perso(id), tout); var B := A if avec.is_empty() else _valeurs(id, avec, tout)
	for i in B.size():
		var q: Array = B[i]; var o: Array = A[i] if i < A.size() and A[i][0] == q[0] else [q[0], "", 0.0, 100.0, q[4], q[5]]; var e: float = q[3] - o[3]; var c := UI.VERT if e > 0.0 else UI.ROUGE; var t := UI.ligne(8, [UI.texte(q[0], 17, 600), UI.pousse()])
		var bouge := absf(e) > 0.004; if bouge and o[1] != "": t.add_child(UI.texte(String(o[1]).trim_suffix(" " + String(q[4])) + " →", 17, 500, UI.GRIS)) # avant → après
		t.add_child(UI.texte(q[1], 17, 700 if bouge else 500, c if bouge else UI.GRIS)); var g := UI.jauge(minf(q[2], o[2]), UI.BLANC, 268, 6); if q[2] <= 0.0 or o[2] <= 0.0: g.get_child(0).visible = minf(q[2], o[2]) > 0.0
		if absf(e) > 0.004: var d := Panel.new(); d.add_theme_stylebox_override("panel", UI.boite(c, 3)); d.mouse_filter = Control.MOUSE_FILTER_IGNORE; d.anchor_left = clampf(minf(q[2], o[2]), 0.0, 1.0); d.anchor_right = clampf(maxf(q[2], o[2]), 0.0, 1.0); d.anchor_bottom = 1.0; g.add_child(d)
		L.add_child(UI.colonne(5, [t, g]))
	return L

# --- accueil du garage ---
func _p_accueil() -> void:
	_zone(); sel = Sauve.d.actif; G.montrer(sel); G.cadrer("accueil"); var h: float = Sauve.d.heure; var t := UI.colonne(-2, [UI.ombre(UI.texte("Garage Hélios", 40 if not bas() else 30, 800)), UI.ombre(UI.texte("%02d:%02d  ·  Port-Solane" % [int(h), int(fmod(h, 1.0) * 60.0)], 19, 500, Color(1, 1, 1, 0.75)))]); R.add_child(t); UI.ancre(t, Control.PRESET_TOP_LEFT, 34, 24); _monnaies(); _identite(sel, -36, 400.0 if not bas() else 330.0)
	var om := TextureRect.new(); var ot := GradientTexture2D.new(); var og := Gradient.new(); og.set_color(0, Color(0, 0, 0, 0.80)); og.set_color(1, Color(0, 0, 0, 0.0)); ot.gradient = og; ot.width = 128; ot.height = 4; om.texture = ot; om.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; om.stretch_mode = TextureRect.STRETCH_SCALE; om.mouse_filter = Control.MOUSE_FILTER_IGNORE; om.set_anchors_preset(Control.PRESET_LEFT_WIDE); om.offset_right = 640; R.add_child(om); R.move_child(om, 2)
	var hl := clampf((R.size.y - (150.0 if not bas() else 100.0)) / 9.0, 46.0, 66.0); var L := UI.colonne(0); var i0 := 0
	for a: Array in [["Véhicules", "vehicules"], ["Atelier", "atelier"], ["Rato", "rato"], ["Invoquer", "invoquer"], ["Boutique", "boutique"], ["Courses", "courses"], ["Carte", "carte"], ["Stats", "stats"], ["Réglages", "reglages"]]:
		var e := UI.entree(a[0], func() -> void: aller(a[1]), hl); L.add_child(e); e.modulate.a = 0.0; var w := e.create_tween().set_parallel(); w.tween_property(e, "modulate:a", 1.0, 0.22).set_delay(0.03 * i0); if i0 == 0 and not Cmd.tactile: e.grab_focus.call_deferred()
		i0 += 1
	R.add_child(L); UI.ancre(L, Control.PRESET_TOP_LEFT, 34, 116 if not bas() else 84)
	var b := UI.bouton("Conduire", "volant", func() -> void: sortir_garage(), "plein", 72); var B := UI.colonne(10); B.alignment = BoxContainer.ALIGNMENT_END
	if retour_ici.size() > 0 and (retour_ici[0] as Vector3).distance_to(Vector3(100, 112, 402)) > 60.0: B.add_child(UI.bouton("Revenir où j’étais", "epingle", func() -> void: sortir_garage(true), "nuit", 54))
	B.add_child(b); R.add_child(B); UI.ancre(B, Control.PRESET_BOTTOM_RIGHT, -40, -36)
	var k := UI.bouton("Cadeau du jour" if not _recu() else "Cadeau reçu", "cadeau" if not _recu() else "coche", _cadeau, "or" if not _recu() else "verre", 54); R.add_child(k); UI.ancre(k, Control.PRESET_TOP_RIGHT, -34, 92)

# --- cadeau du jour : sept jours, le septième compte triple. Sauter un jour ne fait rien perdre.
const CADEAU := [3000, 160]
func _recu() -> bool: return String(Sauve.d.cadeau) == Time.get_date_string_from_system()
func _don(j: int) -> Array: var f := 3 if j == 6 else 1; return [int(CADEAU[0]) * f, int(CADEAU[1]) * f]
func _cadeau(vient := false) -> void: ## l'écran des sept jours ; vient : on vient juste de recevoir
	var n := int(Sauve.d.get("serie", 0)); var fait := _recu(); var j := (n - 1 if fait else n) % 7; if fait and n == 0: j = 0
	if is_instance_valid(dialogue): dialogue.queue_free()
	var F := ColorRect.new(); dialogue = F; F.color = Color(0, 0, 0, 0.55); UI.plein(F); F.mouse_filter = Control.MOUSE_FILTER_STOP; R.add_child(F)
	var b := bas(); var p := UI.verre(30, 30 if not b else 22, 26 if not b else 16, Color(0.065, 0.065, 0.07, 0.94 if not b else 1.0)); var c := UI.colonne(18 if not b else 10); p.add_child(c)
	var ti := UI.colonne(0, [UI.texte("Cadeau du jour", 34 if not b else 27, 800), UI.texte("Reviens demain pour le jour %d" % ((j + 1) % 7 + 1) if fait else "Jour %d sur 7. Le septième compte triple." % (j + 1), 19 if not b else 17, 500, Color(1, 1, 1, 0.86))]); c.add_child(ti)
	var l := UI.ligne(10 if not b else 8); c.add_child(l); var la := 128.0 if not b else 112.0
	for i in 7:
		var pris := i < j or i == j and fait; var auj := i == j; var d := _don(i); var fond := Color(UI.OR, 1.0) if auj and not fait else (Color(1, 1, 1, 0.13) if not pris else Color(1, 1, 1, 0.06)); var enc := UI.NOIR if auj and not fait else UI.BLANC
		var q := PanelContainer.new(); q.mouse_filter = Control.MOUSE_FILTER_IGNORE; q.custom_minimum_size = Vector2(la if i < 6 else la * 1.25, 196 if not b else 148); q.add_theme_stylebox_override("panel", UI.marges(UI.boite(fond, 22.0, 3.0 if auj and fait else 0.0, UI.OR), 10, 12 if not b else 8)); l.add_child(q)
		var tj := UI.texte("Jour %d" % (i + 1), 18 if not b else 16, 700, enc); var ic := UI.icone("coche" if pris else "cadeau", 44 if not b else 32, UI.VERT if pris else (enc if auj else (UI.OR if i == 6 else Color(1, 1, 1, 0.75)))); tj.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var g := UI.colonne(4 if not b else 1, [tj, UI.pousse(), ic, UI.pousse()]); ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		for z: Array in [["credit", d[0]], ["eclat", d[1]]]: var r := UI.ligne(5, [UI.icone(z[0], 19, enc if auj and not fait else UI.TEINTE[z[0]]), UI.texte(UI.nombre(z[1]), 18 if not b else 16, 700, enc)]); r.alignment = BoxContainer.ALIGNMENT_CENTER; g.add_child(r)
		q.add_child(g); if pris and not auj: q.modulate.a = 0.62
		if auj and vient: q.pivot_offset = q.custom_minimum_size * 0.5; q.scale = Vector2.ONE * 0.86; q.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(q, "scale", Vector2.ONE, 0.35)
	var fin := UI.ligne(12); c.add_child(fin); var x := UI.bouton("Fermer", "", func() -> void: F.queue_free(), "verre" if not fait else "plein", 58 if not b else 50); fin.add_child(UI.pousse()); fin.add_child(x)
	if not fait: var o := UI.bouton("Recevoir", "cadeau", _recevoir, "plein", 58 if not b else 50); fin.add_child(o); o.grab_focus.call_deferred()
	else: x.grab_focus.call_deferred()
	F.add_child(p); UI.ancre(p, Control.PRESET_CENTER); if not vient: UI.apparait(p, 0.0)
func _recevoir() -> void:
	if _recu(): return
	var n := int(Sauve.d.get("serie", 0)); var d := _don(n % 7); Sauve.d.serie = n + 1; Sauve.d.cadeau = Time.get_date_string_from_system(); Sauve.gagner(d[0], d[1]); Sons.son("credit", 0.8); Sauve.ecrire(); aller(page, false); _cadeau(true)
func _bulle(t: String, d: String, i: String, c := UI.ACCENT, duree := 2.6) -> void: ## annonce par-dessus les menus
	var p := UI.verre(26, 18, 12); var r := PanelContainer.new(); r.add_theme_stylebox_override("panel", UI.marges(UI.boite(c, 12), 8, 8)); r.add_child(UI.icone(i, 26)); var k := UI.colonne(0, [UI.texte(t, 21, 700)]); if d != "": k.add_child(UI.texte(d, 17, 500, UI.GRIS))
	p.add_child(UI.ligne(14, [r, k, UI.vide(6)])); add_child(p); UI.ancre(p, Control.PRESET_CENTER_TOP, 0, 26); UI.apparait(p, -20.0); var w := p.create_tween(); w.tween_interval(duree); w.tween_property(p, "modulate:a", 0.0, 0.3); w.tween_callback(p.queue_free)

# --- véhicules ---
const GENRES := [["Tous", []], ["Autos", ["voiture"]], ["Motos", ["moto", "quad", "motovolante"]], ["Eau", ["bateau", "sousmarin", "aeroglisseur"]], ["Air", ["avion", "helico", "motovolante", "jetpack", "soucoupe"]], ["Insolites", ["marcheur", "jetpack", "traineau", "attelage", "soucoupe", "vis", "motovolante"]]]
func _p_vehicules() -> void:
	_zone(); if sel == "": sel = Sauve.d.actif
	G.montrer(sel); G.cadrer("liste"); _haut("Véhicules", "%d sur %d" % [Sauve.d.poss.size(), Catalogue.V.size()]); var S := UI.segments(GENRES.map(func(q: Array) -> String: return q[0]), filtre, func(i: int) -> void: filtre = i; aller("vehicules", false), 46.0 if not bas() else 36.0); R.add_child(S); UI.ancre(S, Control.PRESET_CENTER_TOP, 0, 30)
	var L := UI.ligne(10); var ids: Array = Catalogue.V.keys().filter(func(q: String) -> bool: return filtre == 0 or Catalogue.fiche(q).genre in GENRES[filtre][1]); var P: Dictionary = Sauve.d.poss; ids.sort_custom(func(a: String, b: String) -> bool: return (1 if P.has(a) else 0) * 100 + Catalogue.fiche(a).etoiles * 10 > (1 if P.has(b) else 0) * 100 + Catalogue.fiche(b).etoiles * 10)
	for q: String in ids: L.add_child(_fiche(q, P.has(q), q == sel, func() -> void: sel = q; aller("vehicules", false)))
	var d := UI.defile(L, true); d.custom_minimum_size.y = 158; R.add_child(d); d.set_anchors_preset(Control.PRESET_BOTTOM_WIDE); d.offset_left = 30; d.offset_right = -30; d.offset_top = -180; d.offset_bottom = -22; d.set_deferred("scroll_horizontal", maxi(ids.find(sel) * 214 - 500, 0)); _identite(sel, -200)
	var m := UI.verre(24, 20, 16 if not bas() else 11); m.add_child(_mesures(sel)); R.add_child(m); UI.ancre(m, Control.PRESET_TOP_RIGHT, -30, 96 if not bas() else 88); var B := UI.ligne(12)
	if P.has(sel): B.add_child(UI.bouton("Atelier", "peinture", func() -> void: aller("atelier"), "verre", 62)); B.add_child(UI.bouton("Conduire", "volant", func() -> void: Sauve.d.actif = sel; Sauve.note(); sortir_garage(), "plein", 62))
	else: B.add_child(UI.bouton("Invoquer", "etoile", func() -> void: aller("invoquer"), "or", 62))
	R.add_child(B); UI.ancre(B, Control.PRESET_BOTTOM_RIGHT, -30, -200)
	if P.has(sel) and Sauve.d.actif != sel: Sauve.d.actif = sel; Sauve.note()
func _fiche(id: String, a: bool, choisi: bool, f: Callable, prix := "", l := 204.0, petit := false) -> Button: ## carte d'un véhicule
	var e: int = Catalogue.fiche(id).etoiles; var b := Button.new(); b.custom_minimum_size = Vector2(l, 152); b.focus_mode = Control.FOCUS_ALL; var c: Color = UI.RARE[e]; var n := UI.boite(Color(0.09, 0.10, 0.13, 0.80), 22, 3.0 if choisi else 1.0, UI.BLANC if choisi else Color(1, 1, 1, 0.12)); var h := n.duplicate(); h.bg_color = Color(0.15, 0.17, 0.21, 0.88)
	for k: String in ["normal", "disabled"]: b.add_theme_stylebox_override(k, n)
	for k: String in ["hover", "pressed"]: b.add_theme_stylebox_override(k, h)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new()); var g := TextureRect.new(); var gt := GradientTexture2D.new(); var gr := Gradient.new(); gr.set_color(0, Color(c, 0.0)); gr.set_color(1, Color(c, 0.42 if a or prix != "" else 0.15)); gt.gradient = gr; gt.fill_from = Vector2(0.5, 0.25); gt.fill_to = Vector2(0.5, 1.0); gt.width = 8; gt.height = 64; g.texture = gt; g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; g.stretch_mode = TextureRect.STRETCH_SCALE; g.mouse_filter = Control.MOUSE_FILTER_IGNORE; g.position = Vector2(4, 60); g.size = Vector2(l - 8, 70); b.add_child(g)
	var v := UI.vignette(id, l - 24, UI.BLANC if a or prix != "" else Color(0.36, 0.39, 0.46, 0.80)); v.custom_minimum_size = Vector2.ZERO; v.position = Vector2(12, 4); v.size = Vector2(l - 24, 98); b.add_child(v); var bas_ := Panel.new(); bas_.mouse_filter = Control.MOUSE_FILTER_IGNORE; bas_.add_theme_stylebox_override("panel", UI.boite(Color(c, 0.9 if a or prix != "" else 0.3), 2)); bas_.position = Vector2(20, 147); bas_.size = Vector2(l - 40, 3); b.add_child(bas_)
	var t := UI.texte(Catalogue.fiche(id).nom, 17, 700, UI.BLANC if a or prix != "" else UI.GRIS); t.position = Vector2(14, 98); t.size = Vector2(l - 28, 22); t.clip_text = true; b.add_child(t); var s := UI.etoiles(e, 15); s.position = Vector2(13, 122); b.add_child(s)
	if petit: b.custom_minimum_size.y = 104; v.position = Vector2(12, 2); v.size = Vector2(l - 24, 76); t.position.y = 76; g.position.y = 44; g.size.y = 56; s.visible = false; bas_.position.y = 99
	if prix != "": var x := UI.ligne(5, [UI.icone("credit", 17), UI.texte(prix, 16, 700)]); x.position = Vector2(l - 100, 119); b.add_child(x)
	elif not a: var k := UI.icone("verrou", 22, UI.GRIS); k.position = Vector2(l - 36, 118); b.add_child(k)
	elif id == Sauve.d.actif: var k := UI.icone("volant", 22); k.position = Vector2(l - 36, 118); b.add_child(k)
	b.pressed.connect(func() -> void: Sons.clic()); b.pressed.connect(f); return b

# --- atelier ---
func _panneau(l := 392.0, y := 96.0) -> VBoxContainer: ## colonne de droite défilante
	var p := UI.verre(28, 20, 18); R.add_child(p); p.anchor_left = 1.0; p.anchor_right = 1.0; p.anchor_bottom = 1.0; p.offset_left = -l - 30; p.offset_right = -30; p.offset_top = y; p.offset_bottom = -26; var c := UI.colonne(14); p.add_child(UI.defile(c)); UI.apparait(p, 0.0); return c
func _pastilles(L: Array, act: String, f: Callable, t := 50.0) -> GridContainer:
	var g := GridContainer.new(); g.columns = 6; g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8)
	for q: String in L:
		var b := Button.new(); b.custom_minimum_size = Vector2(t, t); var on := q == act
		for k: String in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(k, UI.boite(Color(q), t * 0.5, 4.0 if on else 1.0, UI.BLANC if on else Color(1, 1, 1, 0.25)))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new()); b.pressed.connect(func() -> void: Sons.clic()); b.pressed.connect(func() -> void: f.call(q)); g.add_child(b)
	return g
func _regle(k: String, v: Variant) -> void:
	var p: Dictionary = Sauve.d.poss[sel]
	if v == null: p.erase(k)
	else: p[k] = v
	Sauve.note(); G.montrer(sel); _rafraichir()
# --- atelier ---
const RAYONS := [["ail", "Aileron", "Appui à haute vitesse", ["Becquet", "GT", "Course", "Queue de canard", "Arche"], [1800, 3600, 6500, 2600, 3200]], ["lame", "Avant", "Pare-chocs avant", ["Lèvre sport", "Lame de course", "Lèvre discrète", "Bavette", "Angles carbone"], [2200, 4200, 1400, 1900, 2800]], ["prise", "Capot", "Nourrit et refroidit le moteur", ["Prise d’air", "Capot aéré", "Deux naseaux", "Capot carbone", "Capot bossé"], [2400, 4800, 2800, 5200, 3000]], ["jupe", "Bas de caisse", "", ["Sport", "Course", "Élargi"], [1600, 3200, 2600]], ["ailes", "Ailes", "Voie plus large", ["À rivets", "Moulées"], [5200, 6400]], ["diff", "Diffuseur", "Plaque l’arrière au sol", ["Sport", "Course", "Angles"], [3400, 4600, 2200]], ["echap", "Échappement", "", ["Chrome", "Titane", "Carbone ovale", "Carré"], [1500, 3800, 3400, 2600]], ["toit", "Toit", "", ["Rampe de phares", "Coffre de toit", "Toit carbone", "Prise d’air", "Galerie"], [1800, 1600, 4400, 2200, 2600]]]
const RAYONS_INT := [["siege", "Sièges", "Conducteur et passager", ["Baquet sport", "Baquet de course", "Grand confort", "Rétro"], [2600, 4800, 3800, 2200]], ["volant", "Volant", "Rato le prend en main", ["Suédine", "Tulipe", "Bois", "Méplat carbone", "Course"], [1400, 1200, 1800, 3400, 4600]], ["cpt", "Compteurs", "", ["Trois manomètres", "Écran de course", "Gros compte-tours", "Cadrans ronds"], [1300, 3600, 1900, 2400]], ["arceau", "Arceau", "Protège en cas de tonneau", ["Demi-arceau", "Cage complète", "Cage peinte"], [2800, 5600, 6200]]] # pièces de l'intérieur
const SELLERIES := ["0b0b0c", "3a3a3c", "d8cdb8", "a86a34", "5a3018", "7a1518", "1c2f55", "2c4a30"]
const NOMS_TT := {"lame": ["Pare-buffle", "Acier avec treuil", "Plaque de protection"], "jupe": ["Marchepied tubulaire", "Marchepied large", "Protège-bas de caisse"]}
const JANTES := [["etoile", "Étoile"], ["forgee", "Forgée"], ["treillis", "Treillis"], ["turbine", "Turbine"], ["monobloc", "Monobloc"]]
const JANTES_TT := [["acier", "Acier"], ["cercle", "Cerclée"], ["monobloc", "Monobloc"]]
const TEINTES_J := ["9ea1a6", "e8e6de", "2c3036", "101114", "8a5a24", "b08a3a", "b3121a", "1f6fd8"]
const ETRIERS := ["b3121a", "f0b010", "1f6fd8", "63a50c", "e8720c", "101114"]
var essai := {} # pièce essayée sur la voiture, pas encore achetée : k, v, nom, prix, code ; muet : proposée après un achat, sans la monter tout de suite
var rayon := "" # famille de pièces ouverte
var champ := "" # ligne choisie : amélioration, couleur, finition…
var carte_ouverte := -1 # fiche du véhicule dépliée : -1 au choix du jeu, 0 non, 1 oui
const ICONES := {"Moteur": "vitesse", "Carrosserie": "voiture", "Intérieur": "volant", "Roues": "pneu", "Peinture": "peinture", "Extras": "neon"}
const NIVEAU_VU := {"moteur": ["nouvelle admission, collecteurs en tubes", "gros conduits, nouveaux caches", "préparation course"], "pneus": ["gomme sport, sculptures plus fines", "semi-lisses", "pneus de course, lisses"], "freins": ["disques rainurés, étriers rouges", "disques percés, grands étriers bleus", "carbone-céramique, étriers jaunes"], "turbo": ["une petite bouteille", "une grande bouteille", "deux grandes bouteilles"]} # ce que chaque niveau change à l'œil
const NIVEAU_ELEC := ["bobines renforcées", "gros onduleur", "batterie de course"]
const MESURE := {"moteur": ["0 à 100 km/h", "s", 1], "freins": ["Arrêt depuis 100 km/h", "m", 0]} # l’adhérence des pneus se lit déjà dans la fiche
static var _mes := {}
func _dit_niveau(k: String, n: int, d: String) -> String: ## ce que le niveau suivant change : à l'œil, puis mesuré sur piste (tools/vehicles/mesures.py)
	if _mes.is_empty(): _mes = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/mesures.json"))
	var elec: bool = k == "moteur" and sel == "kryos"; var t := "Niveau maximum" if n >= 3 else ("Niveau %d : %s" % [n + 1, (NIVEAU_ELEC if elec else NIVEAU_VU[k])[n]] if not Modele.atelier(sel).is_empty() else d)
	var M: Array = _mes.get(sel, {}).get(k, []); if M.is_empty() or not MESURE.has(k): return t
	var q: Array = MESURE[k]; var f := func(x: float) -> String: return String.num(x, q[2]).pad_decimals(q[2]).replace(".", ",")
	return t + "\n" + ("%s : %s %s" % [q[0], f.call(M[3]), q[1]] if n >= 3 else "%s : %s → %s %s" % [q[0], f.call(M[n]), f.call(M[n + 1]), q[1]])
func _perfs() -> Array: ## améliorations possibles sur ce véhicule
	var g: String = Catalogue.fiche(sel).genre; return PERF.filter(func(q: Array) -> bool: return not ((g in Engin.MANCHE or g == "vis") and q[0] in ["pneus", "freins"]) and not (q[0] == "turbo" and Catalogue.nitro(sel) == 0 and int(Sauve.perso(sel).get("turbo", 0)) == 0))
func _a_ameliorer(p: Dictionary) -> String: ## première amélioration qui n'est pas au maximum
	var L := _perfs(); for q: Array in L: if int(p.get(q[0], 0)) < 3: return q[0]
	return L[0][0]
func _suivant(k: String, p: Dictionary, muet := false) -> Dictionary: ## niveau suivant à acheter ; vide au maximum
	var n := int(p.get(k, 0)); if n >= 3: return {}
	var nom := ""; for q: Array in PERF: if q[0] == k: nom = q[1]
	return {"k": k, "v": n + 1, "nom": "%s niveau %d" % [nom, n + 1], "prix": int(roundf(float({3: 4000, 4: 9000, 5: 18000}[Catalogue.fiche(sel).etoiles]) * [1.0, 2.2, 4.0][n] / 100.0) * 100.0), "code": "", "muet": muet}
func _onglets() -> Array: return ["Moteur", "Carrosserie", "Intérieur", "Roues", "Peinture", "Extras"] if not Modele.atelier(sel).is_empty() else ["Moteur", "Peinture", "Extras"]
func _rayons() -> Array: ## familles de pièces de ce véhicule : [clé, nom, détail, [[valeur, nom, prix], …]]
	var A := Modele.atelier(sel); var tt := A.has("tt"); var S := []
	for q: Array in RAYONS:
		var L := []; for i in (q[3] as Array).size(): if Modele.piece(q[0], i + 1) in A.p: L.append([i + 1, NOMS_TT[q[0]][i] if tt and sel != "atlas" and NOMS_TT.has(q[0]) else q[3][i], int(q[4][i])])
		if not L.is_empty(): S.append([q[0], q[1], q[2] if not tt else "", L])
	S.append(["garde", "Hauteur", "Garde au sol", [[1, "Rehaussée" if tt else "Sport", 2600], [2, "Très haute" if tt else "Piste", 4600]]]); return S
func _dedans() -> Array: ## familles de l'intérieur ; le volant déjà monté d'origine n'est pas proposé
	var A := Modele.atelier(sel); var S := []
	for q: Array in RAYONS_INT:
		var L := []; for i in (q[3] as Array).size(): if (Modele.VOLANTS[i][0] != Modele.data()[sel].volant.m if q[0] == "volant" else (Vmsh.surface("kc_" + sel, "cpt%d" % (i + 1)) != null if q[0] == "cpt" else "%s%d" % [q[0], i + 1] in A.p)): L.append([i + 1, q[3][i], int(q[4][i])])
		if not L.is_empty(): S.append([q[0], q[1], q[2], L])
	return S
func _jantes() -> Array: return ["jante", "Jantes", "", (JANTES_TT if Modele.atelier(sel).has("tt") else JANTES).map(func(q: Array) -> Array: return [q[0], q[1], 2800])]
func _pose(p: Dictionary, k: String, v: Variant) -> bool: return str(p.get(k, 0)) == str(v) or p.has(k) and v is int and int(str(p[k])) == v ## les nombres relus de la sauvegarde sont à virgule
func _rang(t: String, on: bool, f: Callable, droite: Array = [], actif := true) -> Button: ## une ligne de liste ; choisie : fond blanc
	var h := 46.0 if bas() else 54.0; var b := Button.new(); b.text = t; b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.focus_mode = Control.FOCUS_ALL; b.custom_minimum_size = Vector2(0, h); b.disabled = not actif; b.add_theme_font_override("font", UI.police(600)); b.add_theme_font_size_override("font_size", 19)
	for e: Array in [["normal", Color(1, 1, 1, 0.94) if on else Color(1, 1, 1, 0.0)], ["hover", Color(1, 1, 1, 1.0 if on else 0.10)], ["pressed", Color(1, 1, 1, 0.85 if on else 0.20)], ["disabled", Color(1, 1, 1, 0.0)]]: b.add_theme_stylebox_override(e[0], UI.marges(UI.boite(e[1], 15), 14, 4))
	var fo := UI.boite(Color(0, 0, 0, 0), 16, 2.0, Color(1, 1, 1, 0.8)); fo.draw_center = false; b.add_theme_stylebox_override("focus", fo); var c := UI.NOIR if on else UI.BLANC; for e: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: b.add_theme_color_override(e, c)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.38)); var L := UI.ligne(7); L.set_anchors_preset(Control.PRESET_CENTER_RIGHT); L.grow_horizontal = Control.GROW_DIRECTION_BEGIN; L.grow_vertical = Control.GROW_DIRECTION_BOTH; L.offset_left = -14; L.offset_right = -14; b.add_child(L)
	for q: Variant in droite:
		if q is Control: L.add_child(q)
		elif String(q).begins_with("@"): L.add_child(UI.icone(String(q).substr(1), 20, Color(c, 0.85 if String(q) != "@suivant" else 0.5)))
		else: L.add_child(UI.texte(q, 17, 500, Color(c, 0.66)))
	b.pressed.connect(func() -> void: Sons.clic()); b.pressed.connect(f); return b
func _points(n: int, on: bool) -> Control: ## niveau d'amélioration, sur trois
	var L := UI.ligne(5); for i in 3: var d := Panel.new(); d.custom_minimum_size = Vector2(22, 6); d.mouse_filter = Control.MOUSE_FILTER_IGNORE; d.size_flags_vertical = Control.SIZE_SHRINK_CENTER; d.add_theme_stylebox_override("panel", UI.boite(Color(0.10, 0.62, 0.24) if on and i < n else UI.VERT if i < n else Color(UI.NOIR if on else UI.BLANC, 0.20), 3)); L.add_child(d)
	return L
func _pastille(c: String, on := false) -> Control: var d := Panel.new(); d.custom_minimum_size = Vector2(24, 24); d.mouse_filter = Control.MOUSE_FILTER_IGNORE; d.size_flags_vertical = Control.SIZE_SHRINK_CENTER; d.add_theme_stylebox_override("panel", UI.boite(Color(c), 12, 1.5, Color(UI.NOIR if on else UI.BLANC, 0.35))); return d
func _barre_onglets(T: Array, l: float) -> Control: ## onglets : une icône et son nom
	var p := UI.verre(24, 6, 6); var L := UI.ligne(2); p.add_child(L); var h := 54.0 if bas() else 64.0; var tx := 12 if bas() else 13; var W := T.map(func(q: String) -> float: return UI.police(600).get_string_size(q, HORIZONTAL_ALIGNMENT_LEFT, -1, tx).x); var libre: float = (l - 12.0 - 2.0 * (T.size() - 1) - W.reduce(func(a: float, b: float) -> float: return a + b)) / T.size()
	for i in T.size():
		var on := i == onglet; var b := Button.new(); b.custom_minimum_size = Vector2(W[i] + libre, h); b.focus_mode = Control.FOCUS_ALL; b.set_meta("n", T[i]); for e: Array in [["normal", 0.94 if on else 0.0], ["hover", 1.0 if on else 0.10], ["pressed", 0.85 if on else 0.20]]: b.add_theme_stylebox_override(e[0], UI.boite(Color(1, 1, 1, e[1]), 19))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new()); var c := UI.NOIR if on else UI.BLANC; var V := UI.colonne(1, [UI.icone(ICONES[T[i]], 26, c)]); var t := UI.texte(T[i], tx, 600, c); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; V.add_child(t); V.alignment = BoxContainer.ALIGNMENT_CENTER; UI.plein(V); b.add_child(V)
		b.pressed.connect(func() -> void: Sons.clic(); onglet = i; essai = {}; rayon = ""; champ = ""; _rafraichir(true)); L.add_child(b)
	return p
func _p_atelier(neuf := true) -> void: ## à gauche : onglets, une liste courte, l'achat ; en bas : les couleurs ; la voiture garde tout le reste
	_zone(); if sel == "" or not Sauve.d.poss.has(sel): sel = Sauve.d.actif
	var T := _onglets(); onglet = clampi(onglet, 0, T.size() - 1); var o: String = T[onglet]; var f := Catalogue.fiche(sel); var p := Sauve.perso(sel); var A := Modele.atelier(sel); var complet := not A.is_empty()
	if champ == "": champ = {"Peinture": "c1", "Extras": "neon"}.get(o, "") if rayon == "" else ""
	if o == "Moteur" and champ == "": champ = _a_ameliorer(p)
	if o == "Moteur" and essai.is_empty(): essai = _suivant(champ, p, true)
	if rayon == "sticker" and choisi >= (p.get("deco", []) as Array).size(): rayon = "stickers"; champ = ""
	G.montrer(sel); var q2 := {}; var vif := rayon in ["stickers", "sticker", "formes", "plaque"]; if G.modele.deco_vif != vif: G.modele.deco_vif = vif; Deco.poser(G.modele, p)
	if rayon in PAGES: essai = {}
	if not essai.is_empty(): q2 = p.duplicate(); q2[essai.k] = essai.v; if _montree(): G.essayer(q2)
	var vue_p: String = rayon if rayon != "" else champ; vue_p = {"fins": "caisse", "stickers": "motif", "formes": "motif", "creations": "motif", "klaxon": "lame", "phare": "lame", "plaque": "face4", "sticker": "face%d" % face}.get(rayon if rayon in PAGES else vue_p, vue_p)
	if vue_p in ["", "c1", "c2", "finition"]: vue_p = {"Moteur": "moteur", "Roues": "roues", "Carrosserie": "caisse", "Intérieur": "interieur"}.get(o, "atelier")
	if G.plan.get("n", "") != vue_p: G.cadrer(vue_p); G._sol()
	_haut("Atelier", f.nom); var l := 330.0 if bas() else 392.0; var y := 98.0 if bas() else 100.0; var C := UI.colonne(10); C.add_child(_barre_onglets(T, l)); C.position = Vector2(30, y); C.custom_minimum_size.x = l
	var L := UI.colonne(3); var note := ""
	if rayon in PAGES: call("_pg_" + rayon, L, l - 16.0)
	elif rayon != "": note = _liste_pieces(L, _jantes() if rayon == "jante" else (_rayons() + _dedans()).filter(func(q: Array) -> bool: return q[0] == rayon)[0], p)
	match o if rayon == "" else "":
		"Moteur":
			for q: Array in PERF:
				if (f.genre in Engin.MANCHE or f.genre == "vis") and q[0] in ["pneus", "freins"]: continue # ni pneus ni freins sur ces engins
				var n := int(p.get(q[0], 0)); var on: bool = champ == q[0]
				if q[0] == "turbo" and Catalogue.nitro(sel) == 0 and n == 0: L.add_child(_rang("Nitro", false, func() -> void: pass, ["Sportives seulement"], false)); continue
				L.add_child(_rang(q[1], on, func() -> void: champ = q[0]; essai = _suivant(q[0], p); _rafraichir(), [_points(n, on)]))
				if on: note = _dit_niveau(q[0], n, q[3])
			if f.genre == "voiture": var pr := Reglages.pret(p.get("fin", {})); L.add_child(_rang("Réglages fins", false, func() -> void: rayon = "fins"; essai = {}; _rafraichir(), [Reglages.TOUT_PRETS[pr][0] if pr >= 0 else "À toi", "@suivant"]))
		"Carrosserie", "Intérieur":
			for q: Array in (_rayons() if o == "Carrosserie" else _dedans()):
				var nom := "Origine"; for z: Array in q[3]: if _pose(p, q[0], z[0]): nom = z[1]
				L.add_child(_rang(q[1], false, func() -> void: rayon = q[0]; champ = ""; _rafraichir(), [nom, "@suivant"]))
			if o == "Intérieur": L.add_child(_rang("Couleur du cuir", champ == "sellerie", func() -> void: champ = "sellerie"; _rafraichir(), [_pastille(p.sellerie, champ == "sellerie")] if p.has("sellerie") else ["Origine"]))
		"Roues":
			var nom := "Origine"; for z: Array in _jantes()[3]: if _pose(p, "jante", z[0]): nom = z[1]
			L.add_child(_rang("Jantes", false, func() -> void: rayon = "jante"; champ = ""; _rafraichir(), [nom, "@suivant"]))
			for q: Array in [["cjante", "Couleur des jantes"], ["etrier", "Étriers de frein"]]: var on: bool = champ == q[0]; L.add_child(_rang(q[1], on, func() -> void: champ = q[0]; _rafraichir(), [_pastille(p[q[0]], on)] if p.has(q[0]) else ["Origine"]))
		"Peinture":
			for q: Array in [["c1", "Couleur principale", _pastille(p.get("c1", f.c1), champ == "c1")], ["c2", "Couleur secondaire", _pastille(p.get("c2", f.c2), champ == "c2")], ["finition", "Finition", _nom_fin(p)], ["motif", "Bandes", BANDES[int(p.get("motif", 0))]], ["vitres", "Vitres", VITRES[int(p.get("vitres", 0))]]]:
				if not complet and q[0] in ["motif", "vitres"]: continue
				else: L.add_child(_rang(q[1], champ == q[0], func() -> void: champ = q[0]; _rafraichir(), [q[2]]))
			if complet:
				L.add_child(_rang("Stickers", false, func() -> void: _page("stickers"), [str((p.get("deco", []) as Array).size()), "@suivant"]))
				L.add_child(_rang("Créations", false, func() -> void: _page("creations"), [str((Sauve.d.creations as Array).size()), "@suivant"]))
			L.add_child(_rang("Peinture d’origine", false, _origine, ["@reset"]))
		"Extras":
			L.add_child(_rang("Néon sous la caisse", champ == "neon", func() -> void: champ = "neon"; _rafraichir(), [_pastille(p.neon, champ == "neon")] if p.has("neon") else ["Éteint"]))
			if f.genre in ["voiture", "moto", "quad"]:
				L.add_child(_rang("Couleur des phares", champ == "phare", func() -> void: champ = "phare"; _rafraichir(), [_pastille(p.phare, champ == "phare")] if p.has("phare") else ["Origine"]))
				L.add_child(_rang("Klaxon", false, func() -> void: _page("klaxon"), [Sons.KLAXONS[int(p.get("klaxon", 0))][0], "@suivant"]))
			if complet: L.add_child(_rang("Plaque", false, func() -> void: _page("plaque"), [p.get("plaque", "Origine"), "@suivant"]))
			note = "Le néon éclaire la route la nuit et se reflète sur la chaussée mouillée." if champ == "neon" else ""
	if note != "": var t := UI.long(note, 17, 500, UI.GRIS); t.custom_minimum_size.x = l - 40.0; L.add_child(UI.ligne(0, [UI.vide(13), t]))
	var achat := (o == "Moteur" or rayon != "") and not rayon in PAGES; var P := UI.verre(24, 8, 8); var dispo := R.size.y - y - (54.0 if bas() else 64.0) - 12.0 - 10.0 - 16.0 - 24.0 - (70.0 if achat else 0.0); var S := UI.defile(L); P.add_child(S); C.add_child(P); R.add_child(C); S.custom_minimum_size = Vector2(l - 16.0, minf(L.get_combined_minimum_size().y, dispo))
	if achat: # le bouton d'achat reste toujours à la même place
		var pris := essai.is_empty(); var b := UI.bouton(("Niveau maximum" if o == "Moteur" and rayon == "" else "Installé") if pris else ("Niveau %d   %s" % [essai.v, UI.nombre(essai.prix)] if essai.code == "" else "Installer   %s" % UI.nombre(essai.prix)), "coche" if pris else "credit", _installer, "verre" if pris else "plein", 58); b.name = "achat"; b.custom_minimum_size.x = l; b.disabled = pris; if pris: b.add_theme_stylebox_override("disabled", UI.marges(UI.boite(Color(0.10, 0.11, 0.14, 0.88), 29), 18, 10)); b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.72)); b.add_theme_color_override("icon_disabled_color", UI.VERT)
		C.add_child(b)
	if champ != "" and o != "Moteur": _bande(p, f, l)
	elif not rayon in PAGES: _actions(l)
	if not rayon in PAGES or rayon == "fins": _carte_auto(p, q2); if neuf: UI.apparait(C, 0.0)
func _pg_fins(L: VBoxContainer, l: float) -> void: ## réglages fins : numéro gardé, départ tout prêt, puis un curseur par réglage ; tout s'enregistre en bougeant
	var p: Dictionary = Sauve.d.poss[sel]; var f: Dictionary = (p.get("fin", {}) as Dictionary).duplicate(); var pt := bas(); var t := _rang("Réglages fins", false, retour); t.icon = UI.region("retour"); t.expand_icon = true; t.add_theme_constant_override("icon_max_width", 22); t.add_theme_constant_override("h_separation", 10); t.add_theme_font_override("font", UI.police(800)); t.set_meta("n", "retour_liste"); L.add_child(t)
	var cadre := func(c: Control, h := 0.0) -> void:
		var m := MarginContainer.new(); m.add_theme_constant_override("margin_left", 12); m.add_theme_constant_override("margin_right", 12); m.add_theme_constant_override("margin_bottom", int(h)); m.add_child(c); L.add_child(m)
	var larg := func(s: PanelContainer) -> PanelContainer:
		for b: Button in s.get_child(0).get_children(): b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; for e: String in ["normal", "hover", "pressed"]: UI.marges(b.get_theme_stylebox(e), 4, 2)
		return s
	cadre.call(larg.call(UI.segments(["N° 1", "N° 2", "N° 3"] if pt else ["Réglage 1", "Réglage 2", "Réglage 3"], Reglages.numero(p), func(i: int) -> void: Reglages.ouvrir(p, i); _regle("x", null), 44.0)), 4.0)
	var prets := MarginContainer.new()
	var peindre := func() -> void:
		for c in prets.get_children(): c.queue_free()
		prets.add_child(larg.call(UI.segments(Reglages.TOUT_PRETS.map(func(q: Array) -> String: return q[0]), Reglages.pret(f), func(i: int) -> void: Reglages.ecrire(p, Reglages.TOUT_PRETS[i][1]); _regle("x", null), 44.0)))
	peindre.call(); cadre.call(prets, 6.0)
	for q: Array in Reglages.CURSEURS:
		var k: String = q[0]; var val := UI.texte("", 17, 700); var dit := UI.long("", (17 if not bas() else 16), 500, UI.GRIS); dit.custom_minimum_size.x = l - 40.0
		var maj := func() -> void:
			var x := int(Reglages.val(f, k)); val.text = "Origine" if x == 0 else "%s %d" % [q[2] if x < 0 else q[3], absi(x)]; UI.couleur(val, UI.GRIS if x == 0 else UI.BLANC); dit.text = q[4] if x < 0 else q[5] if x == 0 else q[6]
		var bouge := func(x: float) -> void:
			f[k] = int(x); Reglages.ecrire(p, f); Sauve.note(); maj.call(); peindre.call()
			if k == "haut": G.essayer(p)
		maj.call(); var s := UI.curseur(Reglages.val(f, k), -5.0, 5.0, bouge, l - 40.0); s.step = 1.0; s.name = "c_" + k; for e: String in ["grabber_area", "grabber_area_highlight"]: s.add_theme_stylebox_override(e, StyleBoxEmpty.new())
		s.custom_minimum_size.y = 34.0 if pt else 32.0
		cadre.call(UI.colonne(0, [UI.ligne(8, [UI.texte(q[1], 18, 600), UI.pousse(), val]), s, dit]), 8.0)
# --- décoration libre (deco.gd) ---
var choisi := 0 # sticker en cours
var face := 0 # face où l'on colle
var curs := {} # curseurs de la page du sticker, pour suivre la souris
var defaire := {} # apparence d'avant la dernière création posée
func _page(r: String) -> void: rayon = r; essai = {}; champ = "stick" if r == "sticker" else ""; _rafraichir(true)
func _titre_page(L: VBoxContainer, t: String, droite: Array = []) -> void:
	var b := _rang(t, false, retour, droite); b.icon = UI.region("retour"); b.expand_icon = true; b.add_theme_constant_override("icon_max_width", 22); b.add_theme_constant_override("h_separation", 10); b.add_theme_font_override("font", UI.police(800)); b.set_meta("n", "retour_liste"); L.add_child(b)
func _marge(c: Control, L: VBoxContainer, bas_ := 8) -> void:
	var m := MarginContainer.new(); for e: Array in [["margin_left", 12], ["margin_right", 12], ["margin_bottom", bas_]]: m.add_theme_constant_override(e[0], e[1])
	m.add_child(c); L.add_child(m)
func _saisie(t: String, n: int, f: Callable) -> LineEdit: ## champ de texte
	var e := LineEdit.new(); e.text = t; e.max_length = n; e.custom_minimum_size.y = 48; e.alignment = HORIZONTAL_ALIGNMENT_CENTER; e.select_all_on_focus = true; e.add_theme_font_override("font", UI.police(700)); e.add_theme_font_size_override("font_size", 21); for k: String in ["normal", "focus"]: e.add_theme_stylebox_override(k, UI.marges(UI.boite(Color(1, 1, 1, 0.12), 14, 0.0 if k == "normal" else 2.0, UI.BLANC), 12, 6))
	e.text_changed.connect(f); e.text_submitted.connect(func(_t: String) -> void: e.release_focus()); return e
func _deco_maj() -> void: Sauve.note(); Deco.poser(G.modele, Sauve.d.poss[sel]) ## la voiture suit le geste, sans refaire la page
func _pg_stickers(L: VBoxContainer, l: float) -> void: ## du dessus vers le dessous
	var p: Dictionary = Sauve.d.poss[sel]; var S: Array = p.get("deco", []); _titre_page(L, "Stickers", ["%d/%d" % [S.size(), Deco.MAX]])
	var a := UI.bouton("Ajouter", "plus", func() -> void: _page("formes"), "plein", 50); a.name = "ajouter"; a.disabled = S.size() >= Deco.MAX; _marge(a, L)
	for i in range(S.size() - 1, -1, -1):
		var q: Dictionary = S[i]; var nom: String = q.txt if q.t == "texte" else ""; if nom == "": for f: Array in Deco.FORMES: if f[0] == q.t: nom = f[1]
		L.add_child(_rang(nom, false, func() -> void: choisi = i; face = int(q.f); _page("sticker"), [Deco.FACES[int(q.f)], _pastille(q.c), "@suivant"]))
	if S.size() > 1: L.add_child(_rang("Tout effacer", false, func() -> void: _question("Effacer les stickers ?", "Les %d stickers de cette voiture" % S.size(), "Effacer", func() -> void: _regle("deco", null), "danger"), ["@fermer"]))
	if S.is_empty(): var t := UI.long("Formes, bandes et textes à placer où tu veux.", 17, 500, UI.GRIS); t.custom_minimum_size.x = l - 24.0; _marge(t, L)
func _pg_formes(L: VBoxContainer, l: float) -> void:
	_titre_page(L, "Choisir une forme"); var g := GridContainer.new(); g.columns = 4; g.add_theme_constant_override("h_separation", 6); g.add_theme_constant_override("v_separation", 6); var c := (l - 24.0 - 18.0) / 4.0
	for q: Array in Deco.FORMES:
		var b := Button.new(); b.custom_minimum_size = Vector2(c, c * 0.86); b.set_meta("n", q[1]); b.tooltip_text = q[1]; for e: Array in [["normal", 0.08], ["hover", 0.18], ["pressed", 0.30], ["focus", 0.18]]: b.add_theme_stylebox_override(e[0], UI.boite(Color(1, 1, 1, e[1]), 14))
		if q[0] == "texte": b.text = "Aa"; b.add_theme_font_override("font", UI.police(800)); b.add_theme_font_size_override("font_size", 30)
		else: b.draw.connect(func() -> void: for P: PackedVector2Array in Deco.forme(q[0]): b.draw_colored_polygon(Transform2D(0.0, b.size * 0.5) * (Transform2D(0.0, Vector2.ONE * (b.size.y * 0.60 if not q[0] in LARGES else b.size.x * 0.40), 0.0, Vector2.ZERO) * (P if q[0] != "bande" else Transform2D(0.0, Vector2(0.5, 1.0), 0.0, Vector2.ZERO) * P)), Color.WHITE))
		b.pressed.connect(func() -> void: Sons.clic(); _coller(q[0])); g.add_child(b)
	_marge(g, L)
const LARGES := ["damier", "points", "vitesse", "vague", "flamme", "bande"]
func _coller(t: String) -> void: ## pose un nouveau sticker et ouvre sa page
	var p: Dictionary = Sauve.d.poss[sel]; if not p.has("deco"): p["deco"] = []
	var S: Array = p.deco; if S.size() >= Deco.MAX: return
	var q := Deco.neuf(t, face, "f4f4f4" if Color(String(p.get("c1", Catalogue.fiche(sel).c1))).get_luminance() < 0.72 else "101114"); if face < 2: q.y = -0.06
	S.append(q); choisi = S.size() - 1; Sauve.note(); _page("sticker")
func _pg_sticker(L: VBoxContainer, l: float) -> void: ## un sticker : on le glisse sur la voiture, les curseurs font le reste
	var S: Array = Sauve.d.poss[sel].deco; var q: Dictionary = S[choisi]; var nom := ""; for f: Array in Deco.FORMES: if f[0] == q.t: nom = f[1]
	_titre_page(L, nom, ["Glisse-le"]); curs = {}
	if q.t == "texte": _marge(_saisie(q.txt, 14, func(t: String) -> void: q.txt = Deco.texte(t); _deco_maj()), L)
	var s := UI.segments(Deco.FACES, int(q.f), func(i: int) -> void: q.f = i; q.x = 0.0; q.y = 0.0; face = i; _regle("x", null), 42.0); for b: Button in s.get_child(0).get_children(): b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.add_theme_font_size_override("font_size", 14); for e: String in ["normal", "hover", "pressed"]: UI.marges(b.get_theme_stylebox(e), 2, 2)
	_marge(s, L); var m := Deco.cadre(Vector3(G.modele.d.la, G.modele.d.h, G.modele.d.l), int(q.f)) * 0.5
	for c: Array in [["s", "Taille", 0.04, 2.0], ["e", "Largeur", 0.3, 4.0], ["r", "Rotation", -180.0, 180.0], ["x", "Gauche, droite", -m.x, m.x], ["y", "Bas, haut", -m.y, m.y]]:
		var h := UI.curseur(float(q[c[0]]), c[2], c[3], func(x: float) -> void: q[c[0]] = x; _deco_maj(), l - 40.0); h.name = "c_" + c[0]; h.custom_minimum_size.y = 28; if c[0] == "r": h.step = 1.0
		if c[0] in ["r", "x", "y"]: for e: String in ["grabber_area", "grabber_area_highlight"]: h.add_theme_stylebox_override(e, StyleBoxEmpty.new())
		curs[c[0]] = h; _marge(UI.colonne(0, [UI.texte(c[1], 16, 600), h]), L, 2)
	_marge(UI.ligne(8, [UI.texte("Aussi de l’autre côté", 16, 600), UI.pousse(), UI.bascule(q.get("q", false), func(o: bool) -> void: q["q"] = o; _deco_maj())]), L)
	var G4 := GridContainer.new(); G4.columns = 2; G4.add_theme_constant_override("h_separation", 6); G4.add_theme_constant_override("v_separation", 6)
	for b: Array in [["Copier", "plus", func() -> void: if S.size() < Deco.MAX: var z: Dictionary = q.duplicate(); z.x = clampf(float(z.x) + 0.12, -m.x, m.x); S.insert(choisi + 1, z); choisi += 1; _regle("x", null)], ["Supprimer", "fermer", func() -> void: S.remove_at(choisi); champ = ""; rayon = "stickers"; _regle("x", null)], ["Dessus", "haut", func() -> void: _ordre(1)], ["Dessous", "bas", func() -> void: _ordre(-1)]]: var w := UI.bouton(b[0], b[1], b[2], "verre", 46); w.custom_minimum_size.x = (l - 30.0) * 0.5; G4.add_child(w)
	_marge(G4, L)
func _ordre(d: int) -> void: ## passe le sticker au-dessus ou au-dessous du suivant
	var S: Array = Sauve.d.poss[sel].deco; var j := choisi + d; if j < 0 or j >= S.size(): return
	var q: Dictionary = S[choisi]; S[choisi] = S[j]; S[j] = q; choisi = j; _deco_maj()
func _vise(e: Vector2) -> Vector2: ## point de la face sous le doigt, en mètres
	var X := G.modele.corps.global_transform.affine_inverse(); var o := X * G.cam.project_ray_origin(e); var d := X.basis * G.cam.project_ray_normal(e); var t: Dictionary = G.modele.d; var n := [0, 0, 1, 2, 2][face] as int; var pl: float = [-0.46 * t.la, 0.46 * t.la, 0.78 * t.h, -0.46 * t.l, 0.46 * t.l][face]
	if absf(d[n]) < 0.05: return Vector2.INF
	var p := o + d * ((pl - o[n]) / d[n]); return [Vector2(p.z, p.y), Vector2(-p.z, p.y), Vector2(p.z, p.x), Vector2(-p.x, p.y), Vector2(p.x, p.y)][face]
func _glisser(e: InputEvent) -> void:
	var S: Array = Sauve.d.poss[sel].get("deco", []); if choisi >= S.size(): return
	var q: Dictionary = S[choisi]; var m := Deco.cadre(Vector3(G.modele.d.la, G.modele.d.h, G.modele.d.l), face) * 0.5
	if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		var a := _vise(e.position - e.relative); var b := _vise(e.position); if a == Vector2.INF or b == Vector2.INF: return
		q.x = clampf(float(q.x) + b.x - a.x, -m.x, m.x); q.y = clampf(float(q.y) + b.y - a.y, -m.y, m.y)
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: q.s = clampf(float(q.s) * (1.06 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 0.943), 0.04, 2.0)
	elif e is InputEventMagnifyGesture: q.s = clampf(float(q.s) * e.factor, 0.04, 2.0)
	else: return
	for c: String in curs: if is_instance_valid(curs[c]): (curs[c] as HSlider).set_value_no_signal(float(q[c]))
	_deco_maj()
func _pg_plaque(L: VBoxContainer, l: float) -> void:
	var p: Dictionary = Sauve.d.poss[sel]; _titre_page(L, "Plaque")
	var z: LineEdit; z = _saisie(p.get("plaque", ""), 9, func(t: String) -> void:
		var u := Deco.texte(t.to_upper(), 9); if u != t: var c := z.caret_column; z.text = u; z.caret_column = c
		if u.strip_edges() == "": p.erase("plaque")
		else: p["plaque"] = u.strip_edges()
		_deco_maj()); z.placeholder_text = "TON TEXTE"; z.name = "saisie"; _marge(z, L)
	if p.has("plaque"): L.add_child(_rang("Plaque d’origine", false, func() -> void: _regle("plaque", null), ["@reset"]))
	var t := UI.long("9 lettres ou chiffres au plus.", 17, 500, UI.GRIS); t.custom_minimum_size.x = l - 24.0; _marge(t, L)
func _pg_klaxon(L: VBoxContainer, _l: float) -> void:
	_titre_page(L, "Klaxon"); var act := int(Sauve.perso(sel).get("klaxon", 0))
	for i in Sons.KLAXONS.size(): L.add_child(_rang(Sons.KLAXONS[i][0], i == act, func() -> void: _regle("klaxon", i if i > 0 else null); Sons.son(Sons.KLAXONS[i][1] if i > 0 else "klaxon", 0.7), ["@coche"] if i == act else ["@klaxon"]))
func _pg_creations(L: VBoxContainer, l: float) -> void: ## décorations gardées, à remettre sur n'importe quelle voiture ou à envoyer
	var p: Dictionary = Sauve.d.poss[sel]; var C: Array = Sauve.d.creations; _titre_page(L, "Créations", ["%d/20" % C.size()]); var nom: String = Catalogue.fiche(sel).nom
	var a := UI.bouton("Garder cette déco", "plus", func() -> void:
		if C.size() >= 20: _bulle("20 créations au plus", "Supprimes-en une d’abord", "info", UI.ORANGE); return
		var n := 1; while C.any(func(o: Dictionary) -> bool: return o.n == "%s %d" % [nom, n]): n += 1
		C.append(Deco.creation(p, sel, "%s %d" % [nom, n])); _bulle("Création gardée", "%s %d" % [nom, n], "coche", UI.VERT, 1.8); _regle("x", null), "plein", 50); a.name = "garder"; _marge(a, L, 4)
	var g := UI.ligne(6); for b: Array in [["Copier le code", func() -> void: DisplayServer.clipboard_set(Deco.code(Deco.creation(p, sel, nom))); _bulle("Code copié", "Colle-le dans un message à un ami", "coche", UI.VERT)], ["Coller un code", func() -> void: _coller_code(DisplayServer.clipboard_get())]]: var w := UI.bouton(b[0], "", b[1], "verre", 46); w.custom_minimum_size.x = (l - 30.0) * 0.5; g.add_child(w)
	_marge(g, L)
	if not defaire.is_empty() and defaire.v == sel: L.add_child(_rang("Remettre la déco d’avant", false, func() -> void: var o := defaire; defaire = {}; Deco.appliquer(o, p, sel); _regle("x", null), ["@reset"]))
	for i in C.size():
		var o: Dictionary = C[i]; var r := UI.ligne(4); var b := _rang(o.n, false, func() -> void: _poser_creation(o), [_pastille((o.p as Dictionary).get("c1", Catalogue.fiche(o.v).c1))]); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; r.add_child(b)
		var x := UI.bouton("", "fermer", func() -> void: _question("Supprimer %s ?" % o.n, "La voiture garde sa déco", "Supprimer", func() -> void: C.erase(o); _regle("x", null), "danger"), "verre", 42); x.size_flags_vertical = Control.SIZE_SHRINK_CENTER; r.add_child(x); L.add_child(r)
func _poser_creation(o: Dictionary) -> void:
	var q := Deco.lire(o); if q.is_empty(): _bulle("Création illisible", "", "info", UI.ORANGE); return
	var p: Dictionary = Sauve.d.poss[sel]; if not (o.p as Dictionary).has("c1"): q.p["c1"] = Catalogue.fiche(o.v).c1; q.p["c2"] = Catalogue.fiche(o.v).c2; q.p["metal"] = Catalogue.fiche(o.v).metal
	defaire = Deco.creation(p, sel, "avant"); Deco.appliquer(q, p, sel); _regle("x", null)
func _coller_code(t: String) -> void: ## décoration reçue d'un ami
	var o := Deco.decoder(t); if o.is_empty(): _bulle("Pas de création à coller", "Copie d’abord le code entier", "info", UI.ORANGE); Sons.son("refus", 0.5); return
	_poser_creation(o); _bulle("Création posée", o.n, "coche", UI.VERT)
const BANDES := ["Aucune", "Deux bandes", "Décalée", "Bas de caisse"]
const VITRES := ["Origine", "Fumées", "Noires"]
func _fini(p: Dictionary, q: Array) -> bool: return p.has("metal") and is_equal_approx(p.metal, q[1]) and is_equal_approx(p.get("matte", 0.0), q[2]) and is_equal_approx(p.get("nacre", 0.0), q[3]) and is_equal_approx(p.get("usure", 0.0), q[4])
func _nom_fin(p: Dictionary) -> String:
	for q: Array in FIN: if _fini(p, q): return q[0]
	return "Origine"
func _liste_pieces(L: VBoxContainer, q: Array, p: Dictionary) -> String: ## une famille : d'origine, puis chaque modèle ; toucher une pièce l'essaie sur la voiture. Rend la phrase d'explication
	var k: String = q[0]; var N: Array = q[3]; var act := 0; var mk := -1; var achats: Array = p.get("achats", []); for i in N.size(): if _pose(p, k, N[i][0]): act = i + 1
	for i in N.size(): if essai.get("k", "") == k and str(essai.v) == str(N[i][0]): mk = i + 1
	var vu := mk if mk > 0 else act; var t := _rang(q[1], false, retour, ["%d/%d" % [vu + 1, N.size() + 1]]); t.icon = UI.region("retour"); t.expand_icon = true; t.add_theme_constant_override("icon_max_width", 22); t.add_theme_constant_override("h_separation", 10); t.add_theme_font_override("font", UI.police(800)); t.set_meta("n", "retour_liste"); L.add_child(t)
	for i in N.size() + 1:
		var nom: String = "Origine" if i == 0 else N[i - 1][1]; var code := "%s:%s" % [k, N[i - 1][0]] if i > 0 else ""; var acquis := i == 0 or i == act or code in achats; var prix := 0 if acquis else _prix(N[i - 1][2])
		L.add_child(_rang(nom, i == vu, func() -> void:
			if acquis: essai = {}; _regle(k, N[i - 1][0] if i > 0 else null); return
			essai = {"k": k, "v": N[i - 1][0], "nom": "%s %s" % [q[1], nom if nom.length() < 3 else nom.to_lower()], "prix": prix, "code": code}; _rafraichir(), ["@coche"] if i == act else (["Acquis"] if acquis else [UI.nombre(prix), "@credit"])))
	return q[2]
func _montree() -> bool: return not essai.get("muet", false) and not essai.get("avant", false) ## la voiture porte la pièce essayée
func _actions(l: float) -> void: ## en bas : comparer avant et après, essayer sur piste, annuler le dernier achat
	var L := UI.ligne(8); var h := 46.0 if bas() else 54.0
	if not essai.is_empty():
		L.add_child(UI.segments(["Avant", "Après"], int(_montree()), func(i: int) -> void: essai["muet"] = false; essai["avant"] = i == 0; _rafraichir(), h - 8.0))
		var b := UI.bouton("Essayer sur piste", "drapeau", essayer_piste, "verre", h); b.name = "piste"; L.add_child(b)
	if dernier.get("id", "") == sel: var b := UI.bouton("Annuler l’achat", "reset", _annuler, "verre", h); b.name = "annuler"; L.add_child(b)
	if L.get_child_count() == 0: L.free(); return
	R.add_child(L); UI.ancre(L, Control.PRESET_CENTER_BOTTOM, (l + 30.0 - (0.0 if bas() else 300.0)) * 0.5, -26)
func _annuler() -> void: ## rend la pièce et les crédits du dernier achat, une seule fois
	if occupe or dernier.is_empty(): return
	var q := dernier; dernier = {}; if not Sauve.d.poss.has(q.id): return
	var p: Dictionary = Sauve.d.poss[q.id]; Sauve.gagner(q.paye); if q.code != "" and p.has("achats"): (p.achats as Array).erase(q.code)
	essai = {}; Sons.son("credit", 0.6); _bulle("Achat annulé", "%s, %s crédits rendus" % [q.nom, UI.nombre(q.paye)], "reset", UI.ACCENT, 2.2); sel = q.id; _regle(q.k, q.avant if _pose(p, q.k, q.v) else p.get(q.k)) # une autre pièce remise entre-temps reste en place
func _installer() -> void:
	if essai.is_empty(): return
	if not Sauve.payer(essai.prix): _bulle("Pas assez de crédits", "Il manque %s" % UI.nombre(essai.prix - int(Sauve.d.credits)), "credit", UI.ORANGE); Sons.son("refus", 0.6); return
	var p: Dictionary = Sauve.d.poss[sel]; dernier = {"id": sel, "k": essai.k, "v": essai.v, "avant": p.get(essai.k), "code": essai.code, "paye": 0 if Sauve.d.infini else int(essai.prix), "nom": essai.nom}
	if essai.code != "": if not p.has("achats"): p["achats"] = []
	if essai.code != "": p.achats.append(essai.code)
	var k: String = essai.k; var v: Variant = essai.v; essai = {}; Sons.son("credit", 0.7); _bulle("Installé", "", "coche", UI.VERT, 1.2); _regle(k, v)
func _bande(p: Dictionary, f: Dictionary, l: float) -> void: ## en bas : couleurs ou styles de la ligne choisie
	var b := UI.verre(26, 14, 12); var t := 42.0 if bas() else 50.0; var g := GridContainer.new(); g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8); b.add_child(g); var noms := []; var act := 0; var fc := Callable()
	match champ:
		"finition": noms = FIN.map(func(q: Array) -> String: return q[0]); act = -1; for i in FIN.size(): if _fini(p, FIN[i]): act = i
		"motif": noms = BANDES; act = int(p.get("motif", 0))
		"vitres": noms = VITRES; act = int(p.get("vitres", 0))
	if not noms.is_empty():
		g.columns = noms.size() if not bas() or noms.size() < 5 else 3; for i in noms.size(): g.add_child(UI.bouton(noms[i], "", func() -> void: _style(i), "plein" if i == act else "verre", t))
	else:
		var C: Array = {"c1": COUL, "c2": COUL, "cjante": TEINTES_J, "etrier": ETRIERS, "neon": NEONS, "sellerie": SELLERIES, "phare": PHARES, "stick": COUL}[champ]; var c := champ; if c in ["cjante", "etrier", "neon", "sellerie", "phare"]: var r := UI.bouton("Éteint" if c == "neon" else "Origine", "", func() -> void: _regle(c, null), "verre" if p.has(c) else "plein", t); r.custom_minimum_size.x = 104; g.add_child(r)
		var G2 := _pastilles(C, p.get(c, f.get(c, "")) if c != "stick" else String(p.deco[choisi].c), func(q: String) -> void: if c == "stick": p.deco[choisi]["c"] = q; _regle("x", null) else: _regle(c, q), t); g.columns = 12 if c in ["c1", "c2", "stick"] else C.size() + 1; for n in G2.get_children(): G2.remove_child(n); g.add_child(n)
		G2.free()
	R.add_child(b); UI.ancre(b, Control.PRESET_CENTER_BOTTOM, (l + 30.0 - (0.0 if bas() else 300.0)) * 0.5, -26)
func _style(i: int) -> void:
	if champ == "finition": Sauve.d.poss[sel].merge({"metal": FIN[i][1], "matte": FIN[i][2], "nacre": FIN[i][3], "usure": FIN[i][4]}, true); _regle("x", null)
	else: _regle(champ, i if i > 0 else null)
func _carte_auto(p: Dictionary, avec: Dictionary) -> void: ## petite fiche : nom et indice ; dépliée, ce que la pièce essayée change
	var o := carte_ouverte == 1 or carte_ouverte < 0 and not bas(); var c := UI.verre(24, 18, 13); var i0 := roundi(Courses.indice(sel, p)); var i1 := i0 if avec.is_empty() else roundi(Courses.indice(sel, avec)); var ip := UI.ligne(6, [UI.texte("Indice", 17, 500, UI.GRIS), UI.texte(str(i1), 17, 700)]); if i1 != i0: ip.add_child(UI.texte("%+d" % (i1 - i0), 17, 700, UI.VERT if i1 > i0 else UI.ROUGE))
	var b := UI.bouton("", "bas" if o else "haut", func() -> void: carte_ouverte = 0 if o else 1; _rafraichir(), "verre", 44); b.name = "fiche"; b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; var t := UI.coupe(UI.texte(Catalogue.fiche(sel).nom, 22, 800)); var V := UI.colonne(12, [UI.ligne(12, [UI.colonne(0, [t, ip]), b])]); V.get_child(0).get_child(0).size_flags_horizontal = Control.SIZE_EXPAND_FILL; V.custom_minimum_size.x = 268
	if o: V.add_child(_mesures(sel, true, avec))
	c.add_child(V); R.add_child(c); UI.ancre(c, Control.PRESET_TOP_RIGHT if bas() else Control.PRESET_BOTTOM_RIGHT, -30, 86 if bas() else -26)
func _prix(base: int) -> int: return int(roundf(base * float({3: 1.0, 4: 2.0, 5: 3.6}[Catalogue.fiche(sel).etoiles]) / 100.0) * 100.0)
func _rafraichir(debut := false) -> void: ## refait la page sans animation et sans perdre la position dans la liste
	var y := 0; if not debut: for n: Node in R.find_children("*", "ScrollContainer", true, false): y = maxi(y, (n as ScrollContainer).scroll_vertical)
	_vide(); _p_atelier(false); if y == 0: return
	await get_tree().process_frame; for n: Node in R.find_children("*", "ScrollContainer", true, false): (n as ScrollContainer).scroll_vertical = y
func _origine() -> void:
	for k: String in ["c1", "c2", "metal", "matte", "nacre", "usure"]: Sauve.d.poss[sel].erase(k)
	_regle("x", null)

# --- Rato ---
var ray := 0; var vu := ""; var essaie := false # rayon ouvert ; vêtement essayé, pas encore à lui
const COULEURS := ["2c3036", "101114", "e8e6de", "7a1a1c", "b06a18", "1c4a2c", "18466e", "3a2a6a", "6a4a30", "8a8e94", "c8a878", "c03a6a"]
func _p_rato() -> void:
	_zone(); G.cadrer("rato"); _haut("Rato", "Son armoire"); var c := _panneau(430.0); var r: Dictionary = Sauve.d.rato; if not r.has("c"): r["c"] = {}
	var maj := func() -> void: vu = ""; Sauve.note(); jeu.habiller_rato(G.rato); jeu.habiller_rato(jeu.joueur.p); if jeu.cond: jeu.habiller_rato(jeu.cond)
	var choix := func(q: Array) -> HFlowContainer:
		var g := HFlowContainer.new(); g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8)
		for o: Array in q: g.add_child(UI.bouton(o[0], "", o[1], "plein" if o[2] else "verre", 46))
		return g
	c.add_child(choix.call(["Tenues", "Hauts", "Bas", "Pieds", "Gants", "Tête", "Pelage"].map(func(n: String) -> Array: var i: int = ["Tenues", "Hauts", "Bas", "Pieds", "Gants", "Tête", "Pelage"].find(n); return [n, func() -> void: ray = i; aller("rato", false), ray == i]))); c.add_child(HSeparator.new())
	if ray == 0:
		c.add_child(UI.texte("Looks complets", 20, 700))
		for t: Array in Garderobe.TENUES:
			var ok: bool = (t[1] as Array).all(func(i: String) -> bool: return Garderobe.a_moi(i)); var n: int = (t[1] as Array).filter(func(i: String) -> bool: return not Garderobe.a_moi(i)).size()
			c.add_child(UI.bouton(t[0] if ok else "%s  ·  il manque %d" % [t[0], n], "", func() -> void:
				if not ok: _bulle(t[0], "Encore %d vêtement%s à obtenir" % [n, "s" if n > 1 else ""], "verrou", UI.ORANGE); return
				for k in 4: if t[1][k] != "" or k == 3: Garderobe.mettre(r, t[1][k], "gants")
				if t[1][1] == "": Garderobe.mettre(r, t[1][0])
				maj.call(); aller("rato", false), "verre", 50))
	elif ray <= 4:
		var k: String = Garderobe.RAYONS[ray - 1][0]; var P := Garderobe.porte(r, k); if k == "bas" and Garderobe.entier(r): P = "?"
		if vu != "" and Garderobe.A[vu].r != k: vu = ""
		var L := Garderobe.rayon(k); if k == "gants": L.push_front("")
		if vu != "":
			var q: Dictionary = Garderobe.A[vu]; var id := vu; c.add_child(UI.texte(q.nom, 22, 700))
			if q.has("gain"): var z := UI.texte("Se gagne : " + Garderobe.condition(vu), 18, 600, UI.OR); z.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; c.add_child(z)
			else: c.add_child(UI.bouton("Acheter  ·  %s" % UI.nombre(q.prix), "credit", func() -> void: _acheter(q.prix, func() -> void: Garderobe.prendre(id); Garderobe.mettre(r, id); maj.call(); aller("rato", false)), "or", 58))
		elif P != "" and P != "?":
			for m: Array in Garderobe.A[P].ch: c.add_child(UI.texte(m[1], 20, 700)); c.add_child(_pastilles(COULEURS, Garderobe.teinte(r, P, m[0]), func(h: String) -> void: Garderobe.teindre(r, P, m[0], h); maj.call(); aller("rato", false), 46))
		c.add_child(HSeparator.new())
		for id: String in L:
			var a := Garderobe.a_moi(id); var q: Dictionary = Garderobe.A.get(id, {}); var t := "Rien" if id == "" else String(q.nom); if not a: t += "  ·  " + ("à gagner" if q.has("gain") else UI.nombre(q.prix))
			c.add_child(UI.bouton(t, "", func() -> void:
				if a: Garderobe.mettre(r, id, k); maj.call()
				else: vu = id; var e: Dictionary = r.duplicate(true); Garderobe.mettre(e, id); Garderobe.habiller(G.rato, e)
				essaie = vu != ""; aller("rato", false), "plein" if (vu == id if vu != "" else P == id) else "verre", 48))
	elif ray == 5:
		for q: Array in [["Tête", "tete", [["Rien", ""], ["Casquette", "casquette"], ["Bonnet", "bonnet"], ["Casque", "casque"], ["Audio", "audio"]]], ["Yeux", "yeux", [["Rien", ""], ["Lunettes", "lunettes"]]]]:
			c.add_child(UI.texte(q[0], 20, 700)); c.add_child(choix.call((q[2] as Array).map(func(o: Array) -> Array: return [o[0], func() -> void: r[q[1]] = o[1]; maj.call(); aller("rato", false), r.get(q[1], "") == o[1]])))
		c.add_child(UI.texte("Couleur", 20, 700)); c.add_child(_pastilles(COULEURS, r.c.get("10", ""), func(h: String) -> void: r.c["10"] = h; maj.call(); aller("rato", false), 46))
	else: c.add_child(UI.texte("Pelage", 20, 700)); c.add_child(_pastilles(["6a5a4e", "2a2622", "a08a74", "c8bca8", "4a4a50", "8a5a34"], r.c.get("7", ""), func(h: String) -> void: r.c["7"] = h; maj.call(); aller("rato", false), 46))

# --- invocation ---
func _p_invoquer() -> void:
	_zone(); var v5 := Gacha.vedette(ban); G.montrer(v5); G.cadrer("banniere"); _haut("Invocation", ""); var S := UI.segments(Gacha.BAN.map(func(q: Dictionary) -> String: return q.nom), ban, func(i: int) -> void: ban = i; aller("invoquer", false), 46.0 if not bas() else 38.0); R.add_child(S); UI.ancre(S, Control.PRESET_CENTER_TOP, 40, 30); var f := Catalogue.fiche(v5); var p := UI.verre(28, 24, 20); var c := UI.colonne(10); c.custom_minimum_size.x = 350; p.add_child(c)
	c.add_child(UI.ligne(8, [UI.etoiles(5, 24), UI.pousse(), UI.texte("Vedette", 17, 700, UI.OR)])); c.add_child(UI.texte(f.nom, 38, 800)); var t := UI.texte(f.texte, 18, 500, Color(1, 1, 1, 0.80)); t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; c.add_child(t)
	var r4 := UI.ligne(8); for q: String in Gacha.vedettes4(ban): var k := PanelContainer.new(); k.add_theme_stylebox_override("panel", UI.marges(UI.boite(Color(UI.RARE[4], 0.22), 14), 6, 4)); k.add_child(UI.vignette(q, 118)); r4.add_child(k)
	if not bas(): c.add_child(r4)
	var g: Dictionary = Sauve.d.gacha; var n := Gacha.reste(); c.add_child(UI.jauge(float(g.p5) / 80.0, UI.OR, 350, 8)); c.add_child(UI.texte("5★ garanti dans %d invocations%s" % [n, "\nLa prochaine 5★ sera la vedette" if g.sur else ""], 17, 600, Color(1, 1, 1, 0.85))); if Gacha.premier(): c.add_child(UI.texte("Bienvenue : 5★ assuré dans ta première série de 10", 17, 700, UI.VERT))
	c.add_child(UI.bouton("Chances et historique", "info", func() -> void: aller("chances"), "verre", 46)); R.add_child(p); UI.ancre(p, Control.PRESET_CENTER_LEFT, 34, 10); UI.apparait(p, 0.0)
	var B := UI.ligne(14); for q: int in [1, 10]: var b := UI.bouton("Invoquer ×%d   ·   %s" % [q, UI.nombre(q * Gacha.PRIX)], "eclat", func() -> void: _invoquer(q), "or" if q == 10 else "plein", 68); B.add_child(b)
	R.add_child(B); UI.ancre(B, Control.PRESET_BOTTOM_RIGHT, -34, -30)
func _p_chances() -> void:
	_zone(); _haut("Chances et historique"); var c := _panneau(760.0 if not bas() else 640.0); for q: Array in [["5★", "1 % par invocation. La chance monte dès la 60e et la 80e est garantie.", UI.OR], ["Vedette", "Une 5★ sur deux est la vedette. Si ce n’est pas elle, la suivante l’est toujours.", UI.OR], ["4★", "8 % par invocation, une garantie tous les 10.", UI.RARE[4]], ["3★", "Le reste. Un double augmente le rang du véhicule (5 au maximum) et rend des éclats.", UI.RARE[3]]]: var t := UI.texte(q[1], 18, 500, Color(1, 1, 1, 0.85)); t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; t.size_flags_horizontal = Control.SIZE_EXPAND_FILL; var a := UI.texte(q[0], 20, 800, q[2]); a.custom_minimum_size.x = 92; c.add_child(UI.ligne(10, [a, t]))
	var z := UI.texte("Les éclats se gagnent en jouant : premiers podiums, cadeau du jour, doubles, boutique en crédits. Aucun achat réel.", 17, 500, UI.GRIS); z.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; c.add_child(z); c.add_child(HSeparator.new()); c.add_child(UI.texte("Dernières invocations", 20, 700)); var H: Array = Sauve.d.gacha.histo
	if H.is_empty(): c.add_child(UI.texte("Aucune pour l’instant.", 17, 500, UI.GRIS))
	for q: Array in H.slice(0, 40): var f := Catalogue.fiche(q[0]); c.add_child(UI.ligne(10, [UI.texte(f.nom, 18, 600, UI.RARE[f.etoiles]), UI.pousse(), UI.etoiles(f.etoiles, 15)]))
func _invoquer(n: int) -> void:
	if occupe: return
	if not Sauve.payer(0, n * Gacha.PRIX): _bulle("Pas assez d’éclats", "Courses, cadeau du jour ou boutique", "eclat", UI.ORANGE); Sons.son("refus", 0.6); return
	occupe = true; saute = false; var r := Gacha.tirer(n, ban); var m := 3; for q: Dictionary in r: m = maxi(m, q.e)
	_vide(); var C := {3: Color(0.25, 0.60, 1.0), 4: Color(0.66, 0.34, 1.0), 5: Color(1.0, 0.62, 0.16)}; if Sons.I: Sons.I.jouer("invocation")
	await G.eteindre(); await G.arrivee_comete(C[m]); await get_tree().create_timer(0.42).timeout
	var i := 0
	for q: Dictionary in r:
		if saute and q.e < 5: i += 1; continue
		_vide(); if i > 0: G.noir(); G.impact(C[q.e]); await get_tree().create_timer(0.16).timeout
		await G.reveler(q.id, C[q.e], n > 1 and q.e < 5); _resultat(q, i, n); Sons.son("revele%d" % int(q.e), 0.9)
		if q.e == 5: G.impact(C[5])
		await get_tree().create_timer(0.35).timeout; await touche; i += 1
	occupe = false; G.rallumer()
	if n > 1: _bilan(r)
	else: aller("invoquer", false)
func _resultat(q: Dictionary, i: int, n: int) -> void: ## nom et étoiles qui claquent une à une
	var f := Catalogue.fiche(q.id); var s := UI.ligne(6); var c := UI.colonne(2, [s, UI.ombre(UI.texte(f.nom, 66 if not bas() else 50, 800), 0.6, 14), UI.ombre(UI.texte("%s · %s" % [f.marque, Catalogue.type(q.id)], 23, 500, Color(1, 1, 1, 0.85)))]); var p := UI.verre(14, 14, 5, Color(UI.VERT, 0.75) if q.neuf else Color(1, 1, 1, 0.18)); p.add_child(UI.texte("Nouveau" if q.neuf else "Rang %d   %s" % [q.rang, q.bonus], 19, 700)); p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; c.add_child(UI.vide(0, 4)); c.add_child(p)
	R.add_child(c); UI.ancre(c, Control.PRESET_BOTTOM_LEFT, 54, -54); UI.apparait(c, 20.0)
	for k in int(q.e): var e := UI.icone("etoile", 42, UI.RARE[q.e]); s.add_child(e); e.pivot_offset = Vector2(21, 21); e.scale = Vector2.ONE * 2.6; e.modulate.a = 0.0; var w := e.create_tween(); w.tween_interval(0.10 + k * 0.11); w.tween_callback(func() -> void: Sons.son("etoile", 0.42, 0.9 + 0.09 * k)); w.set_parallel(); w.tween_property(e, "modulate:a", 1.0, 0.08); w.tween_property(e, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if n > 1:
		var k := UI.ombre(UI.texte("%d / %d" % [i + 1, n], 20, 600, Color(1, 1, 1, 0.8))); R.add_child(k); UI.ancre(k, Control.PRESET_TOP_LEFT, 40, 34); var b := UI.bouton("Passer", "suivant", func() -> void: saute = true; touche.emit(), "verre", 54); R.add_child(b); b_passer = b; UI.ancre(b, Control.PRESET_TOP_RIGHT, -34, 28)
	var h := UI.ombre(UI.texte("Touche l’écran pour continuer", 18, 500, Color(1, 1, 1, 0.65))); R.add_child(h); UI.ancre(h, Control.PRESET_BOTTOM_RIGHT, -44, -40)
func _bilan(r: Array) -> void: ## les dix résultats et ce que rendent les doublons
	var cr := 0; var ec := 0; for q: Dictionary in r: cr += int(q.cr); ec += int(q.ec)
	var la := minf(208.0, (R.size.x - 84.0) / 5.0); var pt := la < 200.0; var tt := 12 if pt else 14 # petit téléphone : cartes plus étroites, pour que les cinq tiennent
	_vide(); G.cadrer("liste"); page = "invoquer"; R.add_child(_fond()); var g := GridContainer.new(); g.columns = 5; g.add_theme_constant_override("h_separation", 12); g.add_theme_constant_override("v_separation", 12); var k := 0; r.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.e > b.e)
	for q: Dictionary in r:
		var b := _fiche(q.id, true, q.e == 5, func() -> void: sel = q.id; aller("vehicules"), "", la)
		if q.neuf: var t := UI.verre(10, 9, 2, Color(UI.VERT, 0.85)); t.add_child(UI.texte("Nouveau", 14, 700)); t.position = Vector2(10, 9); b.add_child(t)
		else:
			var l := UI.ligne(3 if pt else 5, [UI.texte("Rang %d" % q.rang, tt, 700)]); var t := UI.verre(10, 7 if pt else 9, 2, Color(0.05, 0.06, 0.08, 0.72)); t.add_child(l); t.mouse_filter = Control.MOUSE_FILTER_IGNORE; t.position = Vector2(6 if pt else 10, 9); b.add_child(t)
			if int(q.cr) > 0: l.add_child(UI.icone("credit", tt)); l.add_child(UI.texte(UI.nombre(q.cr), tt, 700))
			l.add_child(UI.icone("eclat", tt, Color(0.60, 0.82, 1.0))); l.add_child(UI.texte(UI.nombre(q.ec), tt, 700))
		g.add_child(b); b.modulate.a = 0.0; var w := b.create_tween(); w.tween_interval(0.05 * k); w.tween_property(b, "modulate:a", 1.0, 0.22); k += 1
	var ti := UI.colonne(0, [UI.ombre(UI.texte("Tes invocations", 38, 800))]); if ec > 0: ti.add_child(UI.ombre(UI.texte("Doublons : %s+%s éclats" % ["+%s crédits · " % UI.nombre(cr) if cr > 0 else "", UI.nombre(ec)], 18, 600, Color(1, 1, 1, 0.85))))
	for l: Label in ti.get_children(): l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var c := UI.colonne(26 if not bas() else 16, [ti, g]); R.add_child(c); UI.ancre(c, Control.PRESET_CENTER, 0, -30); var B := UI.ligne(14, [UI.bouton("Terminer", "coche", func() -> void: aller("invoquer", false), "verre", 62), UI.bouton("Encore ×10   ·   1 600", "eclat", func() -> void: _invoquer(10), "or", 62)]); R.add_child(B); UI.ancre(B, Control.PRESET_CENTER_BOTTOM, 0, -26)
func _fond() -> ColorRect: var f := ColorRect.new(); f.material = UI.flou(); f.color = Color(0.04, 0.05, 0.07, 0.5); UI.plein(f); f.mouse_filter = Control.MOUSE_FILTER_IGNORE; return f

# --- boutique ---
func _offres() -> Array: ## une 5★ par semaine et cinq véhicules par jour, payables en crédits
	var g := RandomNumberGenerator.new(); g.seed = hash(Time.get_date_string_from_system()); var S5: Array = Array(Catalogue.par_etoiles(5)); var L: Array = [[S5[(Gacha.semaine() * 5 + 3) % S5.size()], 620000]]
	for q: Array in [[4, 2, 165000], [3, 3, 45000]]: var P: Array = Array(Catalogue.par_etoiles(q[0])); for i in int(q[1]): var id: String = P.pop_at(g.randi() % P.size()); L.append([id, q[2]])
	return L
var offre := 0
func _p_boutique() -> void:
	_zone(); var O := _offres(); offre = clampi(offre, 0, O.size() - 1); var id: String = O[offre][0]; var prix: int = O[offre][1]; var a: bool = Sauve.d.poss.has(id); G.montrer(id); G.cadrer("liste"); _haut("Boutique", "Tout se paie avec ce que tu gagnes en jouant"); var fait := _recu(); var don := _don(int(Sauve.d.get("serie", 0)) % 7)
	var L := UI.ligne(10, [_article("Cadeau du jour", "Reviens demain" if fait else "%s crédits, %d éclats" % [UI.nombre(don[0]), don[1]], "cadeau", UI.OR, "Reçu" if fait else "Gratuit", fait, _cadeau)]); var k := 0
	for q: Array in [[160, 6000, "1 invocation"], [1600, 54000, "10 invocations"]]: L.add_child(_article("%s éclats" % UI.nombre(q[0]), q[2], "eclat", Color(0.36, 0.62, 1.0), UI.nombre(q[1]), false, func() -> void: _acheter(q[1], func() -> void: Sauve.gagner(0, q[0]); _bulle("%s éclats ajoutés" % UI.nombre(q[0]), "", "eclat"))))
	for q: Array in O: var n := k; var b := _fiche(q[0], Sauve.d.poss.has(q[0]), k == offre, func() -> void: offre = n; aller("boutique", false), "" if Sauve.d.poss.has(q[0]) else UI.nombre(q[1]), 236.0); L.add_child(b); k += 1
	var d := UI.defile(L, true); d.custom_minimum_size.y = 158; R.add_child(d); d.set_anchors_preset(Control.PRESET_BOTTOM_WIDE); d.offset_left = 30; d.offset_right = -30; d.offset_top = -180; d.offset_bottom = -22; _identite(id, -200); var m := UI.verre(24, 20, 16 if not bas() else 11); m.add_child(_mesures(id)); R.add_child(m); UI.ancre(m, Control.PRESET_TOP_RIGHT, -30, 96 if not bas() else 88)
	var B := UI.ligne(12, [UI.bouton("Voir au garage", "garage", func() -> void: sel = id; aller("vehicules"), "verre", 62) if a else UI.bouton("Acheter   ·   %s" % UI.nombre(prix), "credit", func() -> void: _offre(id, prix, false), "plein", 62)]); R.add_child(B); UI.ancre(B, Control.PRESET_BOTTOM_RIGHT, -30, -200)
func _offre(id: String, prix: int, a: bool) -> void:
	if a: sel = id; aller("vehicules"); return
	_acheter(prix, func() -> void: Gacha.donner(id); sel = id; Sauve.d.actif = id; _bulle(Catalogue.fiche(id).nom, "Ajouté à ton garage", "voiture", UI.VERT); aller.call_deferred("vehicules"))
func _article(t: String, d: String, i: String, c: Color, prix: String, off: bool, f: Callable) -> Control: ## carte d'article, au format des véhicules
	var p := UI.verre(22, 14, 12); p.custom_minimum_size = Vector2(196, 152); var r := PanelContainer.new(); r.add_theme_stylebox_override("panel", UI.marges(UI.boite(c, 14), 8, 8)); r.add_child(UI.icone(i, 28)); r.size_flags_vertical = Control.SIZE_SHRINK_CENTER; var b := UI.bouton(prix, "" if prix in ["Gratuit", "Reçu"] else "credit", f, "plein", 44); b.disabled = off
	var k := UI.colonne(6, [UI.ligne(10, [r, UI.colonne(-2, [UI.texte(t, 18, 700), UI.texte(d.get_slice(",", 0), 14, 500, UI.GRIS)] + ([UI.texte(d.get_slice(",", 1).strip_edges(), 14, 500, UI.GRIS)] if "," in d else []))]), UI.pousse(), b]); p.add_child(k); return p
func _acheter(prix: int, f: Callable) -> void: ## demande confirmation
	if not Sauve.d.infini and int(Sauve.d.credits) < prix: _bulle("Pas assez de crédits", "Il manque %s" % UI.nombre(prix - int(Sauve.d.credits)), "credit", UI.ORANGE); Sons.son("refus", 0.6); return
	_question("Dépenser %s crédits ?" % UI.nombre(prix), "Crédits illimités : rien ne sera retiré." if Sauve.d.infini else "Il te restera %s crédits." % UI.nombre(int(Sauve.d.credits) - prix), "Acheter", func() -> void: Sauve.payer(prix); Sons.son("ok", 0.8); Sons.son("credit", 0.5); f.call(); Sauve.ecrire(); if page == "boutique": aller("boutique", false))
func _question(t: String, d: String, oui: String, f: Callable, genre := "plein") -> void: ## boîte de dialogue
	var F := ColorRect.new(); dialogue = F; F.color = Color(0, 0, 0, 0.45); UI.plein(F); F.mouse_filter = Control.MOUSE_FILTER_STOP; R.add_child(F); var p := UI.verre(30, 30, 26, Color(0.10, 0.11, 0.14, 0.92)); var c := UI.colonne(12); c.custom_minimum_size.x = 420; p.add_child(c); for q: Array in [[t, 24, 700, UI.BLANC], [d, 18, 500, UI.GRIS]]: var l := UI.texte(q[0], q[1], q[2], q[3]); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; c.add_child(l)
	var a := UI.bouton("Annuler", "", func() -> void: F.queue_free(), "verre", 56); var b := UI.bouton(oui, "", func() -> void: F.queue_free(); f.call(), genre, 56); for q in [a, b]: q.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.add_child(UI.vide(0, 6)); c.add_child(UI.ligne(12, [a, b])); F.add_child(p); UI.ancre(p, Control.PRESET_CENTER); UI.apparait(p, 0.0)

# --- courses ---
func _ligne_course(i: String) -> Button:
	var c: Dictionary = Courses.C[i]; var b := Button.new(); b.custom_minimum_size = Vector2(0, 72); b.focus_mode = Control.FOCUS_ALL; var on := i == c_id
	for k: Array in [["normal", 0.16 if on else 0.0], ["hover", 0.20 if on else 0.08], ["pressed", 0.24]]: b.add_theme_stylebox_override(k[0], UI.boite(Color(1, 1, 1, k[1]), 18))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new()); var g := {"super": "e0202c", "f1": "e8720c", "gp": "e8720c", "sport": "3a7bff", "moto": "8a4aff", "cross": "3aa03a", "rallye": "b07a2a", "kart": "e8b010", "bateau": "18a0c8", "avion": "4a9ae0", "vol": "c83ab0", "duel": "505866"}; var r := PanelContainer.new(); r.add_theme_stylebox_override("panel", UI.marges(UI.boite(Color(String(g[c.cat])), 13), 9, 9)); r.add_child(UI.icone(c.ico, 28)); r.size_flags_vertical = Control.SIZE_SHRINK_CENTER; r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var L := UI.ligne(13, [UI.vide(1), r, UI.colonne(-1, [UI.coupe(UI.texte(c.nom, 19, 700)), UI.coupe(UI.texte(c.lieu, (17 if not bas() else 16), 500, UI.GRIS))])]); (L.get_child(2) as BoxContainer).alignment = BoxContainer.ALIGNMENT_CENTER; (L.get_child(2) as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for n in 4: var m := int(Sauve.d.gagne.get("%s_%d" % [i, n], 99)); var p := Panel.new(); p.custom_minimum_size = Vector2(11, 11) if not bas() else Vector2(8, 8); p.size_flags_vertical = Control.SIZE_SHRINK_CENTER; p.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_theme_stylebox_override("panel", UI.boite({1: UI.OR, 2: Color(0.80, 0.84, 0.90), 3: Color(0.80, 0.50, 0.28)}.get(m, Color(1, 1, 1, 0.14)), 6)); L.add_child(p)
	L.add_theme_constant_override("separation", 13 if not bas() else 8); L.add_child(UI.vide(8 if not bas() else 2)); UI.plein(L); b.add_child(L); b.pressed.connect(func() -> void: Sons.clic(); c_id = i; c_vid = ""; aller("courses", false)); return b
func _p_courses() -> void:
	if dans: _zone(); G.cadrer("liste"); R.add_child(_fond())
	var np := Sauve.podiums(); _haut("Courses", "%d podium%s" % [np, "s" if np > 1 else ""]); var c: Dictionary = Courses.C[c_id]; var T := Courses.trace(c_id); var gp := UI.verre(28, 12, 12); R.add_child(gp); gp.anchor_bottom = 1.0; gp.offset_left = 30; gp.offset_right = 30 + (430 if not bas() else 384); gp.offset_top = 100; gp.offset_bottom = -26; var L := UI.colonne(2); var act: Button = null
	for i: String in Courses.C: var b := _ligne_course(i); L.add_child(b); if i == c_id: act = b
	var sc := UI.defile(L); gp.add_child(sc); (func() -> void: if is_instance_valid(sc) and act: sc.ensure_control_visible(act)).call_deferred()
	var p := UI.verre(28, 26, 22); R.add_child(p); p.anchor_right = 1.0; p.anchor_bottom = 1.0; p.offset_left = gp.offset_right + 14; p.offset_right = -30; p.offset_top = 100; p.offset_bottom = -26; var tout := UI.colonne(14); p.add_child(tout); var f := UI.colonne(12 if not bas() else 8); var ds := UI.defile(f); ds.size_flags_vertical = Control.SIZE_EXPAND_FILL; tout.add_child(ds)
	var ph := UI.photo("res://assets/ui/courses/%s.jpg" % c_id, Vector2(0, 268 if not bas() else 112)); f.add_child(ph); var K := UI.ligne(8)
	for q: Array in ([["drapeau", ("%d tours" % c.tours if c.tours > 1 else "1 tour") if c.tours > 0 else "Sprint"], ["gps", "%.1f km" % (float(T.L) * 0.001 * maxf(c.tours, 1.0))], ["voiture", Courses.CAT[c.cat][0]], [{"clair": "soleil", "nuages": "nuage", "pluie": "neige" if c_id == "couronne" else "pluie", "brume": "brume", "orage": "orage"}[c.m], "%02d:%02d" % [int(c.h), int(fmod(c.h, 1.0) * 60.0)]], ["volant", "%d pilotes" % (int(c.n) + 1)]] as Array).slice(0, 5 if not bas() else 2): var k := UI.verre(13, 11, 5, Color(0.05, 0.06, 0.08, 0.45)); k.add_child(UI.ligne(7, [UI.icone(q[0], 19), UI.texte(q[1], 16, 600)])); K.add_child(k)
	var a := UI.colonne(3, [UI.ombre(UI.texte(c.lieu, 18 if not bas() else 16, 600, Color(1, 1, 1, 0.86))), UI.ombre(UI.texte(c.nom, 40 if not bas() else 27, 800), 0.5, 12), UI.vide(0, 3), K]); ph.add_child(a); UI.ancre(a, Control.PRESET_BOTTOM_LEFT, 22 if not bas() else 14, -18 if not bas() else -11)
	var plan := Control.new(); plan.mouse_filter = Control.MOUSE_FILTER_IGNORE; ph.add_child(plan); plan.set_anchors_preset(Control.PRESET_RIGHT_WIDE); plan.offset_left = -270.0 if not bas() else -140.0; plan.offset_top = 14; plan.offset_right = -14; plan.offset_bottom = -14; plan.draw.connect(func() -> void: _trace(plan, T)); if not bas(): f.add_child(UI.long(c.txt, 18, 500, Color(1, 1, 1, 0.82)))
	f.add_child(UI.segments(Courses.NIV.map(func(q: Array) -> String: return q[0]), c_niv, func(i: int) -> void: c_niv = i; aller("courses", false), 48.0)); var cat: Array = Courses.CAT[c.cat]; var E := Courses.eligibles(c_id); E.sort_custom(func(x: String, y: String) -> bool: return Courses.indice(x) > Courses.indice(y)); if not cat[2] in E: E.append(cat[2])
	if c_vid == "" or not c_vid in E: c_vid = E[0]
	var V := UI.ligne(10); for q: String in E: var pret: bool = not Sauve.d.poss.has(q); var b := _fiche(q, true, q == c_vid, func() -> void: c_vid = q; aller("courses", false), "", 190.0 if not bas() else 158.0, bas()); V.add_child(b); var ip := UI.verre(10, 8, 2, Color(0, 0, 0, 0.45)); ip.add_child(UI.texte(("Prêté  ·  %d" if pret else "Indice %d") % roundi(Courses.indice(q, Sauve.perso(q))), 14, 700)); ip.position = Vector2(10, 9); b.add_child(ip)
	var dv := UI.defile(V, true); dv.custom_minimum_size.y = 156 if not bas() else 106; f.add_child(dv); var rec: Variant = Sauve.d.records.get("%s_t" % c_id); var gain := int(roundf(float(c.prix) * float(Courses.NIV[c_niv][3]) * (1.0 if Sauve.d.poss.has(c_vid) else 0.6) / 50.0) * 50.0); var neuf: bool = int(Sauve.d.gagne.get("%s_%d" % [c_id, c_niv], 99)) > 1
	var pied := UI.ligne(14, [UI.colonne(0, [UI.texte("Victoire", (17 if not bas() else 16), 600, UI.GRIS), UI.ligne(7, [UI.icone("credit", 22, UI.TEINTE.credit), UI.texte(UI.nombre(gain), 22, 700)])])]); if neuf: pied.add_child(UI.colonne(0, [UI.texte("Première fois", (17 if not bas() else 16), 600, UI.GRIS), UI.ligne(7, [UI.icone("eclat", 22, UI.TEINTE.eclat), UI.texte("+%d" % int(160 * (1.0 + 0.5 * c_niv)), 22, 700)])]))
	if rec != null: pied.add_child(UI.colonne(0, [UI.texte("Ton record", (17 if not bas() else 16), 600, UI.GRIS), UI.texte(UI.chrono(float(rec)), 22, 700)]))
	pied.add_child(UI.pousse()); if not dans: pied.add_child(UI.bouton("Itinéraire" if not bas() else "", "gps", func() -> void: jeu.itineraire(Courses.depart(c_id).origin); retour_ici = []; pile.clear(); fermer(), "verre", 62))
	pied.add_child(UI.bouton("Participer", "drapeau", func() -> void: courir(c_id, c_niv, c_vid), "plein", 62)); tout.add_child(pied)
func _trace(c: Control, T: Dictionary) -> void: ## dessin du tracé
	var P: PackedVector3Array = T.P; var a := Vector2(1e9, 1e9); var b := -a; for q in P: a = a.min(Vector2(q.x, q.z)); b = b.max(Vector2(q.x, q.z))
	var s := c.size - Vector2(24, 24); var k := minf(s.x / maxf(b.x - a.x, 1.0), s.y / maxf(b.y - a.y, 1.0)); var o := c.size * 0.5 - (a + b) * 0.5 * k; var L := PackedVector2Array(); var d0 := 0 if T.b else int(T.d); var f0: int = P.size() if T.b else int(T.f)
	for i in range(d0, f0, maxi(P.size() / 260, 1)): L.append(o + Vector2(P[i].x, P[i].z) * k)
	if T.b: L.append(L[0])
	if L.size() < 2: return
	c.draw_polyline(L, Color(0, 0, 0, 0.35), 9.0, true); c.draw_polyline(L, UI.BLANC, 4.5, true); c.draw_circle(L[0], 8.0, UI.VERT, true, -1.0, true); if not T.b: c.draw_circle(L[-1], 8.0, UI.ROUGE, true, -1.0, true)
func courir(i: String, n: int, v: String) -> void: ## lance une course depuis n'importe quel menu
	if occupe: return
	occupe = true; dernier = {}; await fondu(1.0, 0.25); _vide(); if dans: G.fermer(); jeu.main.monde(true); jeu.cam.make_current()
	flou.visible = false; dans = false; ouvert = false; page = ""; jeu.joueur.visible = false; get_tree().paused = false; jeu.hud.visible = true; jeu.courses.hud.visible = true; occupe = false; jeu.hud.voile.color.a = 1.0; jeu.courses.lancer(i, n, v, true); await get_tree().create_timer(0.2).timeout; voile.color.a = 0.0

# --- carte ---
func _p_carte() -> void:
	if dans: _zone()
	carte = CarteVue.new(); carte.jeu = jeu; carte.ronde = false; UI.plein(carte); R.add_child(carte); carte.mouse_filter = Control.MOUSE_FILTER_STOP; var p: Vector3 = jeu.pos() if not dans else (retour_ici[0] if retour_ici.size() > 0 else Vector3.ZERO); carte.centre = Vector2(p.x, p.z); carte.ech = clampf(jeu.hud.mini.ech, 420.0, 3000.0); _pente_carte(); tw_carte = create_tween(); tw_carte.tween_method(func(x: float) -> void: if is_instance_valid(carte): carte.ech = x; _pente_carte(); carte.rafraichir(), carte.ech, 3400.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT); var bouge := [0.0]
	carte.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT: carte.centre -= e.relative / carte.size.y * carte.ech; bouge[0] += e.relative.length()
		elif e is InputEventMagnifyGesture: _zoom_carte(1.0 / e.factor, e.position)
		elif e is InputEventMouseButton:
			if e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP: _zoom_carte(0.86, e.position)
			elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN: _zoom_carte(1.16, e.position)
			elif e.button_index == MOUSE_BUTTON_LEFT:
				if e.pressed: bouge[0] = 0.0
				elif bouge[0] < 9.0: _toucher_carte(e.position)
		carte.centre = carte.centre.clamp(Vector2(-6000, -6000), Vector2(6000, 6000)); carte.rafraichir()); carte.rafraichir.call_deferred(); R.add_child(UI.fondu_bord(false, 150.0, 0.55)); R.add_child(UI.fondu_bord(true, 130.0, 0.5)); _haut("Carte", jeu.explo.resume())
	var B := UI.colonne(10, [UI.bouton("", "plus", func() -> void: _zoom_carte(0.7, carte.size * 0.5), "nuit", 56), UI.bouton("", "moins", func() -> void: _zoom_carte(1.42, carte.size * 0.5), "nuit", 56), UI.bouton("", "gps", func() -> void: carte.centre = Vector2(p.x, p.z); carte.rafraichir(), "nuit", 56)]); R.add_child(B); UI.ancre(B, Control.PRESET_CENTER_RIGHT, -30, 0)
	if dans: return
	var L := UI.ligne(10); for q: Array in LIEUX: L.add_child(UI.bouton(q[0], q[1], func() -> void: _question("%s" % q[0], "Voyage immédiat, avec ton véhicule." if q.size() < 5 else "Plongée immédiate, à bord du Nautile.", "Y aller", func() -> void: voyager(q)), "nuit", 50))
	var d := UI.defile(L, true); d.custom_minimum_size.y = 56; R.add_child(d); d.set_anchors_preset(Control.PRESET_BOTTOM_WIDE); d.offset_left = 30; d.offset_right = -30; d.offset_top = -80; d.offset_bottom = -24
var tw_carte: Tween
func _pente_carte() -> void: carte.pente = 0.88 * (1.0 - smoothstep(1300.0, 3000.0, carte.ech)) ## vue de dessus de loin, immeubles en relief de près
func _zoom_carte(k: float, e: Vector2) -> void:
	if tw_carte: tw_carte.kill()
	var a := carte.monde(e); carte.ech = clampf(carte.ech * k, 420.0, 11000.0); _pente_carte(); carte.centre += a - carte.monde(e); carte.rafraichir()
func _toucher_carte(e: Vector2) -> void:
	if dans: return
	var w := carte.monde(e)
	for r: Dictionary in jeu.reperes:
		if carte.ecran(r.p).distance_to(e) > 24.0: continue
		if r.has("course"): c_id = r.course; c_vid = ""; aller("courses"); return
		w = r.p; break
	if jeu.but != Vector3.INF and carte.ecran(Vector2(jeu.but.x, jeu.but.z)).distance_to(e) < 26.0: jeu.itineraire(Vector3.INF)
	else: jeu.itineraire(Vector3(w.x, World.height(w.x, w.y), w.y))
	carte.rafraichir()
func voyager(q: Array) -> void: ## déplacement rapide
	if jeu.inter.actif: jeu.inter.fermer()
	occupe = true; await fondu(1.0, 0.25); occupe = false; pile.clear(); fermer(); var a: Array = q[2]; var p := Vector3(a[0], World.height(a[0], a[1]) + 1.0, a[1]); var y: float = a[2]; var r := Reseau.pres(p); if r.has("p") and r.d < 160.0 and q.size() < 5: p = r.p + Vector3.UP * 0.8; y = atan2(-r.dir.x, -r.dir.z)
	if q.size() > 4: p.y = q[4]
	jeu.main.sol.force(p); var g: String = Catalogue.fiche(Sauve.d.actif).genre; var gv: String = jeu.veh.genre if jeu.veh else ""
	if q.size() > 4:
		if gv == "sousmarin": jeu.veh.poser(p, y)
		else: jeu.mettre_au_volant("nautile", p, y)
	elif gv != "" and not gv in ["bateau", "sousmarin"]: jeu.veh.poser(p, y)
	elif gv != "": jeu.mettre_au_volant(Sauve.d.actif if not g in ["bateau", "sousmarin"] else "mistral", p, y)
	else: jeu.joueur.placer(p, y)
	jeu.cam.coupe = true; for i in 12: await get_tree().process_frame
	fondu(0.0, 0.45)

# --- statistiques ---
func _p_stats() -> void:
	if dans: _zone(); R.add_child(_fond())
	_haut("Statistiques"); var p := UI.verre(28, 28, 12); R.add_child(p); p.custom_minimum_size.x = 800; UI.ancre(p, Control.PRESET_CENTER_TOP, 0, 100); var c := UI.colonne(0); p.add_child(c); var s: Dictionary = Sauve.d.stats; var km := float(s.km)
	var L: Array = [["gps", "Distance parcourue", "", "%.1f km" % km if km < 100.0 else "%s km" % UI.nombre(int(km))], ["vitesse", "Vitesse maximale", "", UI.vitesse(float(s.vmax))], ["drapeau", "Courses terminées", "", UI.nombre(int(s.courses))], ["trophee", "Victoires", "Chaque première place compte", UI.nombre(int(s.victoires))], ["etoile", "Podiums", "Un seul par course et par niveau", "%d sur %d" % [Sauve.podiums(), Courses.C.size() * Courses.NIV.size()]], ["carte", "Lieux découverts", "Coffres ouverts : %d sur %d" % [Sauve.d.explo.c.size(), jeu.explo.coffres.size()], "%d sur %d" % [jeu.explo.trouves(), jeu.explo.lieux.size()]], ["voiture", "Véhicules possédés", "", "%d sur %d" % [(Sauve.d.poss.size() - Sauve.d.admin.size()), Catalogue.V.size()]]]
	for i in L.size():
		if i > 0: var h := ColorRect.new(); h.color = Color(1, 1, 1, 0.08); h.custom_minimum_size.y = 1; c.add_child(h)
		var q: Array = L[i]; var t := UI.colonne(-1, [UI.texte(q[1], 20, 600)]); t.alignment = BoxContainer.ALIGNMENT_CENTER; if q[2] != "": t.add_child(UI.texte(q[2], (17 if not bas() else 16), 500, UI.GRIS))
		var l := UI.ligne(16, [UI.icone(q[0], 28), t, UI.pousse(), UI.texte(q[3], 26, 700)]); l.custom_minimum_size.y = 84 if not bas() else 62; c.add_child(l)
	UI.apparait(p, 0.0)

# --- réglages ---
func _p_reglages() -> void:
	if dans: _zone(); R.add_child(_fond())
	_haut("Réglages"); var p := UI.verre(28, 28, 22); R.add_child(p); p.anchor_left = 0.5; p.anchor_right = 0.5; p.anchor_bottom = 1.0; p.offset_left = -400; p.offset_right = 400; p.offset_top = 100; p.offset_bottom = -26; var c := UI.colonne(8); p.add_child(UI.defile(c)); var S: Dictionary = Sauve.d.reglages; var li := func(t: String, d: String, w: Control) -> void:
		var k := UI.colonne(-1, [UI.texte(t, 20, 600)] + ([UI.long(d, 17 if not bas() else 16, 500, UI.GRIS)] if d != "" else [])); k.alignment = BoxContainer.ALIGNMENT_CENTER; k.size_flags_horizontal = Control.SIZE_EXPAND_FILL; var l := UI.ligne(12, [k, w]); l.custom_minimum_size.y = 58; c.add_child(l); var h := ColorRect.new(); h.color = Color(1, 1, 1, 0.08); h.custom_minimum_size.y = 1; c.add_child(h)
	var met := func(k: String, v: Variant) -> void: S[k] = v; Sauve.note(); jeu.appliquer_reglages()
	var tit := func(t: String) -> void: c.add_child(UI.vide(0, 6)); c.add_child(UI.texte(t, 17, 700, UI.ACCENT.lightened(0.18)))
	tit.call("Monde"); li.call("Saison", "En automatique, elle change tous les deux jours de jeu", UI.segments(["Auto", "Printemps", "Été", "Automne", "Hiver"], int(S.get("saison", 0)), func(i: int) -> void: met.call("saison", i), 44.0))
	tit.call("Image"); li.call("Qualité", "Fluide vise 120 images par seconde", UI.segments(["Auto", "Fluide", "Équilibre", "Beauté"], int(S.qualite) + 1, func(i: int) -> void: met.call("qualite", i - 1), 44.0)); if not Cmd.tactile: li.call("Plein écran", "", UI.bascule(get_window().mode >= Window.MODE_FULLSCREEN, func(o: bool) -> void: get_window().mode = Window.MODE_FULLSCREEN if o else Window.MODE_MAXIMIZED))
	li.call("Compteur d’images", "", UI.bascule(bool(S.get("ips", false)), func(o: bool) -> void: met.call("ips", o))); tit.call("Son"); li.call("Volume général", "", UI.curseur(S.volume, 0, 1, func(v: float) -> void: met.call("volume", v)))
	for q: Array in [["Moteurs", "Le tien et ceux des autres", "v_moteurs"], ["Monde", "Nature, ville, pneus, chocs", "v_monde"], ["Menus", "Clics et annonces", "v_menus"]]: li.call(q[0], q[1], UI.curseur(float(S.get(q[2], 0.8)), 0, 1, func(v: float) -> void: met.call(q[2], v)))
	tit.call("Conduite"); li.call("Conduite", "De la plus facile à la plus exigeante", UI.segments(["Simple", "Normale", "Réaliste"], Conduite.pilotage, func(i: int) -> void: met.call("pilotage", i), 44.0)); li.call("Trajectoire idéale en course", "", UI.bascule(bool(S.get("ligne", true)), func(o: bool) -> void: met.call("ligne", o))); li.call("Unité", "", UI.segments(["km/h", "mph"], 0 if S.unite == "km/h" else 1, func(i: int) -> void: met.call("unite", ["km/h", "mph"][i]), 44.0)); li.call("Densité du trafic", "", UI.curseur(S.trafic, 0, 1.5, func(v: float) -> void: met.call("trafic", v))); li.call("Tremblements de caméra", "", UI.curseur(S.secousses, 0, 1, func(v: float) -> void: met.call("secousses", v))); li.call("Essence et batterie", "Coupé : le réservoir reste plein", UI.bascule(bool(S.get("essence", true)), func(o: bool) -> void: met.call("essence", o))); li.call("Ralenti sur les gros chocs", "Jamais en course", UI.bascule(bool(S.get("ralenti", true)), func(o: bool) -> void: met.call("ralenti", o))); li.call("Vibrations", "Manette et téléphone Android", UI.bascule(bool(S.get("vibrations", true)), func(o: bool) -> void: met.call("vibrations", o)))
	tit.call("Commandes"); li.call("Sensibilité du regard", "", UI.curseur(S.sensi, 0.2, 2.5, func(v: float) -> void: met.call("sensi", v))); li.call("Inverser l’axe vertical en vol", "Flèches, manette et doigt" if not Cmd.tactile else "", UI.bascule(bool(S.inverse), func(o: bool) -> void: met.call("inverse", o); Cmd.inverse = o))
	if not Cmd.tactile: for q: Array in [["Conduire", "Z Q S D ou flèches"], ["Frein à main · Nitro", "Espace · Maj"], ["Moto : lever une roue, saltos", "Flèches haut et bas"], ["Moto en l’air : plané", "Espace"], ["Monter, descendre, valider", "E"], ["Caméra · Regarder derrière", "V · B"], ["Garage · Carte · Pause", "G · M · Échap"], ["Klaxon · Phares", "H · L"], ["En vol : monter · descendre", "S · Z"], ["En vol : tourner", "Q · D"], ["Avion : plus · moins de gaz", "Maj · Ctrl"], ["Avion : palonnier", "Flèches gauche et droite"], ["Hélicoptère, engin volant : avancer · reculer", "Maj · Ctrl"], ["En vol : nitro", "Espace"], ["Sous-marin, marcheur : monter · baisser", "Espace · Ctrl"], ["Voiture volante : décoller, atterrir", "F"], ["Revenir sur la route", "R"], ["Station, lavage, dépannage", "T"]]: li.call(q[0], "", UI.texte(q[1], 18, 600, UI.GRIS))
	tit.call("Partie"); li.call("Mode admin", "Ouvre tous les véhicules. Le couper retire seulement ceux qu’il a prêtés", UI.bascule(not Sauve.d.admin.is_empty(), _admin)); li.call("Crédits et éclats illimités", "Rien n’est retiré à l’achat. Ton vrai solde revient en le coupant", UI.bascule(bool(Sauve.d.infini), func(o: bool) -> void: Sauve.infini(o); for i in 2: if is_instance_valid(soldes[i]): soldes[i].text = Sauve.montant(["credits", "eclats"][i]))); li.call("Recommencer à zéro", "Efface véhicules, records et monnaies", UI.bouton("Effacer", "", func() -> void: _question("Tout effacer ?", "Tu perdras définitivement tous tes véhicules, records, crédits et éclats.", "Effacer", _effacer, "danger"), "danger", 48))

var soldes: Array = [] # crédits et éclats affichés en haut
func _admin(o: bool) -> void:
	Sauve.admin(o); sel = ""; dernier = {}
	if dans: G.montrer(String(Sauve.d.actif)); G._collection()

func _effacer() -> void:
	Sauve.remise_a_zero(); sel = ""; dernier = {}; suite = {}; pile.clear()
	if dans: G.ouvrir(); aller("accueil", false)
	else: fermer(); entrer_garage()

# --- pause ---
func _p_pause() -> void:
	var c := UI.colonne(12); c.custom_minimum_size.x = 340; var course: bool = jeu.courses.etat != ""; c.add_child(UI.ombre(UI.texte("Pause", 52, 800))); c.add_child(UI.ombre(UI.texte(Courses.C[jeu.courses.id].nom if course else " · ".join(Lieux.ou(jeu.pos()).reduce(func(l: Array, q: String) -> Array: return l if q == "" or q in l else l + [q], [])), 20, 600, Color(1, 1, 1, 0.9)))); c.add_child(UI.vide(0, 10)); var L: Array = [["Reprendre", "lecture", fermer, "plein"]]
	if jeu.piste.actif: L.append_array([["Retour au garage", "garage", func() -> void: _vers_garage(), "verre"], ["Revenir au départ", "reset", func() -> void: fermer(); jeu.replacer(), "verre"]])
	elif course: L.append_array([["Recommencer", "reset", func() -> void: fermer(); jeu.courses.recommencer(), "verre"], ["Abandonner", "sortir", func() -> void: fermer(); jeu.courses.quitter(), "verre"]])
	else: L.append_array([["Garage", "garage", func() -> void: _vers_garage(), "verre"], ["Courses", "drapeau", func() -> void: aller("courses"), "verre"], ["Carte", "carte", func() -> void: aller("carte"), "verre"]])
	if not jeu.piste.actif: L.append(["Statistiques", "trophee", func() -> void: aller("stats"), "verre"])
	L.append(["Réglages", "reglages", func() -> void: aller("reglages"), "verre"]); if not Cmd.tactile: L.append(["Quitter le jeu", "fermer", func() -> void: Sauve.ecrire(); get_tree().quit(), "verre"])
	for q: Array in L: var b := UI.bouton(q[0], q[1], q[2], q[3], 58 if not bas() else 50); c.add_child(b)
	R.add_child(c); UI.ancre(c, Control.PRESET_CENTER_LEFT, 70, 0); UI.apparait(c, 0.0); _monnaies()
func _vers_garage() -> void: fermer(); entrer_garage()
