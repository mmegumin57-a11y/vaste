class_name Menu extends CanvasLayer
## Tous les menus : titre, garage (accueil, véhicules, atelier, Rato, invocation, boutique), courses, carte, statistiques, réglages, pause.
const COUL := ["b3121a", "d8320c", "e8720c", "f0b010", "f4e04a", "63a50c", "1c7a3c", "0c7a6a", "18a8c0", "1f6fd8", "14306e", "3a2a9a", "7a2ab0", "c8389a", "f08ab0", "6a3a1c", "c8a878", "e8e6de", "f4f4f4", "a8acb2", "5a5e64", "2c3036", "101114", "0a1018"]
const NEONS := ["ff2a3a", "ff7a18", "ffd23a", "4aff5a", "24f0d0", "2a9aff", "7a4aff", "ff3ac8", "f4f8ff"]
const FIN := [["Verni", 0.0, 0.0, 0.0], ["Métallisé", 0.65, 0.0, 0.0], ["Nacré", 0.45, 0.0, 1.0], ["Satiné", 0.35, 0.5, 0.0], ["Mat", 0.1, 1.0, 0.0], ["Chrome", 1.0, 0.0, 0.0]]
const PERF := [["moteur", "Moteur", "vitesse", "Puissance et vitesse de pointe"], ["pneus", "Pneus", "pneu", "Adhérence en virage"], ["freins", "Freins", "frein", "Distance de freinage"], ["turbo", "Nitro", "eclair", "À installer, puis recharge plus vite"]]
const LIEUX := [["Garage Hélios", "garage", [100, 402, PI], 0], ["Port-Solane", "boutique", [430, 2560, 0.0], 1], ["Vieux-Port", "ancre", [60, 2700, PI], 1], ["Circuit de la Cala", "drapeau", [2470, 2140, 0.6], 6], ["Lac des Brumes", "brume", [-1500, 90, 1.4], 4], ["Académie des Étoiles", "etoile", [-2500, -420, 1.1], 4], ["Arbre-Soleil", "soleil", [980, -1600, 0.4], 5], ["Col de la Couronne", "neige", [-1024, -1980, 0.0], 3], ["Île de Nacre", "drapeau", [-130, 3560, 0.0], 6], ["Village de Cimeblanche", "neige", [62, -2350, 0.6], 3], ["Station de Cimeblanche", "neige", [-634, -2700, 1.2], 3], ["Pyramides", "etoile", [2140, 698, -2.9], 2], ["Arkaïne", "etoile", [3084, 107, -1.3], 2], ["Grand Canyon", "vitesse", [3060, -371, -0.8], 2], ["Mer de sable", "pneu", [2740, 1270, 0.8], 2], ["Cratère Ardent", "eclair", [2890, -2560, 0.3], 8], ["Jungle de Sélène", "moto", [-2100, 1500, 0.0], 7], ["Aérodrome", "avion", [800, 1262, -1.22], 0], ["Thalassa, la cité engloutie", "ancre", [2060, 3410, PI], 6, -20.0], ["Chutes de Thalassa", "ancre", [2060, 3960, 0.0], 6, -170.0], ["Trou bleu et sa grotte", "ancre", [3240, 3462, PI], 6, -14.0], ["Station Abysse", "ancre", [2842, 3842, 0.86], 6, -128.0]] # quatre valeurs : à terre ; une cinquième : profondeur, on y va en sous-marin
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
const VUES := [[-1453.9, 99.3, -189.1], [-1446.3, 118.9, 43.7], [-1861.2, 118.7, 538.6], [-1722.8, 103.2, 518.2], [-1413.1, 84.2, -1010.1]]
var vue := 2
var dialogue: Control; var b_passer: Button
var ferme_f := -9 # image où le menu s’est fermé
var heure_t := 18.15
var haut_t := 2.3
var vedette: Vehicule
func titre() -> void: ## une supercar au bord du lac des Brumes, face à l'Académie
	ouvert = true; page = "titre"; jeu.main_au_joueur(false); jeu.souris(false); jeu.hud.visible = false; jeu.occupe = true; voile.color.a = 1.0; var m: Node3D = jeu.main; m.atmos.tod = heure_t; m.meteo.imposer("brume", 1e6); m.meteo.brusque(); var cam: Camera3D = m.cam; cam.fixe = true; cam.fov = 31.0; jeu.trafic.suspendre(true)
	var q: Array = VUES[vue]; var p := Vector3(q[0], q[1], q[2]); var but := Vector3(-2766, p.y, -260); var u := (but - p).normalized(); var r := u.cross(Vector3.UP); var dir := Vector3.ZERO
	var rr := Reseau.pres(p); dir = Vector3(rr.dir.x, 0, rr.dir.z).normalized(); p = rr.p
	if dir.dot(u) < 0.0: dir = -dir
	m.sol.force(p); vedette = jeu.creer("aurion", p + Vector3.UP * 0.6, atan2(-dir.x, -dir.z)); vedette.main = 1.0; vedette.m.feu = 1.0
	var t := UI.texte("VASTE", 168 if not bas() else 116, 800); var f: FontVariation = (UI.police(800) as FontVariation).duplicate(); f.spacing_glyph = 34; t.add_theme_font_override("font", f); UI.ombre(t, 0.20, 26); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	R.add_child(UI.fondu_bord(false, 380.0, 0.38)); R.add_child(UI.fondu_bord(true, 260.0, 0.60)); R.add_child(t); UI.ancre(t, Control.PRESET_CENTER_TOP, 17, 84 if not bas() else 36); var a := UI.ombre(UI.texte("Appuie pour jouer", 24, 600), 0.45, 10); R.add_child(a); UI.ancre(a, Control.PRESET_CENTER_BOTTOM, 0, -52); var w := a.create_tween().set_loops(); w.tween_property(a, "modulate:a", 0.35, 1.1).set_trans(Tween.TRANS_SINE); w.tween_property(a, "modulate:a", 1.0, 1.1).set_trans(Tween.TRANS_SINE)
	var x := 0.0; var cadre := func() -> void: var k := smoothstep(0.0, 1.0, x); cam.global_position = p - u * lerpf(12.5, 11.0, k) - r * lerpf(0.4, 2.0, k) + Vector3.UP * lerpf(haut_t, haut_t + 0.5, k); cam.look_at(cam.global_position + u * 100.0 + r * 1.5 + Vector3.UP * 1.1, Vector3.UP)
	for i in 50: cadre.call(); await get_tree().process_frame
	fondu(0.0, 1.4)
	while page == "titre":
		x = minf(x + get_process_delta_time() / 60.0, 1.0); cadre.call()
		if appui_t and voile.color.a <= 0.6: appui_t = false; _quitter_titre()
		await get_tree().process_frame
