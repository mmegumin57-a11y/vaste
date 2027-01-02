class_name Conduite
## Tous les réglages de conduite du joueur, au même endroit : notes de chaque véhicule, caméra, vibrations. Les adversaires et la circulation gardent la conduite neutre.

# ─── 1. Réglages généraux ─────────────────────────────────────────────────────────────────────
const CAM_CHAMP := 60.0 # largeur de vue à l'arrêt (degrés)
const CAM_VITESSE := 25.0 # élargissement à très grande vitesse : plus haut = sensation de vitesse plus forte
const CAM_TURBO := 9.0 # élargissement en plus avec le turbo
const CAM_TREMBLE := 0.018 # tremblement à grande vitesse
const CAM_SOL := 0.010 # tremblement sur terre, sable et neige
const CAM_COUP := 11.0 # coup de champ quand le turbo part : la vue s'ouvre d'un coup, puis revient
const CAM_ECHAPPE := 1.5 # mètres que la voiture prend sur la caméra au même instant
const CAM_PENCHE := 0.0016 # horizon qui penche en virage, par m/s² (motos : le double)
const CAM_BASSE := 0.095 # la caméra descend vers la route avec la vitesse (radians)
# pannes : dégâts à partir desquels...
const TOUSSE := 0.40 # le moteur d'un avion ou d'un hélicoptère se coupe par moments
const PANNE := 0.72 # il s'arrête
const VOIE_EAU := 0.35 # la coque d'un bateau prend l'eau
# motos
const MOTO_VIRE := 1.36 # virage des motos du joueur : 1 = l'inclinaison seule, plus haut = elles tournent plus court sans se coucher davantage
const CABRE_EQ := 0.95 # point d'équilibre en roue arrière (radians)
const CABRE_MAX := 1.22 # au-delà, la moto se retourne
const CHUTE_ADHERENCE := [9.0, 1.14, 1.03] # part de l'adhérence demandée qui fait glisser : simple, normale, réaliste
const FIGURE_TANGAGE := 9.5 # force des saltos
const RECEPTION := 0.80 # écart avec le sol encore rattrapé à la réception (radians)
const CAM_CHOC := 0.07 # secousse par unité de force de choc
const CAM_GLISSE := 0.62 # en dérapage, part du regard tournée vers la direction réelle (0 = suit l'avant de la voiture)
const DERAPE_TENUE := 3.4 # vitesse à laquelle la voiture prend l'angle de dérapage voulu
const DERAPE_FREIN := 0.66 # vitesse perdue en dérapage : 1 = beaucoup, 0.6 = peu
const DERAPE_VIRE := 1.95 # en dérapage, part de l'adhérence qui fait tourner la trajectoire (plus bas = la voiture file tout droit)
const DERAPE_MORD := 3.6 # vitesse à laquelle la trajectoire se met à tourner quand la glisse commence
const CAM_VIRAGE := 0.26 # en dérapage, la caméra regarde un peu à l'intérieur du virage
const CAP_DOUX := 8.0 # tenue de cap : plus bas = la voiture se stabilise plus calmement à grande vitesse, plus haut = elle se rattrape plus fort mais zigzague
const DERAPE_ALLEGE := 0.36 # adhérence perdue à l'arrière quand on freine, lève le pied ou renvoie le volant en plein virage : c'est ce qui lance un dérapage sans frein à main
const WATT := 620.0 # puissance réellement transmise au sol, en watts par kW de la fiche : plus haut = toutes les voitures accélèrent plus fort
const DEPART := [0.78, 0.92, 1.12] # poussée maximale au démarrage (en g) : 3, 4 et 5 étoiles
const NITRO_PUISSANCE := 0.45 # la nitro ajoute cette part de la puissance du moteur…
const NITRO_MAX := 4.2 # … sans dépasser cette poussée (m/s²)
const NITRO_RECHARGE := 0.035 # part de la jauge rendue par seconde
const CHOC_SONNE := 0.075 # secondes de moteur coupé par unité de force au-dessus de 3 (1,9 s au plus)
const CHOC_DEGATS := 0.017 # dégâts par unité de force (1 = épave)
const CHOC_TOLE := 0.024 # enfoncement de la tôle, en mètres par unité de force
const CHOC_TOLE_MAX := 0.44
const CHOC_CAPOT := 11.0 # force reçue qui fait sauter le capot ; il s'arrache vers le double
const CREVE := 16.0 # force d'un seul coup près d'une roue qui crève le pneu
const CHOC_ROUE := 9.0 # force reçue près d'une roue qui commence à la tordre
const CHOC_ROUE_PART := 40.0 # force totale qui l'arrache
const CHOC_ROUE_COUP := 24.0 # et il faut un seul coup au moins aussi fort : des petits chocs répétés tordent la roue, sans jamais l'arracher
const FUITE := 13.0 # force reçue du côté du moteur qui perce le carter
const FEU_DEGATS := 0.72 # dégâts à partir desquels le moteur chauffe jusqu'à prendre feu
const HUILE := 0.58 # adhérence perdue sur une flaque d'huile
const CHOC_PORTE := 9.0 # force reçue sur le côté qui ouvre une portière ; elle s'arrache vers le double
const TONNEAU := 13.0 # vitesse de travers, en m/s, à partir de laquelle un obstacle bas retourne la voiture
const TOIT_MAX := 0.24 # enfoncement du toit au plus, en mètres : la tête de Rato tient dessous
const RALENTI := 24.0 # force du choc qui déclenche le ralenti
const CHOC_PARECHOC := 15.0 # force reçue qui décroche un pare-chocs
const FREIN_COTE := 2.2 # en m/s : sous cette vitesse, sans toucher aux pédales, la voiture se retient toute seule en côte
const AIDE_LACET := [1.15, 1.0, 0.55] # conduite simple, normale, réaliste : force qui garde la voiture dans l'axe du volant
const AIDE_CONTRE := [1.0, 1.0, 0.3] # contre-braquage automatique
const SIMPLE_SOL := 0.35 # conduite simple : part de l'adhérence perdue (pluie, neige, terre) qui est rendue
const VIB_MANETTE := 1.0 # force des vibrations de la manette
const VIB_TEL := 1.0 # force des vibrations du téléphone (sans effet sur iPhone, Safari ne le permet pas)

