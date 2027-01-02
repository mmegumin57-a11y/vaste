class_name Courses extends Node3D
## Courses : grille, adversaires, tours, classement, portes, résultats et récompenses. Tracés : courses.json (tools/world/courses.py).
const C := {
	"cala": {"nom": "Grand Prix de la Cala", "lieu": "Circuit de la Cala", "cat": "super", "tours": 3, "n": 7, "h": 17.45, "m": "clair", "prix": 6000, "ico": "drapeau", "txt": "Deux kilomètres au bord de la mer, un long gauche qui se referme et la lumière dorée dans les yeux."},
	"formule": {"nom": "Formule Solane", "lieu": "Circuit de la Cala", "cat": "f1", "tours": 4, "n": 7, "h": 14.2, "m": "nuages", "prix": 9000, "ico": "trophee", "txt": "Les monoplaces freinent à cinquante mètres. Pas toi, au début."},
	"nuit": {"nom": "Nuit de Port-Solane", "lieu": "Port-Solane", "cat": "super", "tours": 2, "n": 5, "h": 22.2, "m": "pluie", "prix": 8000, "ico": "lune", "txt": "La ville fermée à la circulation, la pluie, les néons dans les flaques."},
	"royale": {"nom": "Voie Royale", "lieu": "Du Garage Hélios à Port-Solane", "cat": "super", "tours": 0, "n": 5, "h": 17.7, "m": "clair", "prix": 5000, "ico": "vitesse", "txt": "Pied au plancher jusqu’au grand pont, puis l’arrivée face aux tours."},
	"corniche": {"nom": "Fusée sur la Corniche", "lieu": "Corniche Céladon", "cat": "moto", "tours": 0, "n": 5, "h": 18.1, "m": "clair", "prix": 4500, "ico": "moto", "txt": "Une ligne presque droite entre la ville et la plage. Tout est dans l’aspiration."},
	"cratere": {"nom": "Montée du Cratère", "lieu": "Cratère Ardent", "cat": "sport", "tours": 0, "n": 4, "h": 19.3, "m": "nuages", "prix": 7000, "ico": "eclair", "txt": "Cinq cents mètres de dénivelé, des épingles au-dessus du vide et la lave au sommet."},
	"couronne": {"nom": "Descente de la Couronne", "lieu": "Col de la Couronne", "cat": "rallye", "tours": 0, "n": 4, "h": 9.2, "m": "pluie", "prix": 7500, "ico": "neige", "txt": "Six kilomètres de neige, du col jusqu’au lac. Freine tôt."},
	"dunes": {"nom": "Rallye des Dunes", "lieu": "Mer de sable", "cat": "rallye", "tours": 0, "n": 5, "h": 16.6, "m": "clair", "prix": 5000, "ico": "pneu", "txt": "Sauts, dévers et poussière. Le chemin le plus droit n’est pas toujours le plus rapide."},
	"erables": {"nom": "Boucle des Érables", "lieu": "Plateau de l’Arbre-Soleil", "cat": "cross", "tours": 0, "n": 5, "h": 17.1, "m": "brume", "prix": 4000, "ico": "etoile", "txt": "La forêt d’or, à fond, au pied de l’Arbre-Soleil."},
	"lianes": {"nom": "Piste des Lianes", "lieu": "Jungle de Sélène", "cat": "cross", "tours": 0, "n": 4, "h": 11.0, "m": "brume", "prix": 5000, "ico": "moto", "txt": "Racines, gués et boue. Garde les genoux souples."},
	"brumes": {"nom": "Route des Brumes", "lieu": "Lac des Brumes", "cat": "sport", "tours": 0, "n": 5, "h": 7.0, "m": "brume", "prix": 6000, "ico": "brume", "txt": "À l’aube, la chaussée traverse le lac et l’Académie sort du brouillard."},
	"selene": {"nom": "Balcon de Sélène", "lieu": "Falaises de Sélène", "cat": "moto", "tours": 0, "n": 5, "h": 17.6, "m": "clair", "prix": 5500, "ico": "moto", "txt": "Une route accrochée à la falaise, taillée pour les motos."},
	"kart": {"nom": "Kart de la Flèche", "lieu": "Port-Solane", "cat": "kart", "tours": 3, "n": 7, "h": 12.0, "m": "clair", "prix": 3000, "ico": "drapeau", "txt": "Neuf cents mètres entre les immeubles, au ras du sol."},
	"regate": {"nom": "Régate de la Cala", "lieu": "Archipel de la Cala", "cat": "bateau", "tours": 2, "n": 5, "h": 15.6, "m": "clair", "prix": 5500, "ico": "bateau", "txt": "Slalom entre les îlots. Coupe les vagues de travers."},
	"ciel": {"nom": "Les Portes du Ciel", "lieu": "Lac des Brumes", "cat": "avion", "tours": 1, "n": 3, "h": 7.4, "m": "brume", "prix": 6500, "ico": "avion", "txt": "Dix-huit anneaux au-dessus de la mer de brume, autour de l’Académie."},
	"canyon": {"nom": "Rasage du Canyon", "lieu": "Grand Canyon", "cat": "vol", "tours": 0, "n": 3, "h": 16.8, "m": "clair", "prix": 7000, "ico": "eclair", "txt": "À treize mètres du sol, entre les parois, puis au ras des vagues."},
	"nacre": {"nom": "Grand Prix de Nacre", "lieu": "Circuit de l’Île de Nacre", "cat": "gp", "tours": 2, "n": 7, "h": 18.15, "m": "clair", "prix": 12000, "ico": "trophee", "txt": "Cinq kilomètres deux cents entre la marina et l’hôtel de lumière. Départ au soleil, arrivée aux projecteurs."},
	"nacre_nuit": {"nom": "Nocturne de Nacre", "lieu": "Circuit de l’Île de Nacre", "cat": "gp", "tours": 1, "n": 7, "h": 21.4, "m": "clair", "prix": 9000, "ico": "lune", "txt": "Un seul tour en monoplace sous les mâts d’éclairage. La piste brille plus que la mer."},
	"pyramides": {"nom": "Vallée des Pyramides", "lieu": "Plateau des Pyramides", "cat": "sport", "tours": 0, "n": 5, "h": 17.3, "m": "clair", "prix": 4500, "ico": "vitesse", "txt": "Une ligne droite entre le Sphinx et le temple, puis la remontée vers les dunes."},
	"schuss": {"nom": "Schuss de Cimeblanche", "lieu": "Domaine de Cimeblanche", "cat": "cross", "tours": 0, "n": 4, "h": 10.6, "m": "clair", "prix": 5000, "ico": "neige", "txt": "La piste bleue à fond, du haut du cirque au front de neige de la station. Il n’y a pas de frein à main sur la neige."},
	"duel": {"nom": "Duel de la piste", "lieu": "Aérodrome", "cat": "duel", "tours": 0, "n": 3, "h": 13.0, "m": "clair", "prix": 2500, "ico": "chrono", "txt": "Huit cents mètres, départ arrêté. Le premier qui respire a perdu."},
}
const CAT := {
	"super": ["Supercars", ["selene", "vulcan", "aurion", "kryos", "tempest", "chronos", "comete", "neon86", "celeste", "brutus"], "aurion"],
	"sport": ["Voitures de route", ["vesta", "mistral", "solane", "celeste", "brutus", "ambre61", "kairos", "aurion", "vulcan", "selene", "kryos", "comete", "chronos", "neon86"], "vesta"],
	"rallye": ["Tout-terrain", ["kairos", "titan", "scarabee", "nomade", "bucheron", "atlas"], "kairos"],
	"moto": ["Motos de route", ["faucon", "spectre", "lumen", "vagabonde", "libellule"], "faucon"],
	"cross": ["Cross et quads", ["criquet", "mule", "scarabee"], "criquet"],
	"f1": ["Monoplaces", ["monoplace", "tempest"], "monoplace"],
	"gp": ["Monoplaces", ["monoplace"], "monoplace"], # grand prix : que des F-01, pour le joueur comme pour les adversaires
	"kart": ["Karts", ["puce"], "puce"],
	"bateau": ["Bateaux", ["lame", "riviera", "ecume", "raie"], "riviera"],
	"avion": ["Avions", ["martinet", "alize", "cormoran"], "martinet"],
	"vol": ["Engins volants", ["zephyr", "chronos"], "zephyr"],
	"duel": ["Supercars", ["kryos", "selene", "vulcan", "aurion", "comete", "tempest", "neon86", "celeste", "brutus", "chronos"], "kryos"],
}
const NIV := [["Détente", 0.825, 0.93, 0.6], ["Normal", 0.93, 0.985, 1.0], ["Expert", 1.01, 1.02, 1.7], ["Légende", 1.06, 1.06, 2.6]] # nom, adhérence exploitée, moteur, gain
const NOMS := ["Nova", "Ilyas", "Mei", "Koval", "Adèle", "Rocco", "Sato", "Inès", "Bram", "Lupe", "Oskar", "Yara", "Django", "Freya", "Tariq", "Colette"]
const COUL := ["b8141c", "e8b010", "1858b8", "e8e8e6", "101114", "0c7a58", "d8580c", "6a2a9a", "2aa8c8", "8a9096", "c8386a", "4a6a1c"]
class Pil:
	var nom := ""; var v: Vehicule; var p: Pilote; var k := 0; var tour := 0; var s := 0.0; var fin := -1.0; var joueur := false; var place := 1; var c := Color.WHITE; var dt_tour := 0.0; var best := -1.0; var porte := 0; var pen := 0.0