var appui_t := false # touché pendant l’ouverture : on part dès que l’image est visible
func _quitter_titre() -> void:
	if occupe: return
	if voile.color.a > 0.6: appui_t = true; return
	Sons.clic(); occupe = true; await fondu(1.0, 0.5); page = ""; _vide(); jeu.retirer(vedette); jeu.trafic.suspendre(false); jeu.main.atmos.tod = Sauve.d.heure; jeu.main.meteo.fixe = false; jeu.main.meteo.reste = 60.0; jeu.main.cam.fixe = false; ouvert = false; occupe = false; entrer_garage()

# --- ouverture et fermeture ---
func entrer_garage(p := "accueil") -> void: ## depuis le monde : fondu, monde en pause, hall
	if occupe or ouvert and dans: return
	occupe = true; jeu.occupe = true; jeu.main_au_joueur(false); jeu.souris(false); await fondu(1.0, 0.28)
	var v: Vehicule = jeu.veh if is_instance_valid(jeu.veh) else null; retour_ici = [jeu.pos(), jeu.cap(), v != null]; jeu.hud.visible = false; get_tree().paused = true; jeu.main.monde(false); G = jeu.hall(); G.ouvrir(); dans = true; ouvert = true; pile.clear(); flou.visible = false; aller(p, false)
	for i in 3: await get_tree().process_frame
	occupe = false; fondu(0.0, 0.45)
	if not Sauve.alerte.is_empty(): _bulle(Sauve.alerte[0], Sauve.alerte[1], "info", UI.ORANGE, 7.0); Sauve.alerte = []
func sortir_garage(ici := false) -> void: ## vers le monde, au volant du véhicule choisi
	if occupe: return
	occupe = true; await fondu(1.0, 0.25); _vide(); G.fermer(); jeu.main.monde(true); jeu.joueur.visible = jeu.veh == null; get_tree().paused = false; dans = false; ouvert = false; page = ""; jeu.hud.visible = true; jeu.occupe = false
	var id: String = Sauve.d.actif; var d := place(id); var p: Vector3 = d[0]; var y: float = d[1]
	var vol := false; if ici and not retour_ici.is_empty(): d = jeu.endroit(id, retour_ici[0], retour_ici[1]); p = d[0]; y = d[1]; vol = d[2]
	jeu.main.sol.force(p); var nv: Vehicule = jeu.mettre_au_volant(id, p, y)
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
	carte = null
	for c in R.get_children(): R.remove_child(c); c.queue_free()
func aller(p: String, empiler := true) -> void:
	if empiler and page != "" and page != p: pile.append(page)
	if p != "atelier": essai = {}
	page = p; Sons.son("page", 0.45); _vide(); call("_p_" + p)
func retour() -> void:
	if occupe: return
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
	var c := UI.colonne(-2, [UI.ombre(UI.texte(t, 36, 800))]); if sous != "": c.add_child(UI.ombre(UI.texte(sous, 18, 500, UI.GRIS)))
	c.alignment = BoxContainer.ALIGNMENT_CENTER; L.add_child(c); R.add_child(L); UI.ancre(L, Control.PRESET_TOP_LEFT, 30, 24); _monnaies()
func _monnaies() -> void:
	var p := UI.verre(24, 18, 9); p.add_child(UI.ligne(9, [UI.icone("credit", 26), UI.texte(UI.nombre(int(Sauve.d.credits)), 21, 700), UI.vide(8), UI.icone("eclat", 26, Color(0.60, 0.82, 1.0)), UI.texte(UI.nombre(int(Sauve.d.eclats)), 21, 700)])); R.add_child(p); UI.ancre(p, Control.PRESET_TOP_RIGHT, -30, 28)
func _zone() -> Control: ## surface qui fait tourner le plateau
	R.add_child(UI.fondu_bord(false, 190.0, 0.42)); R.add_child(UI.fondu_bord(true, 380.0, 0.62)); var z := UI.plein(Control.new()); z.mouse_filter = Control.MOUSE_FILTER_STOP; R.add_child(z); z.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton:
			if e.button_index == MOUSE_BUTTON_LEFT: G.glisse = e.pressed
			elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP: G.zoom = clampf(G.zoom - 0.06, 0.62, 1.25)
			elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN: G.zoom = clampf(G.zoom + 0.06, 0.62, 1.25)
		elif e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT: G.tourner(e.relative)
		elif e is InputEventMagnifyGesture: G.zoom = clampf(G.zoom / e.factor, 0.62, 1.25)); return z
func _identite(id: String, y: float) -> void: ## nom, marque, étoiles, indice
	var f := Catalogue.fiche(id); var p := Sauve.perso(id); var ip := UI.verre(12, 11, 3, Color(1, 1, 1, 0.14)); ip.add_child(UI.texte("Indice %d" % roundi(Courses.indice(id, p)), 18, 700)); var l := UI.ligne(10, [UI.etoiles(f.etoiles, 24), UI.vide(2), ip]); if int(p.get("rang", 0)) > 0: var r := UI.verre(12, 11, 3, Color(UI.OR, 0.30)); r.add_child(UI.texte("Rang %d" % int(p.rang), 18, 700)); l.add_child(r)
	var c := UI.colonne(1, [l, UI.ombre(UI.texte(f.nom, 52 if not bas() else 42, 800), 0.6, 12), UI.ombre(UI.texte("%s · %s" % [f.marque, Catalogue.type(id)], 21, 500, Color(1, 1, 1, 0.80)))]); R.add_child(c); UI.ancre(c, Control.PRESET_BOTTOM_LEFT, 36, y); UI.apparait(c, 14.0)
func _mesures(id: String, tout := false) -> Control: ## barres de performances réelles, améliorations et rang compris ; tout : avec les freins et la nitro
	var f := Catalogue.fiche(id); var v := Vehicule.valeurs(id, Sauve.perso(id)); var L := UI.colonne(9 if not bas() else 5); var M: Array = [["Vitesse", UI.vitesse(v.vmax), float(v.vmax) / 430.0], ["Accélération", "%d ch" % int(float(v.kw) * 1.36), sqrt(minf(float(v.kw) / float(f.kg), 1.0))], ["Adhérence", "%.2f g" % float(v.grip), float(v.grip) / 2.5], ["Tout-terrain", "", maxf(float(f.off), 0.04)]]
	if tout: M.append_array([["Freinage", "+%d %%" % roundi((v.frein - 1.0) * 100.0), (v.frein - 1.0) / 0.21]])
	if tout and (Catalogue.nitro(id) > 0 or int(Sauve.perso(id).get("turbo", 0)) > 0): M.append_array([["Recharge de la nitro", "+%d %%" % roundi((v.turbo - 1.0) * 100.0), (v.turbo - 1.0) / 0.66]])
	for q: Array in M:
		var t := UI.ligne(8, [UI.texte(q[0], 17, 600), UI.pousse(), UI.texte(q[1], 17, 500, UI.GRIS)]); L.add_child(UI.colonne(5, [t, UI.jauge(q[2], UI.BLANC, 268, 6)]))
	return L

