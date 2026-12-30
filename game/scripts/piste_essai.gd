class_name PisteEssai extends Node
## Essayer une pièce avant de l'acheter : circuit de la Cala, temps sec, routes vides. Rien n'est enregistré : ni la pièce, ni l'usure, ni les dégâts, ni les crédits. La partie (Sauve.d) n'est jamais modifiée ici.
const PISTE := "cala"
const DEPART := 494 # point du tracé où commence la ligne droite, 70 m avant la ligne d'arrivée
const CENT := 100.0 / 3.6
var jeu: Node
var actif := false
var id := ""
var piece := {} # pièce essayée, au format de l'atelier : k, v, nom, prix, code
var origine := {} # la voiture telle qu'elle est
var essaye := {} # la même avec la pièce
var apres := true # pièce montée ; faux : voiture d'origine
var memo := {} # heure, météo et itinéraire à remettre
var temps := [[-1.0, -1.0], [-1.0, -1.0]] # meilleures mesures [0 à 100 km/h, arrêt depuis 100 km/h], avant puis après
var t0 := -1.0 # chrono en cours, négatif : pas lancé
var d0 := -1.0 # distance de freinage en cours
var s_ := 0.0 # vitesse à l'instant d'avant
var panneau: PanelContainer
func perso() -> Dictionary: return essaye if apres else origine
func depart() -> Array: ## [position, cap]
	if not Catalogue.fiche(id).genre in ["voiture", "moto", "quad"]: return Menu.place(id) # bateaux, avions… : leur départ habituel
	var T := Courses.trace(PISTE); var a: Vector3 = T.P[DEPART]; var q: Vector3 = T.P[DEPART + 4] - a; q.y = 0.0
	return [a - q.normalized().cross(Vector3.UP) * float(T.E[DEPART]) + Vector3.UP * 0.55, atan2(-q.x, -q.z)]
func lancer(v: String, q: Dictionary) -> void:
	actif = true; id = v; piece = q.duplicate(); origine = Sauve.perso(v).duplicate(true); essaye = origine.duplicate(true); essaye[q.k] = q.v; apres = true; temps = [[-1.0, -1.0], [-1.0, -1.0]]
	var m: Node3D = jeu.main; memo = {"tod": m.atmos.tod, "etat": m.meteo.etat, "reste": m.meteo.reste, "but": jeu.but}
	jeu.occupe = true; jeu.itineraire(Vector3.INF); jeu.trafic.suspendre(true); m.atmos.tod = 11.0; m.meteo.imposer("clair"); m.meteo.brusque(); recommencer(); _place(false); _panneau()
func recommencer() -> void: ## véhicule neuf au départ : c'est aussi la réparation
	var d := depart(); jeu.main.sol.force(d[0]); var v: Vehicule = jeu.mettre_au_volant(id, d[0], d[1], perso()); v.ess = 1.0; v.secours = true; v.sale = 0.0; Entretien.peindre(v); _annuler(); _muet(); jeu.cam.coupe = true
func _muet() -> void: ## le nom du véhicule n'a pas à s'annoncer à chaque retour au départ
	for c: Node in jeu.hud.pile.get_children(): c.queue_free()
func _place(o: bool) -> void: ## téléphone : le panneau prend la place du nom du lieu et des crédits
	if Cmd.tactile: for c: Control in [jeu.hud.lieu, jeu.hud.rue, jeu.hud.h_lieu, jeu.hud.pill]: c.visible = o
func finir() -> void: ## efface l'essai et remet le monde comme avant, avec le vrai véhicule du joueur devant le garage
	if not actif: return
	actif = false; if is_instance_valid(panneau): panneau.queue_free()
	if jeu._ral: jeu._ral.kill(); Engine.time_scale = 1.0
	var m: Node3D = jeu.main; m.atmos.tod = memo.tod; m.meteo.imposer(memo.etat, memo.reste); m.meteo.brusque(); jeu.trafic.suspendre(false)
	var a: String = Sauve.d.actif; var d := Menu.place(a); m.sol.force(d[0]); jeu.mettre_au_volant(a, d[0], d[1]); jeu.itineraire(memo.but); _muet(); _place(true)
func basculer() -> void: ## avec ou sans la pièce, sans s'arrêter
	if not is_instance_valid(jeu.veh): return
	apres = not apres; Sauve.habiller(jeu.veh, id, perso()); _annuler(); Sons.clic(); _peindre()