static var D := {}
signal terminee(place: int)
var jeu: Node; var T := {}; var id := ""; var niv := 1; var etat := ""; var pilotes: Array = []; var moi: Pil; var t := 0.0; var tours := 0; var pret := false; var veh_id := ""
var decor: Node3D; var anneaux: Array = []; var fleches: MultiMesh; var prof_j: Pilote; var hud: CourseHud; var auto := false; var saute := false; var avant := {}; var envers := 0.0; var aspi := 0.0; var bouees: MultiMesh; var bq: Array = []; var resultat := {}; var tr := 0.0; var gz := 0.0; var veh_banc := ""; var seul := false; var suivi := ""; var libre_apres := false; var marques: Array = []; var public_n := 0
var hors_k := -1; var hors_t := 0.0; var hors_s := 0.0; var roule := 0.0; var der := Vector3.INF; var bloque := 0.0; var remise := false; var fantome := 0.0; var coupes := 0 # sortie de piste du joueur : point de sortie, durée, chemin fait ; arrêt forcé ; remise en piste en cours ; secondes sans choc avec les adversaires
const PIEGES := {"brumes": [[565, 583, 0.88]], "couronne": [[920, 942, 0.92], [1040, 1068, 0.88]], "erables": [[620, 654, 0.88]], "schuss": [[278, 308, 0.90]], "duel": [[185, 206, 0.92]], "cratere": [[624, 642, 0.92]]} # virages où les pilotes automatiques sortaient souvent : [point, point, part de la vitesse] (à refaire si le tracé change)
static func donnees() -> Dictionary:
	if D.is_empty(): D = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/courses.json"))
	return D
static func trace(i: String) -> Dictionary: ## points, couloir, repères, prêts à l'emploi
	var d: Dictionary = donnees()[i]; if d.has("P"): return d
	var n: int = d.p.size() / 3; var P := PackedVector3Array(); P.resize(n); var W := PackedFloat32Array(); W.resize(n); var E := PackedFloat32Array(); E.resize(n)
	for k in n: P[k] = Vector3(d.p[k * 3], d.p[k * 3 + 1], d.p[k * 3 + 2]) * 0.01; W[k] = float(d.w[k]) * 0.1; E[k] = float(d.e[k]) * 0.1
	d.por = (d.por as Array).map(func(x: float) -> int: return int(x)); d.P = P; d.W = W; d.E = E; d.b = int(d.b) == 1; d.n = n; d.piege = PIEGES.get(i, []); return d
static func indice(v: String, p := {}) -> float: ## indice de performance 0 à 100. p : améliorations du joueur, pour l'affichage ; sans p, l'indice d'origine, qui sert à choisir les adversaires
	var q := Vehicule.valeurs(v, p); return minf(clampf(float(q.vmax) / 420.0, 0.0, 1.2) * 42.0 + clampf(float(q.kw) / float(Catalogue.fiche(v).kg) / 0.95, 0.0, 1.05) * 33.0 + clampf(float(q.grip) / 2.45, 0.0, 1.0) * 25.0, 100.0)
static func depart(i: String) -> Transform3D: ## ligne de départ
	var d := trace(i); var a: Vector3 = d.P[0 if d.b else int(d.d)]; var b: Vector3 = d.P[2 if d.b else int(d.d) + 2]; var q := b - a; return Transform3D(Basis(Vector3.UP, atan2(-q.x, -q.z)), a)
static func eligibles(i: String) -> Array: ## véhicules possédés utilisables
	var r: Array = []; for v: String in CAT[C[i].cat][1]: if Sauve.d.poss.has(v): r.append(v)
	return r
func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; hud = CourseHud.new(); hud.courses = self; hud.jeu = jeu; add_child(hud)
	for i: String in C: # balises de départ dans le monde et sur la carte
		var X := depart(i); if i in ["formule"]: continue
		jeu.reperes.append({"i": C[i].ico, "p": Vector2(X.origin.x, X.origin.z), "c": Color(0.86, 0.20, 0.24), "bord": false, "course": i, "nom": C[i].nom}); marques.append([i, X.origin])
func pt(k: int) -> Vector3: var n: int = T.n; return T.P[posmod(k, n)] if T.b else T.P[clampi(k, 0, n - 1)]
func cote(k: int) -> Vector3: var d := pt(k + 1) - pt(k - 1); d.y = 0.0; return d.normalized().cross(Vector3.UP)
func centre(k: int) -> Vector3: var q := posmod(k, int(T.n)) if T.b else clampi(k, 0, int(T.n) - 1); return T.P[q] - cote(k) * float(T.E[q])
func lacet(k: int) -> float: var d := pt(k + 2) - pt(k - 1); return atan2(-d.x, -d.z)

# --- déroulement ---
var gp: GrandPrix # ambiance de grand prix, seulement au circuit de Nacre
var jeton := 0 # chaque lancement invalide les attentes du précédent
func lancer(i: String, n := 1, vid := "", intro := true) -> void:
	if jeu.inter.actif: jeu.inter.fermer()
	jeton += 1; var j := jeton; etat = "prep"; id = i; niv = n; var c: Dictionary = C[i]; var cat: Array = CAT[c.cat]; veh_id = vid if vid != "" else String(cat[2]); pret = not Sauve.d.poss.has(veh_id); jeu.main_au_joueur(false); jeu.occupe = true; await jeu.hud.fondu(1.0, 0.25); if j != jeton: return
	if avant.is_empty(): avant = {"tod": jeu.main.atmos.tod, "actif": Sauve.d.actif}
	_nettoie(); T = trace(i); tours = int(c.tours); etat = "prep"; t = 0.0; resultat = {}; saute = false; envers = 0.0; jeu.trafic.suspendre(true); jeu.main.atmos.tod = c.h; jeu.main.meteo.imposer(c.m, 1e6); jeu.main.meteo.brusque(); jeu.itineraire(Vector3.INF); _decor(); _grille(); _gps(); jeu.main.cam.coupe = true; hud.debut()
	for z in 4: await get_tree().process_frame
	if T.g == "route": for z in 60: await get_tree().physics_frame # les voitures se posent sur leurs suspensions
	if j != jeton: return
	jeu.hud.visible = true; jeu.hud.course(true); jeu.hud.sobre(intro)
	if intro: etat = "intro"; await _intro()
	else: jeu.hud.fondu(0.0, 0.2)
	if etat != "" and j == jeton: await _feux()
func _grille() -> void:
	var c: Dictionary = C[id]; var n: int = c.n if World.hq else mini(int(c.n), 4 if T.g != "route" else 5); if seul: n = 0
	var g: String = T.g; var place := n / 2 if niv < 2 else n; var ids := _rivaux(n); var k0: int = 0 if T.b else int(T.d); var noms := NOMS.duplicate(); var rng := RandomNumberGenerator.new(); rng.randomize(); if auto: rng.seed = 5
	pilotes.clear(); var r := 0; var esp := 2 if g == "route" else 4
	for q in n + 1:
		var P := Pil.new(); P.joueur = q == place; var k := k0 - 2 - q * esp; var lat := (2.0 if g == "route" else 7.0) * (1.0 if q % 2 == 0 else -1.0); if id == "duel": k = k0 - 1; lat = -9.0 + 6.0 * q
		if id == "kart": lat *= 0.7
		var vid: String = veh_id if P.joueur else ids[r]; var o := centre(k); var de: float = T.W[posmod(k, int(T.n))]; lat = clampf(lat, -de + 0.2, de - 0.2); var p := o + cote(k) * lat + Vector3.UP * (0.55 if g == "route" else 0.3); if g == "route": jeu.main.sol.force(p)
		var y := lacet(k)
		if P.joueur: P.v = jeu.mettre_au_volant(vid, p, y); P.v.collision_mask &= ~Piquets.LAMPADAIRE; hors_k = -1; hors_t = 0.0; bloque = 0.0; der = Vector3.INF; remise = false; fantome = 0.0; P.nom = "Rato"; moi = P
		else:
			P.v = jeu.creer(vid, p, y); P.nom = noms.pop_at(rng.randi() % noms.size()); P.c = _couleur(r); P.v.m.teinte(P.c, Color(String(P.v.c.c2)), 0.45); P.v.facteur = NIV[niv][2]; P.v.aide = 1.0; P.v.m.alleger(); jeu.asseoir_pilote(P.v, r); r += 1
			P.p = Pilote.course(P.v, T, NIV[niv][1] * rng.randf_range(0.975, 1.015), P.nom); P.p.sol = jeu.main.sol; var el: float = T.E[posmod(k, int(T.n))]; P.p.ecart = clampf(lat * 0.35, -1.2, 1.2) if id != "duel" else lat; P.p.couloir = lat if id == "duel" else 0.0; P.p.ecart_c = lat - el; P.p.i = posmod(k, int(T.n)) if T.b else k; P.p.tour = -1 if T.b else 0; P.p.actif = false
			if g == "mer": P.p.niveau = 0.42; P.p._profil()
			if g == "air": P.p.toujours_rail = true; P.p.niveau = 1.9; P.p._profil()
		P.k = posmod(k, int(T.n)) if T.b else k; P.tour = -1 if T.b else 0; P.s = P.tour * int(T.n) + P.k; P.v.figer = g == "air"; P.v.freeze = g == "air"; P.v.main = 1.0; P.v.moteur_on = true; if g == "air" and P.v.c.vol and P.v.genre != "motovolante": P.v.voler(true)
		pilotes.append(P)
	_classe(); var L: Array = []; for P: Pil in pilotes: L.append(P.v)
	for P: Pil in pilotes: if P.p: P.p.autres = L
	jeu.rivaux = []; for P: Pil in pilotes: if not P.joueur: jeu.rivaux.append(P.v)
	prof_j = Pilote.new(); prof_j.v = moi.v; prof_j.P = T.P; prof_j.W = T.W; prof_j.E = T.E; prof_j.boucle = T.b; prof_j.piege = T.piege; prof_j.niveau = 0.93 if g == "route" else (0.42 if g == "mer" else 1.9); prof_j._profil(); prof_j.actif = false; prof_j.i = moi.k; prof_j.tour = moi.tour; prof_j.sol = jeu.main.sol; prof_j.autres = L; moi.v.add_child(prof_j)