# --- accueil du garage ---
func _p_accueil() -> void:
	_zone(); sel = Sauve.d.actif; G.montrer(sel); G.cadrer("accueil"); var h: float = Sauve.d.heure; var t := UI.colonne(-2, [UI.ombre(UI.texte("Garage Hélios", 40, 800)), UI.ombre(UI.texte("%02d:%02d  ·  Port-Solane" % [int(h), int(fmod(h, 1.0) * 60.0)], 19, 500, Color(1, 1, 1, 0.75)))]); R.add_child(t); UI.ancre(t, Control.PRESET_TOP_LEFT, 34, 24); _monnaies(); _identite(sel, -158)
	var D := UI.verre(34, 14, 12); var L := UI.ligne(0 if bas() else 6); D.add_child(L); var c := 66.0 if bas() else 74.0
	for a: Array in [["Véhicules", "voiture", "3a9bff", "0a5be0", "vehicules"], ["Atelier", "peinture", "ff8a5a", "e0431a", "atelier"], ["Rato", "chapeau", "ffb65a", "e07a10", "rato"], ["Invoquer", "etoile", "b07aff", "5a28d8", "invoquer"], ["Boutique", "boutique", "4ae07a", "109a44", "boutique"], ["Courses", "drapeau", "ff5a6a", "c8142c", "courses"], ["Carte", "carte", "3ad8d0", "0a8a98", "carte"], ["Stats", "trophee", "ffd24a", "c88a08", "stats"], ["Réglages", "reglages", "a0a6b0", "5a606c", "reglages"]]: L.add_child(UI.app(a[0], a[1], Color(String(a[2])), Color(String(a[3])), func() -> void: aller(a[4]), c))
	R.add_child(D); UI.ancre(D, Control.PRESET_CENTER_BOTTOM, 0, -20); UI.apparait(D, 30.0)
	var b := UI.bouton("Conduire", "volant", func() -> void: sortir_garage(), "plein", 72); var B := UI.colonne(10); B.alignment = BoxContainer.ALIGNMENT_END
	if retour_ici.size() > 0 and (retour_ici[0] as Vector3).distance_to(Vector3(100, 112, 402)) > 60.0: B.add_child(UI.bouton("Revenir où j’étais", "epingle", func() -> void: sortir_garage(true), "nuit", 54))
	B.add_child(b); R.add_child(B); UI.ancre(B, Control.PRESET_BOTTOM_RIGHT, -34, -158)
	if String(Sauve.d.cadeau) != Time.get_date_string_from_system(): var k := UI.bouton("Cadeau du jour", "cadeau", _cadeau, "or", 54); R.add_child(k); UI.ancre(k, Control.PRESET_TOP_LEFT if bas() else Control.PRESET_TOP_RIGHT, 34 if bas() else -30, 96 if bas() else 92)
func _cadeau() -> void: Sauve.d.cadeau = Time.get_date_string_from_system(); Sauve.gagner(3000, 160); Sons.son("credit", 0.8); Sauve.ecrire(); _bulle("Cadeau du jour", "+3 000 crédits · +160 éclats", "cadeau"); aller(page, false)
func _bulle(t: String, d: String, i: String, c := UI.BLEU, duree := 2.6) -> void: ## annonce par-dessus les menus
	var p := UI.verre(26, 18, 12); var r := PanelContainer.new(); r.add_theme_stylebox_override("panel", UI.marges(UI.boite(c, 12), 8, 8)); r.add_child(UI.icone(i, 26)); var k := UI.colonne(0, [UI.texte(t, 21, 700)]); if d != "": k.add_child(UI.texte(d, 17, 500, UI.GRIS))
	p.add_child(UI.ligne(14, [r, k, UI.vide(6)])); add_child(p); UI.ancre(p, Control.PRESET_CENTER_TOP, 0, 26); UI.apparait(p, -20.0); var w := p.create_tween(); w.tween_interval(duree); w.tween_property(p, "modulate:a", 0.0, 0.3); w.tween_callback(p.queue_free)

# --- véhicules ---
const GENRES := [["Tous", []], ["Autos", ["voiture"]], ["Motos", ["moto", "quad", "motovolante"]], ["Eau", ["bateau", "sousmarin", "aeroglisseur"]], ["Air", ["avion", "helico", "motovolante"]]]
func _p_vehicules() -> void:
	_zone(); if sel == "": sel = Sauve.d.actif
	G.montrer(sel); G.cadrer("liste"); _haut("Véhicules", "%d sur %d" % [Sauve.d.poss.size(), Catalogue.V.size()]); var S := UI.segments(GENRES.map(func(q: Array) -> String: return q[0]), filtre, func(i: int) -> void: filtre = i; aller("vehicules", false)); R.add_child(S); UI.ancre(S, Control.PRESET_CENTER_TOP, 0, 30)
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
const RAYONS := [["ail", "Aileron", "Appui à haute vitesse", ["Becquet", "GT", "Course"], [1800, 3600, 6500]], ["lame", "Avant", "Lame de pare-chocs", ["Sport", "Course"], [2200, 4200]], ["prise", "Capot", "Nourrit et refroidit le moteur", ["Prise d’air", "Carbone"], [2400, 4800]], ["jupe", "Bas de caisse", "", ["Sport", "Course"], [1600, 3200]], ["ailes", "Ailes", "Voie plus large, rivets apparents", ["Élargies"], [5200]], ["diff", "Diffuseur", "Plaque l’arrière au sol", ["Course"], [3400]], ["echap", "Échappement", "", ["Chrome", "Titane"], [1500, 3800]], ["toit", "Toit", "", ["Rampe de phares"], [1800]]]
const JANTES := [["etoile", "Étoile"], ["forgee", "Forgée"], ["treillis", "Treillis"], ["turbine", "Turbine"], ["monobloc", "Monobloc"]]
const JANTES_TT := [["acier", "Acier"], ["cercle", "Cerclée"], ["monobloc", "Monobloc"]]
const TEINTES_J := ["9ea1a6", "e8e6de", "2c3036", "101114", "8a5a24", "b08a3a", "b3121a", "1f6fd8"]
const ETRIERS := ["b3121a", "f0b010", "1f6fd8", "63a50c", "e8720c", "101114"]
var essai := {} # pièce essayée sur la voiture, pas encore achetée : k, v, nom, prix, code
func _onglets() -> Array:
	var T := ["Moteur", "Carrosserie", "Roues", "Peinture", "Finition", "Néon"] if not Modele.atelier(sel).is_empty() else ["Moteur", "Peinture", "Finition", "Néon"]
	if bas(): T.erase("Finition") # petit écran : tout doit tenir à gauche du panneau
	return T