func touches() -> void: ## commandes propres à l'essai
	jeu.hud.proposer("E", "Retour au garage" if not Cmd.tactile or (jeu.veh == null or absf(jeu.veh.vit) < 12.0) else "") # téléphone : en roulant, il reste le bouton de sortie
	if Engine.get_process_frames() - jeu.menu.ferme_f < 3: return
	if Input.is_action_just_pressed("action") or Input.is_action_just_pressed("garage"): jeu.menu.entrer_garage()
	elif Input.is_action_just_pressed("menu"): jeu.menu.ouvrir("pause")
	elif Input.is_action_just_pressed("service"): basculer()
	elif Input.is_action_just_pressed("reset"): jeu.replacer()

# --- mesures ---
func _annuler() -> void: t0 = -1.0; d0 = -1.0; s_ = 0.0
func _physics_process(dt: float) -> void:
	if not actif or not is_instance_valid(jeu.veh): return
	var v: Vehicule = jeu.veh; var s := absf(v.vit)
	if s < 0.15: t0 = 0.0
	elif t0 >= 0.0:
		t0 = t0 + dt if v.gaz > 0.5 else -1.0
		if t0 > 0.0 and s >= CENT: _noter(0, t0); t0 = -1.0
	if s_ > CENT and s <= CENT and v.frein > 0.5: d0 = 0.0
	if d0 >= 0.0:
		d0 = d0 + s * dt if v.frein > 0.3 or s < 1.0 else -1.0
		if d0 > 0.0 and s < 0.5: _noter(1, d0); d0 = -1.0
	s_ = s
func _noter(i: int, x: float) -> void: ## garde le meilleur essai
	var T: Array = temps[int(apres)]; if T[i] < 0.0 or x < T[i]: T[i] = x; _peindre()

# --- affichage ---
func _panneau() -> void:
	panneau = UI.verre(22, 16, 12); jeu.hud.racine.add_child(panneau); panneau.mouse_filter = Control.MOUSE_FILTER_IGNORE; panneau.position = Vector2(224, 14) if Cmd.tactile else Vector2(24, 20); _peindre()
func _peindre() -> void: ## nom de la pièce, puis deux colonnes : avant et après ; la colonne blanche est ce qui est monté
	if not is_instance_valid(panneau): return
	for c in panneau.get_children(): panneau.remove_child(c); c.queue_free()
	var g := GridContainer.new(); g.columns = 3; g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 5); var tete := UI.ligne(8)
	if not Cmd.tactile: var k := PanelContainer.new(); k.add_theme_stylebox_override("panel", UI.marges(UI.boite(UI.BLANC, 8), 9, 1)); k.add_child(UI.texte("T", 16, 700, UI.NOIR)); tete.add_child(k)
	tete.add_child(UI.texte("Changer" if not Cmd.tactile else "Touche pour changer", 15, 500, UI.GRIS)); g.add_child(tete)
	for i in 2:
		var on := i == int(apres); var b := PanelContainer.new(); b.add_theme_stylebox_override("panel", UI.marges(UI.boite(Color(1, 1, 1, 0.94 if on else 0.10), 11), 12, 3)); var t := UI.texte(["Avant", "Après"][i], 16, 700, UI.NOIR if on else UI.BLANC); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; b.add_child(t); g.add_child(b)
	if Catalogue.fiche(id).genre in ["voiture", "moto", "quad"]:
		for i in 2:
			g.add_child(UI.texte(["0 à 100 km/h", "Arrêt depuis 100"][i], 16, 500))
			for j in 2:
				var x: float = temps[j][i]; var o: float = temps[0][i]; var c := UI.BLANC if j == 0 or o < 0.0 or x < 0.0 or is_equal_approx(snappedf(x, [0.1, 1.0][i]), snappedf(o, [0.1, 1.0][i])) else UI.VERT if x < o else UI.ORANGE
				var t := UI.texte("–" if x < 0.0 else (("%.1f s" if i == 0 else "%.0f m") % x).replace(".", ","), 17, 700, c); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; g.add_child(t)
	var t := UI.colonne(-1, [UI.texte(piece.nom, 20 if not Cmd.tactile else 17, 700)]); if not Cmd.tactile: t.add_child(UI.texte("À l’essai, pas encore achetée", 14, 500, UI.GRIS))
	panneau.add_child(UI.colonne(7 if not Cmd.tactile else 4, [t, g])); panneau.reset_size()