func _couleur(r: int) -> Color: ## teintes bien différentes de celle du joueur
	var j := Color(String((Sauve.d.poss.get(veh_id, {}) as Dictionary).get("c1", Catalogue.fiche(veh_id).c1))); var L: Array = []; for h: String in COUL: var c := Color(h); if Vector3(c.r - j.r, c.g - j.g, c.b - j.b).length() > 0.42: L.append(c)
	return L[(r * 5 + 2) % L.size()]
func _rivaux(n: int) -> Array: ## adversaires de niveau proche du véhicule choisi
	var L: Array = (CAT[C[id].cat][1] as Array).duplicate(); var ip := indice(veh_id); if T.g == "mer" or T.g == "air": L = [veh_id] if L.size() < 2 else L
	L.sort_custom(func(a: String, b: String) -> bool: return absf(indice(a) - ip) < absf(indice(b) - ip)); var m := mini(L.size(), 4); var r: Array = []
	for i in n: r.append(L[i % m])
	return r
func _gps() -> void:
	var G := PackedVector3Array(); for k in range(0, int(T.n), 2): G.append(T.P[k])
	if T.b: G.append(T.P[0])
	jeu.gps = G
func _intro() -> void:
	var cam: CamJeu = jeu.main.cam; cam.fixe = true; var c: Dictionary = C[id]; var k: int = moi.k; var o := moi.v.global_position; var f := (pt(k + 3) - pt(k)).normalized(); var r := f.cross(Vector3.UP).normalized(); var air: bool = T.g == "air"; var e: float = 1.0 if not air else 3.0; hud.carton(c.nom, c.lieu, "%s · %s · %s" % [CAT[c.cat][0], ("%d tours" % tours if tours > 1 else "1 tour") if tours > 0 else "%.1f km" % (float(T.L) * 0.001), NIV[niv][0]])
	var av := o + f * 26.0; var hm := 22.0 * e; var j := jeton
	var bd := func(dk: float, lat: float, h: float) -> Vector3: ## point au-dessus de la piste : à dk m devant, lat m de côté, sans quitter la chaussée
		var q := k + int(round(dk / (float(T.L) / float(T.n)))); var w: float = T.W[posmod(q, int(T.n))] if T.b else T.W[clampi(q, 0, int(T.n) - 1)]; return o + f * dk + r * lat if air else centre(q) + cote(q) * clampf(lat, 0.7 - w, w - 0.7) + Vector3.UP * h
	var la := 0.0 if air else (o - centre(k)).dot(cote(k)); var ss := signf(cote(k).dot(r)) if not air else 1.0
	var esp := 2 if T.g == "route" else 4; var tete := (0 if T.b else int(T.d)) - 2 - k; var pas: float = float(T.L) / float(T.n); var avd := tete * pas; var queue := (tete - (pilotes.size() - 1) * esp) * pas; if id == "lianes": hm = 5.0
	var cote_c := ss; for q: float in [-ss, ss]: # côté dégagé pour le gros plan
		if _clair(bd.call(6.6, la + q * 3.6, 0.85), o) and _clair(bd.call(4.6, la + q * 4.6, 1.15), o): cote_c = q; break
	var hc := 0.0 if air or (_clair(bd.call(6.6, la + cote_c * 3.6, 0.85), o) and _clair(bd.call(4.6, la + cote_c * 4.6, 1.15), o)) else 1.3
	var plans := [[o - f * 34.0 * e + r * 16.0 * e + Vector3.UP * hm, av, o - f * 10.0 + r * 9.0 * e + Vector3.UP * hm * 0.62, av + f * 60.0, 62.0, 2.3], [bd.call(avd + 17.0, ss * 2.6, 1.0), centre(k + tete) + Vector3.UP * 0.7, bd.call(avd + 9.5, ss * 1.2, 0.8), centre(k + tete) + Vector3.UP * 0.8, 36.0, 1.9], [bd.call(6.6, la + cote_c * 3.6, 0.85 + hc), o + Vector3.UP * 0.5, bd.call(4.6, la + cote_c * 4.6, 1.15 + hc), o + Vector3.UP * 0.6, 42.0, 1.8]]
	if jeu.main.atmos.tod > 19.0 or jeu.main.atmos.tod < 6.3: # la nuit, la caméra reste derrière les phares
		plans[1] = [bd.call(queue - 13.0, -ss * 0.6, 1.5), centre(k + tete) + Vector3.UP * 0.8, bd.call(queue - 7.0, ss * 0.4, 1.1), centre(k + tete) + Vector3.UP * 1.2, 38.0, 1.9]; plans[2] = [bd.call(-6.0, la + cote_c * 3.4, 0.85 + hc), o + Vector3.UP * 0.6, bd.call(-3.0, la + cote_c * 5.0, 0.95 + hc), o + f * 0.6 + Vector3.UP * 0.6, 44.0, 1.8]
	if air: var z := clampf(maxf(moi.v.d.l, moi.v.d.la) / 9.0, 0.34, 1.2); plans[1] = [o + (f * 40.0 + r * 26.0 + Vector3.UP * 6.0) * z, o, o + (f * 24.0 + r * 28.0 + Vector3.UP * 3.0) * z, o, 40.0, 1.9]; plans[2] = [o + (f * 16.0 - r * 13.0 + Vector3.UP * 3.0) * z, o, o + (f * 11.0 - r * 15.0 + Vector3.UP * 4.0) * z, o, 42.0, 1.8]
	jeu.hud.fondu(0.0, 0.35)
	for p: Array in plans:
		if saute: break
		var u := 0.0; var y0 := _sol_cam(p[0]); var y1 := _sol_cam(p[2])
		while u < p[5] and not saute:
			var x: float = smoothstep(0.0, 1.0, u / float(p[5])) * 0.6 + u / float(p[5]) * 0.4; cam.global_position = y0.lerp(y1, x); cam.look_at((p[1] as Vector3).lerp(p[3], x), Vector3.UP); cam.fov = p[4]; cam.near = 0.1; u += get_process_delta_time(); await get_tree().process_frame
			if etat != "intro" or j != jeton: return
	cam.fixe = false; cam.coupe = true
func _clair(c: Vector3, b: Vector3) -> bool: ## rien entre la caméra et le véhicule
	for h: float in [0.15, 0.75]:
		var q := PhysicsRayQueryParameters3D.create(b + Vector3.UP * h, c, 1 | 2 | 16); q.exclude = [moi.v.get_rid()]; if not jeu.main.get_world_3d().direct_space_state.intersect_ray(q).is_empty(): return false
	return true