func _p_atelier() -> void:
	_zone(); if sel == "" or not Sauve.d.poss.has(sel): sel = Sauve.d.actif
	var T := _onglets(); onglet = clampi(onglet, 0, T.size() - 1); var o: String = T[onglet]; G.montrer(sel); G.cadrer({"Moteur": "moteur", "Roues": "roues", "Carrosserie": "caisse"}.get(o, "atelier")); var f := Catalogue.fiche(sel); var p := Sauve.perso(sel); if not essai.is_empty(): var q := p.duplicate(); q[essai.k] = essai.v; G.essayer(q)
	_haut("Atelier", f.nom); var S := UI.segments(T, onglet, func(i: int) -> void: onglet = i; essai = {}; aller("atelier", false)); R.add_child(S); UI.ancre(S, Control.PRESET_CENTER_BOTTOM, -190 if bas() else 0, -30); var c := _panneau()
	match o:
		"Peinture":
			c.add_child(UI.texte("Couleur principale", 20, 700)); c.add_child(_pastilles(COUL, p.get("c1", f.c1), func(q: String) -> void: _regle("c1", q))); c.add_child(UI.vide(0, 2)); c.add_child(UI.texte("Couleur secondaire", 20, 700)); c.add_child(_pastilles(COUL, p.get("c2", f.c2), func(q: String) -> void: _regle("c2", q)))
			if "Carrosserie" in T: c.add_child(UI.texte("Bandes", 20, 700)); c.add_child(_choix(["Aucune", "Deux bandes", "Décalée", "Bas de caisse"], int(p.get("motif", 0)), func(i: int) -> void: _regle("motif", i if i > 0 else null)))
			c.add_child(UI.bouton("Peinture d’origine", "reset", _origine, "verre", 50))
			if not "Finition" in T: c.add_child(HSeparator.new()); _finition(c, p) # téléphone : même onglet
		"Finition": _finition(c, p)
		"Néon":
			c.add_child(UI.texte("Éclairage sous la caisse", 20, 700)); c.add_child(_pastilles(NEONS, p.get("neon", ""), func(q: String) -> void: _regle("neon", q))); c.add_child(UI.bouton("Éteindre", "fermer", func() -> void: _regle("neon", null), "verre", 52)); var n := UI.texte("Le néon éclaire la route la nuit et se reflète sur la chaussée mouillée.", 17, 500, UI.GRIS); n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; c.add_child(n)
		"Moteur":
			for q: Array in PERF:
				if q[0] == "turbo" and Catalogue.nitro(sel) == 0 and int(p.get("turbo", 0)) == 0: c.add_child(UI.ligne(12, [UI.icone(q[2], 32, UI.GRIS), UI.texte("Nitro", 20, 700, UI.GRIS), UI.pousse(), UI.texte("Réservée aux sportives", 16, 500, UI.GRIS)])); continue
				var n := int(p.get(q[0], 0)); var prix := int(roundf(float({3: 4000, 4: 9000, 5: 18000}[f.etoiles]) * [1.0, 2.2, 4.0, 0.0][n] / 100.0) * 100.0); var pts := UI.ligne(5); for i in 3: var d := Panel.new(); d.custom_minimum_size = Vector2(26, 7); d.size_flags_vertical = Control.SIZE_SHRINK_CENTER; d.add_theme_stylebox_override("panel", UI.boite(UI.VERT if i < n else Color(1, 1, 1, 0.18), 3.5)); pts.add_child(d)
				var b := UI.bouton("Max" if n >= 3 else UI.nombre(prix), "" if n >= 3 else "credit", func() -> void: _ameliorer(q[0], n + 1, prix), "verre" if n >= 3 else "plein", 50); b.disabled = n >= 3
				c.add_child(UI.ligne(12, [UI.icone(q[2], 32), UI.colonne(4, [UI.texte(q[1], 20, 700), pts]), UI.pousse(), b])); c.add_child(UI.texte(MOTEUR_VU[n] if q[0] == "moteur" and "Carrosserie" in T else q[3], 16, 500, UI.GRIS))
			c.add_child(HSeparator.new()); c.add_child(_mesures(sel, true))
		"Carrosserie":
			var A := Modele.atelier(sel); var tt := A.has("tt")
			for q: Array in RAYONS:
				var noms: Array = q[3]; var L := []; for i in noms.size(): if (String(q[0]) if q[0] == "ailes" else "%s%d" % [q[0], i + 1]) in A.p: L.append([i + 1, "Pare-buffle" if q[0] == "lame" and tt else noms[i], int(q[4][i])])
				if not L.is_empty(): _rayon(c, String(q[0]), String(q[1]), String(q[2]) if not tt else "", L, p)
			_rayon(c, "garde", "Hauteur", "Garde au sol", [[1, "Rehaussée" if tt else "Sport", 2600], [2, "Très haute" if tt else "Piste", 4600]], p)
		"Roues":
			var J := []; for q: Array in (JANTES_TT if Modele.atelier(sel).has("tt") else JANTES): J.append([q[0], q[1], 2800])
			_rayon(c, "jante", "Jantes", "", J, p); c.add_child(UI.texte("Couleur des jantes", 20, 700)); c.add_child(_pastilles(TEINTES_J, p.get("cjante", ""), func(q: String) -> void: _regle("cjante", q))); c.add_child(UI.texte("Étriers de frein", 20, 700)); c.add_child(_pastilles(ETRIERS, p.get("etrier", ""), func(q: String) -> void: _regle("etrier", q))); c.add_child(UI.bouton("Couleurs d’origine", "reset", func() -> void: Sauve.d.poss[sel].erase("cjante"); _regle("etrier", null), "verre", 50))
	if not essai.is_empty(): _caisse_essai(p)
func _finition(c: VBoxContainer, p: Dictionary) -> void:
	c.add_child(UI.texte("Finition de la peinture", 20, 700))
	for q: Array in FIN: var on: bool = p.has("metal") and is_equal_approx(p.metal, q[1]) and is_equal_approx(p.get("matte", 0.0), q[2]) and is_equal_approx(p.get("nacre", 0.0), q[3]); c.add_child(UI.bouton(q[0], "coche" if on else "", func() -> void: Sauve.d.poss[sel].merge({"metal": q[1], "matte": q[2], "nacre": q[3]}, true); _regle("x", null), "plein" if on else "verre", 56))
	if "Carrosserie" in _onglets(): c.add_child(UI.texte("Vitres", 20, 700)); c.add_child(_choix(["Origine", "Fumées", "Noires"], int(p.get("vitres", 0)), func(i: int) -> void: _regle("vitres", i if i > 0 else null)))
const MOTEUR_VU := ["Moteur d’origine", "Admission directe et durites", "Collecteurs et cache-culasses", "Préparation course complète"]
func _choix(noms: Array, act: int, f: Callable, marque := -1) -> HFlowContainer: ## étiquettes : une seule choisie ; marque : celle qu'on essaie
	var g := HFlowContainer.new(); g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8)
	for i in noms.size(): g.add_child(UI.bouton(noms[i], "", func() -> void: f.call(i), "or" if i == marque else ("plein" if i == act and marque < 0 else "verre"), 46))
	return g