# ─── 2. Caractère de chaque véhicule, noté de 0 à 10 ──────────────────────────────────────────
# souple : suspension (0 = planche, 10 = très molle)      penche : roulis en virage, plongée au freinage
# vif    : réponse du volant (0 = paquebot, 10 = kart)    glisse : facilité à partir et à rester en dérapage
const ROUTE := { #      souple penche vif glisse
	"selene":    [1.5, 1.5, 8.0, 3.0],
	"vulcan":    [2.0, 2.0, 8.0, 4.0],
	"aurion":    [2.0, 2.0, 7.5, 6.5],
	"kryos":     [2.5, 2.0, 6.5, 2.5],
	"tempest":   [0.5, 0.5, 9.0, 1.0],
	"monoplace": [0.0, 0.3, 10.0, 1.5],
	"chronos":   [4.5, 4.5, 5.5, 6.5],
	"comete":    [3.5, 3.5, 5.0, 7.0],
	"neon86":    [2.0, 2.5, 7.5, 7.5],
	"celeste":   [4.5, 3.5, 5.5, 5.5],
	"brutus":    [5.5, 5.5, 4.0, 9.5],
	"kairos":    [4.5, 4.0, 8.0, 7.5],
	"titan":     [6.0, 3.5, 2.0, 2.0],
	"scarabee":  [9.5, 6.5, 6.5, 8.5],
	"ambre61":   [6.0, 6.0, 5.0, 8.0],
	"vesta":     [3.0, 3.0, 7.0, 7.0],
	"mistral":   [4.0, 4.5, 7.0, 4.5],
	"solane":    [5.5, 5.0, 5.0, 5.5],
	"nomade":    [8.0, 7.5, 3.5, 3.5],
	"bucheron":  [7.5, 7.5, 3.0, 6.0],
	"atlas":     [6.5, 7.0, 4.0, 2.5],
	"livreur":   [7.0, 9.0, 2.5, 1.5],
	"puce":      [0.0, 0.5, 10.0, 6.0],
	"mule":      [2.0, 0.0, 6.5, 6.5],
	# motos : « penche » règle l'angle maximal, « vif » la rapidité à se coucher
	"faucon":    [2.0, 9.0, 8.5, 2.0],
	"spectre":   [2.0, 8.0, 6.5, 2.0],
	"lumen":     [1.5, 8.0, 7.5, 3.0],
	"criquet":   [9.5, 6.0, 9.0, 7.0],
	"vagabonde": [6.0, 5.0, 4.5, 3.0],
	"libellule": [5.0, 4.0, 8.0, 2.0],
}
# Bateaux et engins volants : agilité (1 = comme avant), inclinaison en virage, inertie (plus haut = plus lourd à lancer et à arrêter)
const AUTRES := {
	"lame": [0.72, 0.6, 1.25], "nautile": [0.9, 1.0, 1.0], "riviera": [0.82, 1.25, 1.2], "aero": [0.9, 1.0, 1.0], "ecume": [1.12, 1.0, 0.9], "raie": [1.25, 1.35, 0.8],
	"echassier": [1.0, 1.0, 1.0], "reacteur": [1.0, 1.0, 1.0], "blizzard": [1.0, 1.0, 1.0], "salamandre": [1.0, 1.0, 1.0], "quadrige": [1.0, 1.0, 1.0], "orbe": [1.0, 1.0, 1.0],
	"condor": [0.75, 0.85, 1.35], "colibri": [1.12, 1.15, 0.85], "zephyr": [1.12, 1.1, 0.9], "foudre": [1.0, 1.0, 1.0], "martinet": [1.12, 1.0, 1.0], "alize": [0.92, 1.0, 1.0], "cormoran": [0.8, 1.0, 1.0],
}