func _sol_cam(p: Vector3) -> Vector3: p.y = maxf(p.y, maxf(World.height(p.x, p.z), World.water_y(p.x, p.z)) + 0.6); return p
func _feux() -> void:
	var j := jeton; etat = "feux"; jeu.hud.sobre(false); jeu.main.cam.fixe = false; jeu.main.cam.coupe = true; jeu.souris(true); var air: bool = T.g == "air"; hud.feux(0); if gp: gp.patrouille() # les avions passent au-dessus de la grille quand les feux s'éteignent
	for P: Pil in pilotes: P.v.figer = false; P.v.freeze = false; P.v.main = 1.0
	for P: Pil in pilotes:
		if air: var q := P.p if P.p else prof_j; q.toujours_rail = true; q.en_rail(true); q.vr = 46.0; q.vmax = 46.0; q.actif = true
		if T.g == "mer": P.v.main = 0.0
	for i in 5 if gp else 4:
		await get_tree().create_timer(0.72).timeout; if etat != "feux" or j != jeton: return
		hud.feux(i + 1); if gp: gp.feux(i + 1)
		if Sons.I: Sons.I.jouer("bip")
	await get_tree().create_timer(randf_range(0.5, 1.0)).timeout
	if etat != "feux" or j != jeton: return
	hud.feux(9); if gp: gp.feux(0)
	if Sons.I: Sons.I.jouer("depart")
	etat = "course"; t = 0.0; jeu.main_au_joueur(true); jeu.libre = not auto; moi.v.main = 0.0; var g := Input.get_action_strength("avancer") + float(Cmd.tact.gaz)
	if air:
		prof_j.toujours_rail = false; prof_j.en_rail(false); prof_j.actif = auto; prof_j.vmax = 999.0
		if auto: prof_j.toujours_rail = true; prof_j.en_rail(true)
	elif auto: prof_j.actif = true
	elif gz > 0.0 and gz < 0.42 and g > 0.5: hud.eclat("Départ parfait", UI.VERT); moi.v.nitro = 1.0; moi.v.apply_central_impulse(-moi.v.global_basis.z * moi.v.mass * 5.0); jeu.cam.secouer(0.25)
	for P: Pil in pilotes: if P.p: _lache(P, P.p.st.depart + randf_range(-0.04, 0.10) + (0.25 if niv == 0 else 0.0))
func _lache(P: Pil, r: float) -> void: await get_tree().create_timer(r).timeout; if is_instance_valid(P.v) and P.p: P.p.actif = true; P.p.vmax = 999.0; P.v.main = 0.0
func _physics_process(_dt: float) -> void:
	if etat != "course" or not is_instance_valid(moi.v): return
	if auto: _mesure(_dt)
	aspi = 0.0; var v := moi.v
	if T.g == "route" and v.vit > 24.0: # aspiration derrière un adversaire
		for P: Pil in pilotes: if not P.joueur and is_instance_valid(P.v): var q := v.global_transform.affine_inverse() * P.v.global_position; if q.z < -4.0 and q.z > -46.0 and absf(q.x) < 1.9 and absf(q.y) < 2.5: aspi = maxf(aspi, (1.0 - absf(q.x) / 1.9 * 0.5) * (1.0 + (q.z + 4.0) / 42.0 * 0.7))
		if aspi > 0.0 and v.au_sol > 0: v.apply_central_force(-v.global_basis.z * v.mass * 1.7 * aspi * v.gaz)
func maj(dt: float) -> void:
	if etat == "": return
	if etat in ["intro"] and (Input.is_action_just_pressed("action") or Input.is_action_just_pressed("saut") or Input.is_action_just_pressed("ui_accept")): saute = true
	if etat == "feux": gz = gz + dt if Input.get_action_strength("avancer") + float(Cmd.tact.gaz) > 0.5 else 0.0
	if etat == "course": t += dt
	elif etat == "arrivee": t += dt
	if etat in ["course", "arrivee"]:
		for P: Pil in pilotes: if is_instance_valid(P.v): _avance(P, dt)
		_classe(); _allure(); if etat == "course" and not moi.fin >= 0.0: _surveille(dt)
	if gp: gp.maj(dt)
	_fleches(); _portes(dt); hud.maj(dt)
	if bouees and World.hq or bouees and Engine.get_process_frames() % 3 == 0:
		var cp: Vector3 = jeu.main.cam.global_position; for i in bq.size(): var b: Vector3 = bq[i]; if b.distance_squared_to(cp) < 160000.0: bouees.set_instance_transform(i, Transform3D(Basis(Vector3(0.08 * sin(jeu.main.atmos.time * 1.3 + i), 1, 0.08 * cos(jeu.main.atmos.time * 1.1 + i * 2.0)).normalized(), i), Vector3(b.x, World.vague(b.x, b.z) - 0.15, b.z)))
func _avance(P: Pil, dt: float) -> void:
	var n: int = T.n; var k0 := P.k
	if P.joueur and T.g == "route" and not prof_j.rail and P.fin < 0.0: _suis(P, dt)
	elif P.p and P.p.rail or P.joueur and prof_j.rail: var q := P.p if P.p else prof_j; P.k = q.i; P.tour = q.tour; P.s = P.tour * n + q.u
	else:
		var p := P.v.global_position; var b := P.k; var bd := 1e9
		for z in range(-3, 26): var q := pt(P.k + z); var d := (q.x - p.x) * (q.x - p.x) + (q.z - p.z) * (q.z - p.z) + (q.y - p.y) * (q.y - p.y) * 0.3; if d < bd: bd = d; b = P.k + z
		var lim: float = float(T.W[posmod(P.k, n)]) + (15.0 if T.g == "route" else (45.0 if T.g == "mer" else 60.0)); if bd < lim * lim:
			if T.b: if b >= n: b -= n; P.tour += 1
			if T.b: if b < 0: b += n; P.tour -= 1
			P.k = clampi(b, 0, n - 1)
		P.s = P.tour * n + P.k
	if P.fin >= 0.0: return
	P.dt_tour += dt
	if T.b and P.k < 30 and k0 > n - 60 and P.tour > 0: if P.best < 0.0 or P.dt_tour < P.best: P.best = P.dt_tour
	if T.b and P.k < 30 and k0 > n - 60 and P.tour >= 0:
		if P.joueur and P.tour > 0 and P.tour < tours: hud.tour(P.tour + 1, P.dt_tour, P.dt_tour <= P.best)
		P.dt_tour = 0.0
	if (T.b and P.tour >= tours) or (not T.b and P.k >= int(T.f)): P.fin = t; _arrive(P)
const COUPE := 16.0 # mètres gagnés hors piste à partir desquels on est remis au point de sortie, si l'on y gagne aussi du temps : une sortie ratée n'est pas punie deux fois
func _duree(a: int, b: int) -> float: ## secondes qu'il faut à un bon pilote, avec ce véhicule, pour aller de a à b par la piste
	var z := 0.0; var pas := float(T.L) / int(T.n); for k in range(a, b): z += pas / maxf(prof_j.prof[posmod(k, int(T.n))], 4.0)
	return z
func _suis(P: Pil, dt: float) -> void: ## où en est le joueur. Hors piste, sa progression attend ; s'il revient plus loin sans avoir fait le chemin, il repart d'où il est sorti
	var p := P.v.global_position; var n: int = T.n; var pas := float(T.L) / n; var dd := 0.0 if der == Vector3.INF else Vector2(p.x - der.x, p.z - der.z).length(); der = p
	if remise: return
	var b := P.k; var bd := 1e9
	for z in range(-3, 26): var q := pt(P.k + z); var d := (q.x - p.x) * (q.x - p.x) + (q.z - p.z) * (q.z - p.z) + (q.y - p.y) * (q.y - p.y) * 0.3; if d < bd: bd = d; b = P.k + z
	var lim: float = float(T.W[posmod(b, n)]) + 4.0
	if hors_k < 0:
		if bd < lim * lim:
			if (b - P.k) * pas - dd > COUPE + 8.0 and _duree(P.k, b) > 1.0: _coupe(P); return
			_pose_k(P, b)
		else: hors_k = P.k; hors_t = 0.0; hors_s = 0.0; roule = 0.0
	else:
		hors_t += dt; hors_s += dt; roule += dd; if Engine.get_process_frames() % 3 == 0:
			b = -1; bd = 1e9
			for z in range(-30, n / 2 if T.b else n - hors_k): # partout devant : on peut revenir loin
				var q := pt(hors_k + z); if absf(q.y - p.y) > 4.0: continue
				var d := (q.x - p.x) * (q.x - p.x) + (q.z - p.z) * (q.z - p.z); var w: float = float(T.W[posmod(hors_k + z, n)]) + 1.8; if d < w * w and d < bd: bd = d; b = hors_k + z
			if bd < 1e9:
				if (b - hors_k) * pas - roule > COUPE and _duree(hors_k, b) - hors_s > 0.5: _coupe(P); return
				_pose_k(P, b); hors_k = -1
	P.s = P.tour * n + P.k
func _pose_k(P: Pil, b: int) -> void:
	var n: int = T.n; if T.b and b >= n: b -= n; P.tour += 1
	if T.b and b < 0: b += n; P.tour -= 1
	P.k = clampi(b, 0, n - 1)
func _coupe(P: Pil) -> void:
	if auto: print("COUPE k%d hors%d roule %.0f t %.1f" % [P.k, hors_k, roule, t])
	coupes += 1; hud.eclat("Raccourci : retour à l’endroit de la sortie", UI.OR, 2.6); replacer(hors_k if hors_k >= 0 else P.k)