func _prix(base: int) -> int: return int(roundf(base * float({3: 1.0, 4: 2.0, 5: 3.6}[Catalogue.fiche(sel).etoiles]) / 100.0) * 100.0)
func _rayon(c: VBoxContainer, k: String, titre: String, detail: String, L: Array, p: Dictionary) -> void: ## une famille de pièces : d'origine, puis chaque modèle ; toucher une pièce l'essaie sur la voiture
	c.add_child(UI.texte(titre, 20, 700)); if detail != "": c.add_child(UI.texte(detail, 16, 500, UI.GRIS))
	var noms := ["Origine"]; var act := 0; var mk := -1; var achats: Array = p.get("achats", [])
	for i in L.size():
		noms.append(L[i][1]); if str(p.get(k, 0)) == str(L[i][0]) or p.has(k) and L[i][0] is int and int(str(p[k])) == L[i][0]: act = i + 1
		if essai.get("k", "") == k and str(essai.v) == str(L[i][0]): mk = i + 1
	c.add_child(_choix(noms, act, func(i: int) -> void:
		if i == 0: essai = {}; _regle(k, null); return
		var code := "%s:%s" % [k, L[i - 1][0]]
		if code in achats: essai = {}; _regle(k, L[i - 1][0])
		else: essai = {"k": k, "v": L[i - 1][0], "nom": "%s %s" % [titre, L[i - 1][1] if String(L[i - 1][1]).length() < 3 else String(L[i - 1][1]).to_lower()], "prix": _prix(L[i - 1][2]), "code": code}; _rafraichir(), mk))
func _caisse_essai(p: Dictionary) -> void: ## barre d'achat de la pièce essayée
	var b := UI.verre(24, 18, 12); b.add_child(UI.ligne(14, [UI.colonne(0, [UI.texte(essai.nom, 20, 700), UI.texte("À l’essai", 16, 500, UI.GRIS)]), UI.vide(6), UI.bouton("", "fermer", func() -> void: essai = {}; _rafraichir(), "verre", 52), UI.bouton("Installer  %s" % UI.nombre(essai.prix), "credit", func() -> void:
		if not Sauve.payer(essai.prix): _bulle("Pas assez de crédits", "Il manque %s" % UI.nombre(essai.prix - int(Sauve.d.credits)), "credit", UI.ORANGE); Sons.son("refus", 0.6); return
		if not p.has("achats"): p["achats"] = []
		p.achats.append(essai.code); var k: String = essai.k; var v: Variant = essai.v; essai = {}; Sons.son("credit", 0.7); _regle(k, v), "plein", 52)])); R.add_child(b); UI.ancre(b, Control.PRESET_CENTER_BOTTOM, -190, -92); UI.apparait(b, 0.0)
func _rafraichir() -> void: ## reconstruit la page sans perdre la position dans la liste
	var y := 0; for n: Node in R.find_children("*", "ScrollContainer", true, false): y = maxi(y, (n as ScrollContainer).scroll_vertical)
	aller("atelier", false); await get_tree().process_frame; for n: Node in R.find_children("*", "ScrollContainer", true, false): (n as ScrollContainer).scroll_vertical = y

func _ameliorer(k: String, n: int, prix: int) -> void:
	if Sauve.payer(prix): _regle(k, n)
	else: _bulle("Pas assez de crédits", "Gagne des courses pour en obtenir", "credit", UI.ORANGE)
func _origine() -> void:
	for k: String in ["c1", "c2", "metal", "matte", "nacre"]: Sauve.d.poss[sel].erase(k)
	_regle("x", null)

# --- Rato ---
func _p_rato() -> void:
	_zone(); G.cadrer("rato"); _haut("Rato", "Ton pilote"); var c := _panneau(); var r: Dictionary = Sauve.d.rato; if not r.has("c"): r["c"] = {}
	var maj := func() -> void: Sauve.note(); jeu.habiller_rato(G.rato); if jeu.cond: jeu.habiller_rato(jeu.cond)
	for q: Array in [["Tête", "tete", [["Rien", ""], ["Casquette", "casquette"], ["Bonnet", "bonnet"], ["Casque", "casque"], ["Audio", "audio"]]], ["Yeux", "yeux", [["Rien", ""], ["Lunettes", "lunettes"]]]]:
		c.add_child(UI.texte(q[0], 20, 700)); var g := HFlowContainer.new(); g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8)
		for o: Array in q[2]: g.add_child(UI.bouton(o[0], "", func() -> void: r[q[1]] = o[1]; maj.call(); jeu.habiller_rato(jeu.joueur.p); aller("rato", false), "plein" if r.get(q[1], "") == o[1] else "verre", 46))
		c.add_child(g)
	for q: Array in [["Blouson", "1"], ["Pantalon", "2"], ["Chaussures", "3"], ["Détails", "10"], ["Pelage", "7"]]:
		c.add_child(UI.texte(q[0], 20, 700)); var T := ["2c3036", "101114", "e8e6de", "7a1a1c", "b06a18", "1c4a2c", "18466e", "3a2a6a", "6a4a30", "8a8e94", "c8a878", "c03a6a"] if q[1] != "7" else ["6a5a4e", "2a2622", "a08a74", "c8bca8", "4a4a50", "8a5a34"]
		c.add_child(_pastilles(T, r.c.get(q[1], ""), func(k: String) -> void: r.c[q[1]] = k; maj.call(); jeu.habiller_rato(jeu.joueur.p); aller("rato", false), 46))

# --- invocation ---
func _p_invoquer() -> void:
	_zone(); var v5 := Gacha.vedette(ban); G.montrer(v5); G.cadrer("banniere"); _haut("Invocation", ""); var S := UI.segments(Gacha.BAN.map(func(q: Dictionary) -> String: return q.nom), ban, func(i: int) -> void: ban = i; aller("invoquer", false)); R.add_child(S); UI.ancre(S, Control.PRESET_CENTER_TOP, 40, 30); var f := Catalogue.fiche(v5); var p := UI.verre(28, 24, 20); var c := UI.colonne(10); c.custom_minimum_size.x = 350; p.add_child(c)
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
	_zone(); var O := _offres(); offre = clampi(offre, 0, O.size() - 1); var id: String = O[offre][0]; var prix: int = O[offre][1]; var a: bool = Sauve.d.poss.has(id); G.montrer(id); G.cadrer("liste"); _haut("Boutique", "Tout se paie avec ce que tu gagnes en jouant"); var fait: bool = String(Sauve.d.cadeau) == Time.get_date_string_from_system()
	var L := UI.ligne(10, [_article("Cadeau du jour", "3 000 crédits, 160 éclats", "cadeau", UI.OR, "Reçu" if fait else "Gratuit", fait, _cadeau)]); var k := 0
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
	if int(Sauve.d.credits) < prix: _bulle("Pas assez de crédits", "Il manque %s" % UI.nombre(prix - int(Sauve.d.credits)), "credit", UI.ORANGE); Sons.son("refus", 0.6); return
	_question("Dépenser %s crédits ?" % UI.nombre(prix), "Il te restera %s crédits." % UI.nombre(int(Sauve.d.credits) - prix), "Acheter", func() -> void: Sauve.payer(prix); Sons.son("ok", 0.8); Sons.son("credit", 0.5); f.call(); Sauve.ecrire(); if page == "boutique": aller("boutique", false))