# ─── 3. Traduction des notes en physique (à ne toucher que si toute une colonne est trop forte ou trop faible) ───
var det := 1.0; var amorti := 0.42; var barre := 0.55; var bras_r := 0.72; var bras_t := 0.72; var volant := 13.0; var lacet := 7.0; var arriere := 1.06; var motrice := 1.0; var tenue := 0.0; var angle := 0.0; var couche := 7.5; var incl := 1.04; var vire := 1.0; var detente := 1.35
var agile := 1.0; var gite := 1.0; var inertie := 1.0; var joueur := false
static var pilotage := 1 # réglage du joueur : 0 simple, 1 normale, 2 réaliste
static var NEUTRE := Conduite.new()
static var _n := {}
static func pour(v: Vehicule) -> Conduite:
	if v.fin.is_empty() and _n.has(v.id): return _n[v.id]
	var r := Conduite.new(); r.joueur = true; if v.fin.is_empty(): _n[v.id] = r
	if AUTRES.has(v.id): var a: Array = AUTRES[v.id]; r.agile = a[0]; r.gite = a[1]; r.inertie = a[2]
	var n: Array = ROUTE.get(v.id, [5.0, 5.0, 5.0, 4.0] if v.genre in ["voiture", "quad", "moto"] else []); if n.is_empty(): return r
	if not v.fin.is_empty(): n = Reglages.notes(n, v.fin)
	var s: float = n[0] * 0.1; var p: float = n[1] * 0.1; var f: float = n[2] * 0.1; var g: float = n[3] * 0.1; var off: float = v.c.off
	r.det = lerpf(0.85, lerpf(2.1, 1.25, off), s); r.amorti = lerpf(0.60, 0.27, s); r.barre = lerpf(0.80, 0.14, p); r.bras_r = lerpf(0.52, -0.12, p); r.bras_t = lerpf(0.36, -0.36, p); r.detente = lerpf(1.35, 0.95, s)
	r.volant = 2.2 + 14.8 * f * f; r.lacet = lerpf(2.6, 9.0, f); r.arriere = lerpf(1.09, 0.99, g); r.motrice = lerpf(1.05, 0.80, g) if v.genre != "moto" else 1.0; r.tenue = smoothstep(0.0, 0.75, g); r.angle = lerpf(0.26, 0.74, g)
	r.couche = lerpf(6.0, 11.5, f); r.vire = MOTO_VIRE if v.genre == "moto" else 1.0; r.incl = lerpf(0.86, 1.08, p); return r

# ─── 4. Vibrations ────────────────────────────────────────────────────────────────────────────
static var actives := true
static var _coup := 0.0; static var _tv := 0.0
static func choc(f: float) -> void: ## choc ou atterrissage : f de 0 à 1
	_coup = maxf(_coup, f); if actives and Cmd.tactile: Input.vibrate_handheld(int(lerpf(18.0, 90.0, f) * VIB_TEL))
static func vibrer(v: Vehicule, dt: float) -> void: ## manette : moteur fort pour les chocs et le relief, moteur faible pour les pneus et le régime
	_coup = maxf(_coup - dt * 2.6, 0.0); _tv -= dt; if _tv > 0.0 or not actives: return
	_tv = 0.05; var J := Input.get_connected_joypads(); if J.is_empty(): return
	var s := absf(v.vit); var sol := v.au_sol > 0; var ru := (0.10 if v.surface > 0 else 0.0) * minf(s / 12.0, 1.0) if sol else 0.0; var pat := 0.0; for x: float in v.pat: pat = maxf(pat, x)
	var fa := clampf(maxf(v.glisse * 0.42 if sol and s > 3.0 else 0.0, minf(pat, 1.0) * 0.45) + (0.10 if v.coupe > 0.0 else 0.0) + ru + 0.10 * smoothstep(0.35, 1.0, s / 95.0), 0.0, 1.0); var fo := clampf(_coup + ru * 0.8 + (0.18 if v.pousse else 0.0), 0.0, 1.0)
	if fa + fo > 0.03: Input.start_joy_vibration(J[0], fa * VIB_MANETTE, fo * VIB_MANETTE, 0.12)
	else: Input.stop_joy_vibration(J[0])