func _classe() -> void:
	var L := pilotes.duplicate(); L.sort_custom(func(a: Pil, b: Pil) -> bool: return a.fin < b.fin if a.fin >= 0.0 and b.fin >= 0.0 else (a.fin >= 0.0 if a.fin >= 0.0 or b.fin >= 0.0 else a.s > b.s))
	var av := moi.place; for i in L.size(): L[i].place = i + 1
	if moi.place < av and etat == "course" and t > 6.0: hud.doublee(moi.place)
func classement() -> Array: var L := pilotes.duplicate(); L.sort_custom(func(a: Pil, b: Pil) -> bool: return a.place < b.place); return L
func _allure() -> void: ## garde les adversaires dans la course, sans tricher en Légende
	var p := moi.v.global_position
	for P: Pil in pilotes:
		if P.p == null or not is_instance_valid(P.v): continue
		var e := (P.s - moi.s) * 4.0; var a: float = [0.86, 0.91, 0.96, 0.985][niv]; var b: float = [1.02, 1.04, 1.04, 1.03][niv]; P.p.mult = lerpf(1.0, a, smoothstep(35.0, 220.0, e)) if e > 0.0 else lerpf(1.0, b, smoothstep(30.0, 260.0, -e)); if P.fin >= 0.0: P.p.mult = 0.55
		var d := P.v.global_position.distance_to(p)
		if not P.p.toujours_rail and P.p.actif: if not P.p.rail and d > 320.0: P.p.en_rail(true)
		if P.p.rail and not P.p.toujours_rail and d < 240.0: P.v.global_position.y += 0.25; jeu.main.sol.force(P.v.global_position); P.p.en_rail(false)
func _surveille(dt: float) -> void:
	var v := moi.v; if remise: return
	if fantome > 0.0: # juste après une remise en piste, on ne heurte pas les adversaires ; cela dure tant que l'un d'eux est à l'endroit du joueur
		fantome -= dt; if fantome <= 0.0:
			for P: Pil in pilotes: if not P.joueur and is_instance_valid(P.v) and P.v.global_position.distance_to(v.global_position) < 5.5: fantome = 0.2
			if fantome <= 0.0: v.collision_layer = 2; v.collision_mask |= 2
	if T.g == "route":
		var coince: bool = v.global_basis.y.y < 0.3 or absf(v.vit) < 1.2 and v.linear_velocity.length() < 1.5 and maxf(v.gaz, v.frein) > 0.4; bloque = bloque + dt if coince else 0.0
		var c := pt(moi.k); var bas: bool = hors_k >= 0 and v.global_position.y < c.y - 14.0 and v.linear_velocity.length() < 12.0 and v.au_sol > 0
		if t > 3.0 and bloque > 2.2 or bas: replacer(); return
		if hors_k >= 0 and hors_t > 3.0: hors_t = -3.0; hud.eclat("Hors piste : %s pour y revenir" % ("le bouton flèche" if Cmd.tactile else "touche R"), Color.WHITE, 2.2)
		if hors_k >= 0: envers = 0.0; hud.envers(false); return
	var d := pt(moi.k + 3) - pt(moi.k); d.y = 0.0; var h := v.linear_velocity; h.y = 0.0
	envers = envers + dt if h.length() > 5.0 and h.normalized().dot(d.normalized()) < -0.35 else maxf(envers - dt * 3.0, 0.0); hud.envers(envers > 1.1)
	if T.g == "air" and v.global_position.y < maxf(World.height(v.global_position.x, v.global_position.z), World.water_y(v.global_position.x, v.global_position.z)) + 0.8 and v.genre == "avion": replacer()
func replacer(k := -1) -> void: ## remet le joueur sur la piste, tout de suite, là où il en est sorti
	if remise: return
	if auto: print("REMISE k%d hors%d bloque %.1f haut %.2f v %.1f t %.1f" % [moi.k, hors_k, bloque, moi.v.global_basis.y.y, moi.v.vit, t])
	remise = true; var j := jeton; if k < 0: k = hors_k if hors_k >= 0 else moi.k
	await jeu.hud.fondu(1.0, 0.08); if j != jeton or etat != "course": remise = false; return
	if T.g == "route":
		_replace_sol(k); jeu.main.cam.coupe = true
		var bon := 0; var q := moi.k
		for i in 16: # le moteur physique garde parfois l'ancienne place un instant : on attend d'être vraiment posé
			await get_tree().physics_frame; if j != jeton or etat != "course" or not is_instance_valid(moi.v): remise = false; return
			if moi.v.global_position.distance_to(pt(q)) > 6.0: bon = 0; _replace_sol(q)
			else: bon += 1
			if bon > 3: break
		der = Vector3.INF; hors_k = -1; jeu.main.cam.coupe = true
		remise = false; jeu.hud.fondu(0.0, 0.16); return
	remise = false; k = moi.k; var y := lacet(k); var p := pt(k) + Vector3.UP * 0.2; jeu.main.sol.force(p); moi.v.poser(p, y); if T.g == "air": moi.v.linear_velocity = -moi.v.global_basis.z * 60.0; moi.v.spool = 0.9; if moi.v.genre != "avion": moi.v.linear_velocity *= 0.4
	jeu.main.cam.coupe = true; moi.pen += 1.0; jeu.hud.fondu(0.0, 0.2)
func _replace_sol(k: int) -> void:
	var v := moi.v; var n: int = T.n; var es := get_world_3d().direct_space_state; var f := PhysicsShapeQueryParameters3D.new(); var b := BoxShape3D.new(); b.size = Vector3(float(v.d.la) + 0.2, maxf(float(v.d.h) - 0.3, 0.5), float(v.d.l) + 0.3); f.shape = b; f.collision_mask = 1 | 2; f.exclude = [v.get_rid()]
	jeu.main.sol.force(pt(k)); var q := k; var p := pt(k)
	for e in 10: # la place est-elle libre ? sinon un peu avant
		q = k - e * 2; if not T.b and q < 1: q = k; break
		p = pt(q); var X := Transform3D(Basis(Vector3.UP, lacet(q)), p); f.transform = X.translated_local(Vector3(0, 0.55 + b.size.y * 0.5, 0)); if es.intersect_shape(f, 1).is_empty(): break
		if e == 9: q = k; p = pt(k)
	v.reparer(); v.linear_velocity = Vector3.ZERO; v.poser(p + Vector3.UP * 0.35, lacet(q)); v.linear_velocity = (pt(q + 1) - pt(q)).normalized() * 9.0; v.collision_layer = 0; v.collision_mask &= ~2; fantome = 1.6
	_pose_k(moi, q); moi.s = moi.tour * n + moi.k; prof_j.i = moi.k; prof_j.tour = moi.tour; hors_k = -1; hors_t = 0.0; bloque = 0.0; envers = 0.0; der = Vector3.INF
func _arrive(P: Pil) -> void:
	if not P.joueur: return
	_classe(); etat = "arrivee"; jeu.libre = false; jeu.main.cam.arriere = false; prof_j.i = moi.k; prof_j.tour = moi.tour; prof_j.mult = 0.5; prof_j.vmax = 22.0; prof_j.actif = true; var c := moi.v.global_position; for i in 3: jeu.effets.confettis(c + Vector3(randf_range(-6, 6), 5, randf_range(-6, 6)), 60)
	if Sons.I: Sons.I.jouer("victoire" if moi.place <= 3 else "fin")
	if gp: gp.arrivee()
	resultat = _gains(); hud.arrivee(moi.place, pilotes.size()); terminee.emit(moi.place)
	if auto: return
	await get_tree().create_timer(2.6).timeout
	if etat == "arrivee": jeu.main_au_joueur(false); hud.resultats()
func _gains() -> Dictionary:
	var c: Dictionary = C[id]; var pl := moi.place; var part: float = [1.0, 0.6, 0.42][pl - 1] if pl <= 3 else 0.18; var g := int(roundf(float(c.prix) * float(NIV[niv][3]) * part * (0.6 if pret else 1.0) / 50.0) * 50.0); var cle := "%s_%d" % [id, niv]; var ancien := int(Sauve.d.gagne.get(cle, 99)); var ec := 0
	for q in [[1, 160], [2, 60], [3, 40]]: if pl <= q[0] and ancien > q[0]: ec += int(q[1] * (1.0 + 0.5 * niv))
	var rc := "%s_t" % id; var tps: float = moi.best if T.b and moi.best > 0.0 else moi.fin; var rec: bool = not Sauve.d.records.has(rc) or tps < float(Sauve.d.records[rc]); if auto: return {"credits": g, "eclats": ec, "record": rec, "temps": tps}
	if rec: Sauve.d.records[rc] = tps
	Sauve.d.gagne[cle] = mini(pl, ancien); Sauve.d.stats.courses += 1; if pl == 1: Sauve.d.stats.victoires += 1
	Sauve.gagner(g, ec); Sauve.ecrire(); return {"credits": g, "eclats": ec, "record": rec, "temps": tps}