func _question(t: String, d: String, oui: String, f: Callable, genre := "plein") -> void: ## boîte de dialogue
	var F := ColorRect.new(); dialogue = F; F.color = Color(0, 0, 0, 0.45); UI.plein(F); F.mouse_filter = Control.MOUSE_FILTER_STOP; R.add_child(F); var p := UI.verre(30, 30, 26, Color(0.10, 0.11, 0.14, 0.92)); var c := UI.colonne(12); c.custom_minimum_size.x = 420; p.add_child(c); for q: Array in [[t, 24, 700, UI.BLANC], [d, 18, 500, UI.GRIS]]: var l := UI.texte(q[0], q[1], q[2], q[3]); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; c.add_child(l)
	var a := UI.bouton("Annuler", "", func() -> void: F.queue_free(), "verre", 56); var b := UI.bouton(oui, "", func() -> void: F.queue_free(); f.call(), genre, 56); for q in [a, b]: q.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.add_child(UI.vide(0, 6)); c.add_child(UI.ligne(12, [a, b])); F.add_child(p); UI.ancre(p, Control.PRESET_CENTER); UI.apparait(p, 0.0)

# --- courses ---
func _ligne_course(i: String) -> Button:
	var c: Dictionary = Courses.C[i]; var b := Button.new(); b.custom_minimum_size = Vector2(0, 72); b.focus_mode = Control.FOCUS_ALL; var on := i == c_id
	for k: Array in [["normal", 0.16 if on else 0.0], ["hover", 0.20 if on else 0.08], ["pressed", 0.24]]: b.add_theme_stylebox_override(k[0], UI.boite(Color(1, 1, 1, k[1]), 18))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new()); var g := {"super": "e0202c", "f1": "e8720c", "sport": "3a7bff", "moto": "8a4aff", "cross": "3aa03a", "rallye": "b07a2a", "kart": "e8b010", "bateau": "18a0c8", "avion": "4a9ae0", "vol": "c83ab0", "duel": "505866"}; var r := PanelContainer.new(); r.add_theme_stylebox_override("panel", UI.marges(UI.boite(Color(String(g[c.cat])), 13), 9, 9)); r.add_child(UI.icone(c.ico, 28)); r.size_flags_vertical = Control.SIZE_SHRINK_CENTER; r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var L := UI.ligne(13, [UI.vide(1), r, UI.colonne(-1, [UI.coupe(UI.texte(c.nom, 19, 700)), UI.coupe(UI.texte(c.lieu, 15, 500, UI.GRIS))])]); (L.get_child(2) as BoxContainer).alignment = BoxContainer.ALIGNMENT_CENTER; (L.get_child(2) as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for n in 4: var m := int(Sauve.d.gagne.get("%s_%d" % [i, n], 99)); var p := Panel.new(); p.custom_minimum_size = Vector2(11, 11) if not bas() else Vector2(8, 8); p.size_flags_vertical = Control.SIZE_SHRINK_CENTER; p.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_theme_stylebox_override("panel", UI.boite({1: UI.OR, 2: Color(0.80, 0.84, 0.90), 3: Color(0.80, 0.50, 0.28)}.get(m, Color(1, 1, 1, 0.14)), 6)); L.add_child(p)
	L.add_theme_constant_override("separation", 13 if not bas() else 8); L.add_child(UI.vide(8 if not bas() else 2)); UI.plein(L); b.add_child(L); b.pressed.connect(func() -> void: Sons.clic(); c_id = i; c_vid = ""; aller("courses", false)); return b
func _p_courses() -> void:
	if dans: _zone(); G.cadrer("liste"); R.add_child(_fond())
	var np := Sauve.podiums(); _haut("Courses", "%d podium%s" % [np, "s" if np > 1 else ""]); var c: Dictionary = Courses.C[c_id]; var T := Courses.trace(c_id); var gp := UI.verre(28, 12, 12); R.add_child(gp); gp.anchor_bottom = 1.0; gp.offset_left = 30; gp.offset_right = 30 + (430 if not bas() else 384); gp.offset_top = 100; gp.offset_bottom = -26; var L := UI.colonne(2); var act: Button = null
	for i: String in Courses.C: var b := _ligne_course(i); L.add_child(b); if i == c_id: act = b
	var sc := UI.defile(L); gp.add_child(sc); (func() -> void: if is_instance_valid(sc) and act: sc.ensure_control_visible(act)).call_deferred()
	var p := UI.verre(28, 26, 22); R.add_child(p); p.anchor_right = 1.0; p.anchor_bottom = 1.0; p.offset_left = gp.offset_right + 14; p.offset_right = -30; p.offset_top = 100; p.offset_bottom = -26; var tout := UI.colonne(14); p.add_child(tout); var f := UI.colonne(12 if not bas() else 8); var ds := UI.defile(f); ds.size_flags_vertical = Control.SIZE_EXPAND_FILL; tout.add_child(ds)
	var ph := UI.photo("res://assets/ui/courses/%s.jpg" % c_id, Vector2(0, 268 if not bas() else 112)); f.add_child(ph); var K := UI.ligne(8)
	for q: Array in ([["drapeau", ("%d tours" % c.tours if c.tours > 1 else "1 tour") if c.tours > 0 else "Sprint"], ["gps", "%.1f km" % (float(T.L) * 0.001 * maxf(c.tours, 1.0))], ["voiture", Courses.CAT[c.cat][0]], [{"clair": "soleil", "nuages": "nuage", "pluie": "neige" if c_id == "couronne" else "pluie", "brume": "brume", "orage": "orage"}[c.m], "%02d:%02d" % [int(c.h), int(fmod(c.h, 1.0) * 60.0)]], ["volant", "%d pilotes" % (int(c.n) + 1)]] as Array).slice(0, 5 if not bas() else 4): var k := UI.verre(13, 11, 5, Color(0.05, 0.06, 0.08, 0.45)); k.add_child(UI.ligne(7, [UI.icone(q[0], 19), UI.texte(q[1], 16, 600)])); K.add_child(k)
	var a := UI.colonne(3, [UI.ombre(UI.texte(c.lieu, 18, 600, Color(1, 1, 1, 0.86))), UI.ombre(UI.texte(c.nom, 40 if not bas() else 27, 800), 0.5, 12), UI.vide(0, 3), K]); ph.add_child(a); UI.ancre(a, Control.PRESET_BOTTOM_LEFT, 22 if not bas() else 14, -18 if not bas() else -11)
	var plan := Control.new(); plan.mouse_filter = Control.MOUSE_FILTER_IGNORE; ph.add_child(plan); plan.set_anchors_preset(Control.PRESET_RIGHT_WIDE); plan.offset_left = -270.0 if not bas() else -140.0; plan.offset_top = 14; plan.offset_right = -14; plan.offset_bottom = -14; plan.draw.connect(func() -> void: _trace(plan, T)); if not bas(): f.add_child(UI.long(c.txt, 18, 500, Color(1, 1, 1, 0.82)))
	f.add_child(UI.segments(Courses.NIV.map(func(q: Array) -> String: return q[0]), c_niv, func(i: int) -> void: c_niv = i; aller("courses", false), 48.0)); var cat: Array = Courses.CAT[c.cat]; var E := Courses.eligibles(c_id); E.sort_custom(func(x: String, y: String) -> bool: return Courses.indice(x) > Courses.indice(y)); if not cat[2] in E: E.append(cat[2])
	if c_vid == "" or not c_vid in E: c_vid = E[0]
	var V := UI.ligne(10); for q: String in E: var pret: bool = not Sauve.d.poss.has(q); var b := _fiche(q, true, q == c_vid, func() -> void: c_vid = q; aller("courses", false), "", 190.0 if not bas() else 158.0, bas()); V.add_child(b); var ip := UI.verre(10, 8, 2, Color(0, 0, 0, 0.45)); ip.add_child(UI.texte(("Prêté  ·  %d" if pret else "Indice %d") % roundi(Courses.indice(q, Sauve.perso(q))), 14, 700)); ip.position = Vector2(10, 9); b.add_child(ip)
	var dv := UI.defile(V, true); dv.custom_minimum_size.y = 156 if not bas() else 106; f.add_child(dv); var rec: Variant = Sauve.d.records.get("%s_t" % c_id); var gain := int(roundf(float(c.prix) * float(Courses.NIV[c_niv][3]) * (1.0 if Sauve.d.poss.has(c_vid) else 0.6) / 50.0) * 50.0); var neuf: bool = int(Sauve.d.gagne.get("%s_%d" % [c_id, c_niv], 99)) > 1
	var pied := UI.ligne(14, [UI.colonne(0, [UI.texte("Victoire", 15, 600, UI.GRIS), UI.ligne(7, [UI.icone("credit", 22), UI.texte(UI.nombre(gain), 22, 700)])])]); if neuf: pied.add_child(UI.colonne(0, [UI.texte("Première fois", 15, 600, UI.GRIS), UI.ligne(7, [UI.icone("eclat", 22, Color(0.6, 0.82, 1.0)), UI.texte("+%d" % int(160 * (1.0 + 0.5 * c_niv)), 22, 700)])]))
	if rec != null: pied.add_child(UI.colonne(0, [UI.texte("Ton record", 15, 600, UI.GRIS), UI.texte(UI.chrono(float(rec)), 22, 700)]))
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
	occupe = true; await fondu(1.0, 0.25); _vide(); if dans: G.fermer(); jeu.main.monde(true); jeu.cam.make_current()
	flou.visible = false; dans = false; ouvert = false; page = ""; jeu.joueur.visible = false; get_tree().paused = false; jeu.hud.visible = true; jeu.courses.hud.visible = true; occupe = false; jeu.hud.voile.color.a = 1.0; jeu.courses.lancer(i, n, v, true); await get_tree().create_timer(0.2).timeout; voile.color.a = 0.0

# --- carte ---
func _p_carte() -> void:
	if dans: _zone()
	carte = CarteVue.new(); carte.jeu = jeu; carte.ronde = false; UI.plein(carte); R.add_child(carte); carte.mouse_filter = Control.MOUSE_FILTER_STOP; var p: Vector3 = jeu.pos() if not dans else (retour_ici[0] if retour_ici.size() > 0 else Vector3.ZERO); carte.centre = Vector2(p.x, p.z); carte.ech = 3400.0; var bouge := [0.0]
	carte.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT: carte.centre -= e.relative / carte.size.y * carte.ech; bouge[0] += e.relative.length()
		elif e is InputEventMagnifyGesture: _zoom_carte(1.0 / e.factor, e.position)
		elif e is InputEventMouseButton:
			if e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP: _zoom_carte(0.86, e.position)
			elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN: _zoom_carte(1.16, e.position)
			elif e.button_index == MOUSE_BUTTON_LEFT:
				if e.pressed: bouge[0] = 0.0
				elif bouge[0] < 9.0: _toucher_carte(e.position)
		carte.centre = carte.centre.clamp(Vector2(-4000, -4000), Vector2(4000, 4000)); carte.rafraichir()); carte.rafraichir.call_deferred(); R.add_child(UI.fondu_bord(false, 150.0, 0.55)); R.add_child(UI.fondu_bord(true, 130.0, 0.5)); _haut("Carte", "Touche un point pour tracer l’itinéraire")
	var B := UI.colonne(10, [UI.bouton("", "plus", func() -> void: _zoom_carte(0.7, carte.size * 0.5), "nuit", 56), UI.bouton("", "moins", func() -> void: _zoom_carte(1.42, carte.size * 0.5), "nuit", 56), UI.bouton("", "gps", func() -> void: carte.centre = Vector2(p.x, p.z); carte.rafraichir(), "nuit", 56)]); R.add_child(B); UI.ancre(B, Control.PRESET_CENTER_RIGHT, -30, 0)
	if dans: return
	var L := UI.ligne(10); for q: Array in LIEUX: L.add_child(UI.bouton(q[0], q[1], func() -> void: _question("%s" % q[0], "Voyage immédiat, avec ton véhicule." if q.size() < 5 else "Plongée immédiate, à bord du Nautile.", "Y aller", func() -> void: voyager(q)), "nuit", 50))
	var d := UI.defile(L, true); d.custom_minimum_size.y = 56; R.add_child(d); d.set_anchors_preset(Control.PRESET_BOTTOM_WIDE); d.offset_left = 30; d.offset_right = -30; d.offset_top = -80; d.offset_bottom = -24
func _zoom_carte(k: float, e: Vector2) -> void: var a := carte.monde(e); carte.ech = clampf(carte.ech * k, 420.0, 9000.0); carte.centre += a - carte.monde(e); carte.rafraichir()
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
	var L: Array = [["gps", "Distance parcourue", "", "%.1f km" % km if km < 100.0 else "%s km" % UI.nombre(int(km))], ["vitesse", "Vitesse maximale", "", UI.vitesse(float(s.vmax))], ["drapeau", "Courses terminées", "", UI.nombre(int(s.courses))], ["trophee", "Victoires", "Chaque première place compte", UI.nombre(int(s.victoires))], ["etoile", "Podiums", "Un seul par course et par niveau", "%d sur %d" % [Sauve.podiums(), Courses.C.size() * Courses.NIV.size()]], ["voiture", "Véhicules possédés", "", "%d sur %d" % [(Sauve.d.poss.size() - Sauve.d.admin.size()), Catalogue.V.size()]]]
	for i in L.size():
		if i > 0: var h := ColorRect.new(); h.color = Color(1, 1, 1, 0.08); h.custom_minimum_size.y = 1; c.add_child(h)
		var q: Array = L[i]; var t := UI.colonne(-1, [UI.texte(q[1], 20, 600)]); t.alignment = BoxContainer.ALIGNMENT_CENTER; if q[2] != "": t.add_child(UI.texte(q[2], 15, 500, UI.GRIS))
		var l := UI.ligne(16, [UI.icone(q[0], 28), t, UI.pousse(), UI.texte(q[3], 26, 700)]); l.custom_minimum_size.y = 84 if not bas() else 62; c.add_child(l)
	UI.apparait(p, 0.0)