func temps_final(P: Pil) -> float: ## temps réel ou estimé pour ceux qui roulent encore
	if P.fin >= 0.0: return P.fin
	var but: float = tours * int(T.n) if T.b else float(T.f); var vm := maxf(P.s + float(T.n) * float(T.b), 1.0) * 4.0 / maxf(t, 1.0); return t + maxf(but - P.s, 0.0) * 4.0 / maxf(vm, 12.0)
func quitter() -> void: ## retour au monde libre, près du départ
	var X := depart(id); await jeu.hud.fondu(1.0, 0.25); hud.fin(); var a := avant; avant = {}; _nettoie(); etat = ""; jeu.main.meteo.reste = 1.0; jeu.main.meteo.fixe = false; jeu.trafic.suspendre(false); if a.has("tod"): jeu.main.atmos.tod = a.tod
	jeu.gps = PackedVector3Array(); jeu.rivaux = []; jeu.occupe = false; jeu.hud.course(false); var v: String = Sauve.d.actif; var g: String = Catalogue.fiche(v).genre; var p := X.origin + X.basis * Vector3(0, 0.7, 6.0)
	if g in ["bateau", "sousmarin"] and T.g != "mer" or T.g != "route" and not g in ["bateau", "sousmarin"]: var J := Lieux.mon(); var s: Array = J.garage.spawn; p = Vector3(s[0], s[1] + 0.6, s[2]); X.basis = Basis(Vector3.UP, PI)
	jeu.main.sol.force(p); jeu.mettre_au_volant(v, p, X.basis.get_euler().y); jeu.main.cam.fixe = false; jeu.main.cam.coupe = true; jeu.main_au_joueur(true); jeu.hud.fondu(0.0, 0.35)
func recommencer() -> void: hud.fin(); lancer(id, niv, veh_id, false)
func _nettoie() -> void:
	if moi and is_instance_valid(moi.v): moi.v.collision_layer = 2; moi.v.collision_mask |= 2 | Piquets.LAMPADAIRE
	for P: Pil in pilotes: if is_instance_valid(P.v): if P.joueur: if is_instance_valid(prof_j): prof_j.queue_free()
	for P: Pil in pilotes: if is_instance_valid(P.v) and not P.joueur: jeu.retirer(P.v)
	pilotes = []; moi = null; prof_j = null; anneaux = []; fleches = null; bouees = null; bq = []
	if is_instance_valid(decor): decor.queue_free()
	decor = null; gp = null

# --- décor ---
func _decor() -> void:
	decor = Node3D.new(); add_child(decor); gp = null; if C[id].cat == "gp": gp = GrandPrix.new(self); decor.add_child(gp)
	var g: String = T.g; var d: Dictionary = T; var k0: int = 0 if T.b else int(T.d); var rng := RandomNumberGenerator.new(); rng.seed = hash(id); _init_fleches()
	if g == "route":
		if id != "cala" and id != "formule": _arche(k0, "depart", Color(1.0, 0.22, 0.14)); if not T.b: _arche(int(T.f), "arrivee", Color(0.2, 0.75, 1.0))
		if not T.b and id in ["royale", "corniche", "nuit", "cratere", "brumes"]: for k: int in d.por: _arche(k, "controle", Color(0.98, 0.62, 0.16) if id != "royale" else Color(0.30, 0.62, 1.0))
		if id == "nuit": for k: int in d.por: _arche(k, "m%d" % (rng.randi() % 12), Color(0.95, 0.2, 0.75))
		var D1 := Decor.new(); var murs: Array = []
		for b: Array in d.bar: # rues fermées
			var c := Vector3(b[0], b[1], b[2]) * 0.01; var X := Transform3D(Basis(Vector3.UP, float(b[3]) * 0.01), c); var w := float(b[4]) * 0.01; var m := maxi(2, roundi(w / 3.0)); for i in m: D1.muret(X * Transform3D(Basis.IDENTITY, Vector3((i + 0.5) / m * w - w * 0.5, 0, 0)), w / m - 0.06, "raye" if i % 2 == 0 else "m%d" % (rng.randi() % 12))
			murs.append([X * Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0)), Vector3(w, 1.1, 0.5)])
		if id in ["nuit", "kart", "royale", "corniche"] or T.g == "route" and Reseau.pres(T.P[k0]).get("id", "") in ["piste_jungle", "piste_desert", "piste_dorees"]: for q: Array in d.pan: var c := _pose(q); if c != Vector3.INF: D1.boite(Transform3D(Basis(Vector3.UP, float(q[3]) * 0.01), c + Vector3(0, 0.95, 0)), Vector3(1.5 * signf(q[4]), 0.75, 0.05), Decor.uv("chevron"), Color.WHITE, 0.25); D1.tube(c, c + Vector3(0, 0.7, 0), 0.04)
		if id != "cala" and id != "formule" and T.L > 1200: for q: Array in d.fre: var c := _pose(q); if c != Vector3.INF: D1.panneau(Transform3D(Basis(Vector3.UP, float(q[3]) * 0.01), c), 0.72, 0.96, 0.75, "f%d" % int(q[4]))
		for s: float in [-1.0, 1.0]: # abords du départ : panneaux des marques, fanions
			for i in range(-9, 12):
				var k := k0 + i * 2; if not T.b and (k < 1): continue
				var e: float = T.W[posmod(k, int(T.n))] + 1.35; var c := centre(k) + cote(k) * s * (e + (2.0 if id != "nuit" else 3.2)); var q := _au_sol(c); if q == Vector3.INF or id in ["cala", "formule", "kart"] and absf(i) > 6: continue
				var X := Transform3D(Basis(Vector3.UP, lacet(k) + PI * 0.5 * -s), q); if i % 3 != 2: D1.boite(X * Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0)), Vector3(3.6, 0.92, 0.10), Decor.uv("m%d" % (posmod(i * 5 + int(s), 12))), Color.WHITE, 0.10, Decor.uv("noir")); murs.append([X * Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0)), Vector3(3.6, 1.0, 0.16)])
				if i % 3 == 0: var f := _au_sol(c + cote(k) * s * 1.1); if f != Vector3.INF: D1.drapeau(f, lacet(k), 4.4, "d%d" % posmod(i / 3, 4))
		if D1.V.size() > 0: var n := D1.noeud(); n.layers = 1; decor.add_child(n)
		if not murs.is_empty():
			var S := StaticBody3D.new(); S.collision_layer = 1 | 16; for m: Array in murs: var h := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = m[1]; h.shape = bx; h.transform = m[0]; S.add_child(h)
			decor.add_child(S)
		_public(k0); if not T.b: _public(int(T.f))
	elif g == "mer":
		var B := Decor.new(); var o := Color(0.86, 0.20, 0.03, 1); var w := Color(0.92, 0.92, 0.90, 1); B.tournee([[0.0, -0.5, o], [1.25, -0.4, o], [1.35, 0.1, o], [1.15, 0.9, o], [1.15, 0.9, w], [0.95, 1.7, w], [0.95, 1.7, o], [0.62, 2.9, o], [0.30, 3.3, o], [0.0, 3.35, o]], 20); bouees = MultiMesh.new(); bouees.transform_format = MultiMesh.TRANSFORM_3D; bouees.mesh = B.maille(); for k: int in [0] + Array(d.por): for s: float in [-1.0, 1.0]: bq.append(centre(k) + cote(k) * s * 17.0)
		bouees.instance_count = bq.size(); for i in bq.size(): bouees.set_instance_transform(i, Transform3D(Basis.IDENTITY, bq[i])); var mi := MultiMeshInstance3D.new(); mi.multimesh = bouees; mi.layers = 1 | (1 << 9); mi.custom_aabb = AABB(Vector3(-6700, -50, -6700), Vector3(13400, 200, 13400)); decor.add_child(mi)
	else:
		for i in 3:
			var A := Decor.new(); A.anneau(17.0 if id == "ciel" else 10.5, 0.42, Color(1.0, 0.62, 0.18) if i == 0 else Color(0.30, 0.70, 1.0), 7.0 if i == 0 else 3.0); var n := A.noeud(false); n.layers = 1 | (1 << 9); decor.add_child(n); anneaux.append(n)
func _arche(k: int, motif: String, led: Color) -> void:
	var w: float = float(T.W[posmod(k, int(T.n))]) * 2.0 + 2.7 + 2.6; var A := Decor.new(); A.portique(w, 6.4, motif, led, "m%d" % (k % 12)); var n := A.noeud(); var X := Transform3D(Basis(Vector3.UP, lacet(k)), centre(k)); n.transform = X; n.layers = 1; decor.add_child(n); var S := StaticBody3D.new(); S.collision_layer = Piquets.LAMPADAIRE | 16; for s: float in [-1.0, 1.0]: var h := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(0.9, 6.0, 1.2); h.shape = b; h.position = Vector3(w * 0.5 * s, 3.0, 0); S.add_child(h)
	S.transform = X; decor.add_child(S)
	if jeu.main.atmos.nightf > 0.2 or C[id].h > 18.5: var l := OmniLight3D.new(); l.light_color = led.lightened(0.35 if World.hq else 0.15); l.light_energy = 1.9 if World.hq else 3.6; l.omni_range = 16.0 if World.hq else 21.0; l.position = X.origin + Vector3.UP * 5.4; l.distance_fade_enabled = true; l.distance_fade_begin = 140.0 if World.hq else 70.0; l.distance_fade_length = 30.0; decor.add_child(l)