# --- réglages ---
func _p_reglages() -> void:
	if dans: _zone(); R.add_child(_fond())
	_haut("Réglages"); var p := UI.verre(28, 28, 22); R.add_child(p); p.anchor_left = 0.5; p.anchor_right = 0.5; p.anchor_bottom = 1.0; p.offset_left = -400; p.offset_right = 400; p.offset_top = 100; p.offset_bottom = -26; var c := UI.colonne(8); p.add_child(UI.defile(c)); var S: Dictionary = Sauve.d.reglages; var li := func(t: String, d: String, w: Control) -> void:
		var k := UI.colonne(-1, [UI.texte(t, 20, 600)] + ([UI.texte(d, 15, 500, UI.GRIS)] if d != "" else [])); k.alignment = BoxContainer.ALIGNMENT_CENTER; var l := UI.ligne(12, [k, UI.pousse(), w]); l.custom_minimum_size.y = 58; c.add_child(l); var h := ColorRect.new(); h.color = Color(1, 1, 1, 0.08); h.custom_minimum_size.y = 1; c.add_child(h)
	var met := func(k: String, v: Variant) -> void: S[k] = v; Sauve.note(); jeu.appliquer_reglages()
	var tit := func(t: String) -> void: c.add_child(UI.vide(0, 6)); c.add_child(UI.texte(t, 17, 700, UI.BLEU.lightened(0.35)))
	tit.call("Image"); li.call("Qualité", "Fluide vise 120 images par seconde", UI.segments(["Auto", "Fluide", "Équilibre", "Beauté"], int(S.qualite) + 1, func(i: int) -> void: met.call("qualite", i - 1), 44.0)); if not Cmd.tactile: li.call("Plein écran", "", UI.bascule(get_window().mode >= Window.MODE_FULLSCREEN, func(o: bool) -> void: get_window().mode = Window.MODE_FULLSCREEN if o else Window.MODE_MAXIMIZED))
	li.call("Compteur d’images", "", UI.bascule(bool(S.get("ips", false)), func(o: bool) -> void: met.call("ips", o))); tit.call("Son"); li.call("Volume général", "", UI.curseur(S.volume, 0, 1, func(v: float) -> void: met.call("volume", v))); li.call("Musique", "", UI.curseur(S.musique, 0, 1, func(v: float) -> void: met.call("musique", v)))
	tit.call("Conduite"); li.call("Aides de conduite", "Antidérapage et stabilité", UI.segments(["Non", "Moyen", "Fort"], [0, 1, 2][clampi(roundi(float(S.aide) * 2.0), 0, 2)], func(i: int) -> void: met.call("aide", i * 0.5), 44.0)); li.call("Trajectoire idéale en course", "", UI.bascule(bool(S.get("ligne", true)), func(o: bool) -> void: met.call("ligne", o))); li.call("Unité", "", UI.segments(["km/h", "mph"], 0 if S.unite == "km/h" else 1, func(i: int) -> void: met.call("unite", ["km/h", "mph"][i]), 44.0)); li.call("Densité du trafic", "", UI.curseur(S.trafic, 0, 1.5, func(v: float) -> void: met.call("trafic", v))); li.call("Tremblements de caméra", "", UI.curseur(S.secousses, 0, 1, func(v: float) -> void: met.call("secousses", v))); li.call("Vibrations", "Manette et téléphone Android", UI.bascule(bool(S.get("vibrations", true)), func(o: bool) -> void: met.call("vibrations", o)))
	tit.call("Commandes"); li.call("Sensibilité du regard", "", UI.curseur(S.sensi, 0.2, 2.5, func(v: float) -> void: met.call("sensi", v))); li.call("Inverser l’axe vertical en vol", "", UI.bascule(bool(S.inverse), func(o: bool) -> void: met.call("inverse", o); Cmd.inverse = o))
	if not Cmd.tactile: for q: Array in [["Conduire", "Z Q S D ou flèches"], ["Frein à main · Nitro", "Espace · Maj"], ["Monter, descendre, valider", "E"], ["Caméra · Regarder derrière", "V · B"], ["Garage · Carte · Pause", "G · M · Échap"], ["Klaxon · Phares · Radio", "H · L · N"], ["Voler, atterrir", "F"], ["Revenir sur la route", "R"]]: li.call(q[0], "", UI.texte(q[1], 18, 600, UI.GRIS))
	tit.call("Partie"); li.call("Mode admin", "Ouvre tous les véhicules. Le couper retire seulement ceux qu’il a prêtés", UI.bascule(not Sauve.d.admin.is_empty(), _admin)); li.call("Recommencer à zéro", "Efface véhicules, records et monnaies", UI.bouton("Effacer", "", func() -> void: _question("Tout effacer ?", "Tu perdras définitivement tous tes véhicules, records, crédits et éclats.", "Effacer", _effacer, "danger"), "danger", 48))

func _admin(o: bool) -> void:
	Sauve.admin(o); sel = ""
	if dans: G.montrer(String(Sauve.d.actif)); G._collection()

func _effacer() -> void:
	Sauve.remise_a_zero(); sel = ""; pile.clear()
	if dans: G.ouvrir(); aller("accueil", false)
	else: fermer(); entrer_garage()

# --- pause ---
func _p_pause() -> void:
	var c := UI.colonne(12); c.custom_minimum_size.x = 340; var course: bool = jeu.courses.etat != ""; c.add_child(UI.ombre(UI.texte("Pause", 52, 800))); c.add_child(UI.ombre(UI.texte(Courses.C[jeu.courses.id].nom if course else " · ".join(Lieux.ou(jeu.pos()).filter(func(q: String) -> bool: return q != "")), 20, 500, Color(1, 1, 1, 0.75)))); c.add_child(UI.vide(0, 10)); var L: Array = [["Reprendre", "lecture", fermer, "plein"]]
	if course: L.append_array([["Recommencer", "reset", func() -> void: fermer(); jeu.courses.recommencer(), "verre"], ["Abandonner", "sortir", func() -> void: fermer(); jeu.courses.quitter(), "verre"]])
	else: L.append_array([["Garage", "garage", func() -> void: _vers_garage(), "verre"], ["Courses", "drapeau", func() -> void: aller("courses"), "verre"], ["Carte", "carte", func() -> void: aller("carte"), "verre"]])
	L.append(["Statistiques", "trophee", func() -> void: aller("stats"), "verre"]); L.append(["Réglages", "reglages", func() -> void: aller("reglages"), "verre"]); if not Cmd.tactile: L.append(["Quitter le jeu", "fermer", func() -> void: Sauve.ecrire(); get_tree().quit(), "verre"])
	for q: Array in L: var b := UI.bouton(q[0], q[1], q[2], q[3], 58 if not bas() else 50); c.add_child(b)
	R.add_child(c); UI.ancre(c, Control.PRESET_CENTER_LEFT, 70, 0); UI.apparait(c, 0.0); _monnaies()
func _vers_garage() -> void: fermer(); entrer_garage()