func _pose(q: Array) -> Vector3: return _au_sol(Vector3(q[0], q[1], q[2]) * 0.01)
func _au_sol(p: Vector3) -> Vector3: ## pose un objet au bord : refusé si le terrain est trop différent (pont, falaise)
	if p.x > -420.0 and p.x < 1240.0 and p.z > 1760.0 and p.z < 3300.0: p.y = 6.28; return p
	var h := World.height(p.x, p.z); if absf(h - p.y) > 1.3: return Vector3.INF
	p.y = h; return p
func _pieds(p: Vector3) -> Vector3: ## sol réellement visible (dalle, trottoir) sous un spectateur proche
	var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.9, p + Vector3.DOWN * 0.4, 1)); return r.position if not r.is_empty() and r.normal.y > 0.8 else p
func _reposer(L: Array) -> void: ## les dalles n'existent pour la physique qu'un instant après leur création : on y repose alors le public
	for i in 3: await get_tree().physics_frame
	for m: Variant in L:
		if not is_instance_valid(m): continue
		var mm: MultiMesh = m.multimesh
		for j in mm.instance_count: var x := mm.get_instance_transform(j); var q := _pieds(x.origin); if absf(q.y - x.origin.y) > 0.01: x.origin = q; mm.set_instance_transform(j, x)
func _public(k0: int) -> void: ## spectateurs derrière les panneaux
	if id.begins_with("nacre"): return # Grand Prix : le public est dans les tribunes, personne entre la piste et le muret
	var rng := RandomNumberGenerator.new(); rng.seed = k0 + 7; var F: Foule = jeu.foule; var poses := []; var L := {} # par modèle et par tronçon de piste : on ne dessine que ce qui est devant
	var nb := 150 if World.hq else 26; var circuit: bool = id in ["cala", "formule"]
	for i in nb:
		var k := k0 + rng.randi_range(-16, 20); if not T.b and k < 1: continue
		var s := 1.0 if rng.randf() < 0.5 else -1.0; var e: float = T.W[posmod(k, int(T.n))] + 1.35 + rng.randf_range(3.4, 6.2) + (1.6 if circuit or id == "nuit" else 0.0); var c := centre(k) + (pt(k + 1) - pt(k)) * rng.randf() + cote(k) * s * e; var q := _au_sol(c); if q == Vector3.INF: continue
		var y := atan2(-cote(k).x * s, -cote(k).z * s) + PI; var cl := rng.randi() % Foule.MOD.size() + (floori((k - k0 + 16) / 6.0) * 32 if World.hq else 0); if not L.has(cl): L[cl] = []
		L[cl].append([Transform3D(Basis(Vector3.UP, y + rng.randf_range(-0.5, 0.5)).scaled(Vector3.ONE * rng.randf_range(0.94, 1.05)), q), ["acclame", "applaudit", "acclame", "telephone", "attente"][rng.randi() % 5], rng.randf()])
	for i: int in L:
		var src: MultiMeshInstance3D = F.mm[i % 32][1].get_meta("n"); var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_custom_data = true; m.use_colors = true; m.mesh = F.mm[i % 32][1].mesh; m.instance_count = L[i].size()
		for j in L[i].size():
			var a: Array = F.rg[L[i][j][1]]; m.set_instance_transform(j, L[i][j][0]); m.set_instance_custom_data(j, Color(a[0], -a[1], rng.randf(), L[i][j][2])); m.set_instance_color(j, Color(0, 1, 0, 0)) # pas de geste précédent
		var n := MultiMeshInstance3D.new()
		n.multimesh = m; n.material_override = src.material_override; n.extra_cull_margin = 1.0; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if World.hq else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; decor.add_child(n); poses.append(n); public_n += L[i].size()
	var G := {} # rangs suivants : cartes très légères
	for i in (460 if World.hq else 210):
		var k := k0 + rng.randi_range(-30, 46); if not T.b and k < 1: continue
		var s := 1.0 if rng.randf() < 0.5 else -1.0; var e: float = T.W[posmod(k, int(T.n))] + 1.35 + (6.4 if World.hq else 3.6) + rng.randf() * rng.randf() * 7.0 + (1.6 if circuit or id == "nuit" else 0.0); var q := _au_sol(centre(k) + (pt(k + 1) - pt(k)) * rng.randf() + cote(k) * s * e); if q == Vector3.INF or Reseau.pres(q).get("d", 99.0) < 8.0: continue
		var g := floori((k - k0 + 30) / 12.0) * 2 + int(s > 0.0); if not G.has(g): G[g] = []
		(G[g] as Array).append([Transform3D(Basis(Vector3.UP, atan2(-cote(k).x * s, -cote(k).z * s) + PI + rng.randf_range(-0.4, 0.4)).scaled(Vector3.ONE * rng.randf_range(0.93, 1.05)), q), -1])
	for g: int in G: var cg: MultiMeshInstance3D = Cartes.neuf(G[g], k0 + g, 0.0, 420.0); decor.add_child(cg); poses.append(cg); public_n += (G[g] as Array).size()
	_reposer(poses)
func _init_fleches() -> void:
	var q := PlaneMesh.new(); q.size = Vector2(1.7, 2.9); fleches = MultiMesh.new(); fleches.transform_format = MultiMesh.TRANSFORM_3D; fleches.use_custom_data = true; fleches.mesh = q; fleches.instance_count = 34; fleches.visible_instance_count = 0; var n := MultiMeshInstance3D.new(); n.multimesh = fleches; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.layers = 1 << 5; n.custom_aabb = AABB(Vector3(-6700, -200, -6700), Vector3(13400, 1500, 13400)); var m := ShaderMaterial.new(); m.shader = load("res://shaders/trajectoire.gdshader"); m.render_priority = 2; n.material_override = m; decor.add_child(n)
func _fleches() -> void: ## trajectoire conseillée devant le joueur
	if fleches == null: return
	var on: bool = T.g == "route" and etat in ["feux", "course"] and Sauve.d.reglages.get("ligne", true) and niv < 3 and prof_j != null and id != "duel"; if not on: fleches.visible_instance_count = 0; return
	var v := maxf(moi.v.vit, 0.0); var n := 0; var dec := 8.2 * clampf(float(moi.v.c.grip) / 1.4, 0.7, 1.6) * (clampf(moi.v.smu[0], 0.45, 1.0) if not moi.v.smu.is_empty() else 1.0); var N: int = T.n
	for i in range(3, 3 + 34 * 2, 2):
		var k := moi.k + i; if k % 2 != 0: k += 1
		if not T.b and k >= int(T.f): break
		var a := pt(k); var d := pt(k + 1) - pt(k - 1); var vp := prof_j.prof[posmod(k, N) if T.b else mini(k, N - 1)]; var vmaxi := sqrt(vp * vp + 2.0 * dec * maxf((k - moi.k) * 4.0 - v * 0.25, 0.0)); var r := v / maxf(vmaxi, 1.0); var c := Color(0.16, 0.85, 0.42).lerp(Color(1.0, 0.72, 0.10), smoothstep(0.86, 0.96, r)).lerp(Color(1.0, 0.13, 0.08), smoothstep(0.96, 1.06, r)); c.a = 0.62 * smoothstep(0.0, 4.0, i - 2.0) * smoothstep(70.0, 48.0, i)
		fleches.set_instance_transform(n, Transform3D(Basis.looking_at(d.normalized(), Vector3.UP), a + Vector3.UP * 0.05)); fleches.set_instance_custom_data(n, c); n += 1
	fleches.visible_instance_count = n
func porte_suivante() -> int: ## index de la prochaine porte (mer et air)
	var L: Array = T.por; for k: int in L: if k > moi.k + 1: return k
	return int(T.n) if T.b else int(T.f)
func _portes(_dt: float) -> void:
	if moi == null or T.g == "route": return
	var k := porte_suivante(); var L: Array = Array(T.por) + [int(T.n) if T.b else int(T.f)]; var i := L.find(k)
	for j in anneaux.size(): var a: Node3D = anneaux[j]; a.visible = i + j < L.size() or T.b; var q: int = L[(i + j) % L.size()]; a.global_transform = Transform3D(Basis(Vector3.UP, lacet(q)) * Basis(Vector3.BACK, jeu.main.atmos.time * 0.12), pt(q))
	if k != moi.porte: # vient de franchir une porte ?
		if moi.porte > 0 and etat == "course" and t > 2.5 and moi.tour >= 0:
			var d := moi.v.global_position.distance_to(pt(moi.porte)); var lim := 25.0 if id == "ciel" else (18.5 if T.g == "air" else 24.0)
			if d < lim:
				hud.eclat("Porte", UI.VERT); moi.v.nitro = minf(moi.v.nitro + 0.25, 1.0)
				if Sons.I: Sons.I.jouer("porte_ok")
			else: moi.pen += 2.0; t += 2.0; hud.eclat("Porte manquée  +2 s", UI.ROUGE)
		moi.porte = k

# --- essai automatique ---
var mes := {"touche": 0, "fort": 0, "mur": 0, "hors": 0.0, "passe": 0}; var mes_c := {}; var mes_l: Array = []; var mes_o: Array = []; var mes_h := {}
func _mesure(dt: float) -> void: ## propreté de la course : touchettes entre voitures, murs, secondes hors piste, dépassements
	if T.g != "route": return
	var L: Array = pilotes.filter(func(P: Pil) -> bool: return is_instance_valid(P.v) and P.fin < 0.0)
	for P: Pil in L:
		if P.p and P.p.rail: continue
		var q := P.v.global_position - centre(P.k); var lat := q.dot(cote(P.k)); if absf(lat) > float(T.W[posmod(P.k, int(T.n))]) + 0.8: mes.hors += dt; var hk := "%s %d" % [P.nom, P.k / 5 * 5]; mes_h[hk] = [mes_h.get(hk, [0.0])[0] + dt, snappedf(lat, 0.1), snappedf(float(T.W[posmod(P.k, int(T.n))]), 0.1), int(P.v.vit * 3.6), int(P.p.prof[P.k] * 3.6) if P.p else 0]
		for b: Node3D in P.v.get_colliding_bodies():
			var auto_: bool = b is Vehicule; if auto_ and b.get_instance_id() < P.v.get_instance_id(): continue
			if not auto_ and (P.v.dern_f < 2.5 or Engine.get_physics_frames() * dt - P.v.dernier_choc > 0.05): continue
			var c := "%d-%d" % [P.v.get_instance_id(), b.get_instance_id() if auto_ else 0]; var av: float = mes_c.get(c, -9.0); mes_c[c] = t; if t - av < 0.8: continue
			if not auto_: mes.mur += 1; mes_l.append([P.k, "mur", P.nom, P.v.id, int(P.v.vit * 3.6)]); continue
			var dv: float = ((b as Vehicule).linear_velocity - P.v.linear_velocity).length(); mes.touche += 1; if dv > 3.0: mes.fort += 1
			var o := P.v.global_transform.affine_inverse() * b.global_position; mes_l.append([P.k, "côte" if absf(o.z) < 3.2 else "file", int(P.v.vit * 3.6), snappedf(dv, 0.1), int(t)])
			if not OS.has_environment("DETAIL"): continue
			var z := "TOUCHE %s k%d W%.1f E%.1f o(%.1f %.1f) " % [id, P.k, T.W[posmod(P.k, int(T.n))], T.E[posmod(P.k, int(T.n))], o.x, -o.z]
			for R: Pil in L: if R.v == P.v or R.v == b: var x := R.p if R.p else (R.v.get_children().filter(func(h: Node) -> bool: return h is Pilote and h.actif) + [prof_j])[0] as Pilote; z += "| %s v%d lat%.1f ec%.1f ten%.1f file%.1f/%.1f vv%d prof%d/%d " % [R.nom, R.v.vit * 3.6, (R.v.global_position - centre(P.k)).dot(cote(P.k)), x.ecart_c + T.E[posmod(P.k, int(T.n))], x.ten, x.file_c, x.file, minf(x.v_voie, 99) * 3.6, x.prof[P.k] * 3.6, x.prof_c[P.k] * 3.6 if not x.prof_c.is_empty() else 0.0]
			print(z)
	var O: Array = classement().map(func(P: Pil) -> String: return P.nom)
	if t > 5.0 and not mes_o.is_empty() and O != mes_o: for i in O.size(): mes.passe += maxi(mes_o.find(O[i]) - i, 0)
	mes_o = O
func _etat_txt() -> String:
	var z := ""
	for P: Pil in pilotes: z += "%s%d:%d(%.0f)%s " % ["*" if P.joueur else "", P.tour, P.k, P.v.vit * 3.6, "r" if P.p and P.p.rail else ""]
	return z
func banc(i: String, n := 1, vit := 4.0, nt := 0) -> void: ## le véhicule du joueur est piloté ; mesure la course complète
	auto = true; Engine.time_scale = vit; Engine.physics_ticks_per_second = int(120 * vit); Engine.max_physics_steps_per_frame = 64; var t0 := Time.get_ticks_msec(); await lancer(i, n, veh_banc, false); if nt > 0 and tours > 0: tours = nt
	print("  prête en %d ms, %d pilotes, état %s" % [Time.get_ticks_msec() - t0, pilotes.size(), etat]); var pl := 0.0
	while etat != "arrivee" and t < 420.0:
		await get_tree().create_timer(0.5).timeout
		if seul: var a := pt(moi.k); var q := moi.v.global_position - a; suivi += "%d:%.0f/%.1f " % [moi.k, moi.v.vit * 3.6, q.dot(cote(moi.k))]; if OS.has_environment("DIAG") and moi.k > int(OS.get_environment("DIAG").get_slice(",", 0)) and moi.k < int(OS.get_environment("DIAG").get_slice(",", 1)): var pi: Pilote = moi.v.get_children().filter(func(o: Node) -> bool: return o is Pilote)[0]; print("  diag o%.1f k%d v%.0f lim%.0f/%.0f mult%.2f dir%.2f braq%.3f der%.3f pen%.2f glisse%.2f surf%d mou%.2f sol%d w%.3f comp%s" % [q.dot(cote(moi.k)), moi.k, moi.v.vit * 3.6, pi.prof[moi.k] * 3.6, pi.vir[moi.k] * 3.6, pi.mult, moi.v.dir, moi.v.braq, moi.v.derive, moi.v.penche, moi.v.glisse, moi.v.surface, moi.v.mouille, moi.v.au_sol, moi.v.angular_velocity.y, moi.v.comp])
		if seul and OS.has_environment("DIAG") and absf(moi.v.vit) < 1.5 and t > 8.0 and etat != "arrivee": # essai : qui touche la voiture arrêtée ?
			var es: PhysicsDirectSpaceState3D = jeu.main.get_world_3d().direct_space_state; var sq := PhysicsShapeQueryParameters3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(2.6, 1.6, 5.6); sq.shape = bx; sq.transform = (moi.v as Node3D).global_transform.translated_local(Vector3(0, 0.9, 0)); sq.exclude = [moi.v.get_rid()]; sq.collision_mask = 1 | 2 | 16
			for r: Dictionary in es.intersect_shape(sq, 8): var co: CollisionObject3D = r.collider; var so: Node = co.shape_owner_get_owner(co.shape_find_owner(r.shape)) if co.shape_find_owner(r.shape) >= 0 else null; print("  TOUCHE k%d %s parent %s forme %d %s pos %s" % [moi.k, co.name, co.get_parent().name, r.shape, (so as CollisionShape3D).shape if so is CollisionShape3D else null, (so as Node3D).global_position if so is Node3D else Vector3.ZERO])
			for q: Vector3 in es.collide_shape(sq, 12): print("     pt %s rel %s" % [q, moi.v.global_transform.affine_inverse() * q])
		if t > pl: print("  t %.0f (%d s) %s" % [t, (Time.get_ticks_msec() - t0) / 1000, _etat_txt()]); pl += 20.0
	await get_tree().create_timer(6.0).timeout; var L := classement(); var s := "COURSE %-9s %s niv %d %s : " % [i, "finie" if moi.fin >= 0.0 else "NON FINIE", n, veh_id]
	for P: Pil in L:
		var q := P.p if P.p else prof_j; s += "%d.%s %s%s%s | " % [P.place, P.nom, UI.chrono(temps_final(P)), "" if P.fin >= 0.0 else "~", (" [remis %d]" % q.rattrapages) if q.rattrapages > 0 else ""]
	if seul: print("  suivi : ", suivi)
	var fins: Array = L.filter(func(P: Pil) -> bool: return not P.joueur).map(func(P: Pil) -> float: return temps_final(P)); print("MESURE %-10s touche %d fort %d mur %d hors %.1f passe %d remis %d ecart %.1f" % [i, mes.touche, mes.fort, mes.mur, mes.hors, mes.passe, L.reduce(func(a: int, P: Pil) -> int: return a + (P.p if P.p else prof_j).rattrapages, 0), (fins.max() - fins.min()) if not fins.is_empty() else 0.0]); if OS.has_environment("DETAIL"): print("DETAIL ", i, " ", mes_l.filter(func(z: Array) -> bool: return z[1] == "mur")); print("DETAIL hors ", i, " ", mes_h)
	print("  remises : ", Pilote.journal); print(s + "vitesse moy %.0f km/h, %d s réelles" % [(float(T.L) * maxi(tours, 1)) / maxf(moi.fin if moi.fin > 0.0 else t, 1.0) * 3.6, (Time.get_ticks_msec() - t0) / 1000])
