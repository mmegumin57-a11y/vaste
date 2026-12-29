class_name Catalogue
## Fiches des véhicules : nom, marque, étoiles, masse, puissance (kW), vitesse max (km/h), adhérence, transmission (0 avant, 1 arrière, 2 intégrale), tout-terrain, rapports, moteur, couleurs, texte.
const V := {
	"selene": ["Sélène GTX", "Nocturne", 5, 1290, 1180, 418, 1.66, 2, 0.0, 7, "v8", "c9ccd0", "0b0b0d", 0.8, "Hypercar taillée pour les nuits de pluie. Aileron actif, 1 600 ch."],
	"vulcan": ["Vulcan SV", "Forgia", 5, 1480, 640, 356, 1.60, 2, 0.0, 7, "v12", "63a50c", "0b0b0d", 0.55, "V12 atmosphérique, lignes au couteau, zéro discrétion."],
	"aurion": ["Aurion V12", "Forgia", 5, 1420, 720, 368, 1.62, 1, 0.0, 7, "v12", "b3121a", "0b0b0d", 0.6, "La supercar de légende. Le son avant tout."],
	"kryos": ["Kryos E", "Hélion", 5, 1890, 1420, 412, 1.58, 2, 0.0, 1, "elec", "0a1018", "101215", 0.7, "Hypercar électrique : 0 à 100 en moins de deux secondes."],
	"tempest": ["Tempest LMP", "Écurie Vaste", 5, 930, 520, 342, 2.05, 2, 0.0, 7, "v6", "e8e8e6", "14305e", 0.2, "Prototype d’endurance. Colle à la route comme un aimant."],
	"monoplace": ["Monoplace F-01", "Écurie Vaste", 5, 750, 740, 362, 2.45, 1, 0.0, 8, "f1", "c01018", "f0f0f0", 0.3, "La reine des circuits. Freine plus tard que tout le monde."],
	"chronos": ["Chronos 88", "Paradoxe", 5, 1350, 420, 300, 1.42, 1, 0.1, 5, "v6", "9a9da2", "1a1b1e", 0.95, "Coupé rétro qui replie ses roues et s’envole."],
	"comete": ["Comète Rocket", "Vesta Racing", 5, 1390, 560, 330, 1.5, 1, 0.1, 6, "v8", "a80c10", "d8a018", 0.6, "Un moteur de fusée sur le coffre. Oui, vraiment."],
	"zephyr": ["Zéphyr Mk II", "Aérion", 5, 340, 420, 290, 1.0, 1, 1.0, 1, "reac", "14161a", "24262a", 0.7, "Moto volante à quatre réacteurs. Route, mer, ciel : partout."],
	"lumen": ["Lumen", "Hélion", 5, 260, 260, 330, 1.6, 1, 0.0, 1, "elec", "08090b", "101114", 0.6, "Moto de lumière sans moyeux. Glisse dans la nuit."],
	"neon86": ["Néon 86", "Solane Speed", 5, 980, 610, 338, 1.72, 1, 0.0, 6, "turbo", "e4e2dc", "d0104a", 0.2, "Championne des années 80, calandre basse et aileron géant."],
	"foudre": ["Foudre F-9", "Aérion", 5, 9800, 9000, 1450, 1.0, 1, 0.0, 1, "jet", "4a5056", "22262b", 0.25, "Chasseur supersonique. Le monde devient petit."],
	"lame": ["Lame 40", "Cala Marine", 5, 3100, 1500, 185, 1.0, 1, 0.0, 1, "offshore", "e8e8ea", "b01020", 0.3, "Catamaran de course, quatre moteurs, 1 800 ch."],
	"nautile": ["Nautile", "Abyssale", 5, 1900, 110, 62, 1.0, 1, 0.0, 1, "elec", "d08a10", "14161a", 0.2, "Mini sous-marin à bulle panoramique."],
	"condor": ["Condor", "Aérion", 5, 4300, 2200, 285, 1.0, 1, 0.0, 1, "heli", "9c1210", "101114", 0.4, "Hélicoptère lourd. Rien ne le bouscule."],
	"echassier": ["L’Échassier", "Abyssale", 5, 5200, 260, 56, 1.0, 1, 1.0, 1, "marche", "66717e", "343a42", 0.35, "Une cabine perchée sur quatre pattes. Il enjambe les voitures et traverse le lac à pied."],
	"reacteur": ["Le Réacteur", "Aérion", 5, 110, 300, 215, 1.0, 1, 1.0, 1, "reac", "8a8f96", "d8600a", 0.85, "Deux réacteurs sur le dos, et c’est toi qui voles."],
	"orbe": ["Orbe", "Paradoxe", 5, 1700, 900, 340, 1.0, 1, 1.0, 1, "ovni", "9da3ab", "2a2d33", 1.0, "Tombée du ciel, réparée avec ce qu’on avait. Son rayon soulève les voitures."],
	"celeste": ["Céleste GT", "Nocturne", 4, 1540, 470, 325, 1.42, 1, 0.0, 8, "v8", "2a4a72", "0b0b0d", 0.75, "Grand tourisme. Confortable à 300 km/h."],
	"brutus": ["Brutus 427", "Ironside", 4, 1690, 520, 290, 1.26, 1, 0.1, 6, "v8", "1b1c1f", "c25a08", 0.5, "Muscle car. Fume ses pneus à la demande."],
	"kairos": ["Kairos RS4", "Vesta Racing", 4, 1280, 330, 262, 1.5, 2, 0.85, 6, "turbo", "1a4fa8", "e8c010", 0.45, "Reine du rallye, faite pour la terre et la neige."],
	"titan": ["Titan 6x6", "Ironside", 4, 3100, 430, 185, 1.25, 2, 1.0, 6, "v8", "3a3d36", "101114", 0.2, "Six roues motrices. Grimpe là où les autres renoncent."],
	"scarabee": ["Scarabée", "Dunes & Fils", 4, 720, 190, 185, 1.3, 1, 1.0, 5, "l4", "d8700a", "101114", 0.3, "Buggy de dunes, débattements énormes."],
	"ambre61": ["Ambre 61", "Forgia", 4, 1180, 260, 252, 1.24, 1, 0.1, 5, "v12", "8c1218", "d8cfb8", 0.5, "Chef-d’œuvre des années 60, V12 et volant en bois."],
	"faucon": ["Faucon 1000R", "Ripasso", 4, 200, 155, 305, 1.55, 1, 0.0, 6, "moto", "b00d12", "101114", 0.5, "Superbike de piste, immatriculée par miracle."],
	"spectre": ["Spectre H2", "Hélion", 4, 235, 230, 348, 1.55, 1, 0.0, 1, "elec", "101215", "1a1c20", 0.6, "Hyper-moto électrique silencieuse."],
	"martinet": ["Martinet 300", "Aérion", 4, 760, 260, 385, 1.0, 1, 0.0, 1, "helice", "b01012", "f0f0ee", 0.3, "Avion de voltige. Boucles, tonneaux, vrilles."],
	"colibri": ["Colibri", "Aérion", 4, 1150, 420, 235, 1.0, 1, 0.0, 1, "heli", "12407a", "e0e4e8", 0.5, "Hélicoptère léger et précis."],
	"riviera": ["Riviera", "Cala Marine", 4, 1700, 420, 96, 1.0, 1, 0.0, 1, "bateau", "6a3412", "e8e2d4", 0.3, "Canot en acajou verni. L’élégance sur l’eau."],
	"blizzard": ["Blizzard", "Aérion", 4, 980, 260, 172, 1.0, 1, 1.0, 1, "helice", "8b939c", "8c1512", 0.55, "Trois skis et un moteur d’avion. Il glisse très bien, il s’arrête très mal."],
	"salamandre": ["Salamandre", "Forges Noires", 4, 2600, 260, 82, 1.0, 2, 1.0, 1, "diesel", "2c2f33", "a8481a", 0.35, "Deux vis géantes à la place des roues. La lave, la boue et la neige la portent, la route la fatigue."],
	"quadrige": ["Quadrige", "Ripasso", 4, 260, 190, 158, 1.0, 1, 0.8, 1, "bicyl", "9c1410", "5a3a1c", 0.45, "Char de course tiré par deux motos sans pilote. Anticipe tes virages."],
	"aero": ["Aéro 6", "Abyssale", 4, 1300, 240, 118, 1.0, 1, 1.0, 1, "helice", "d8dadc", "d05808", 0.2, "Aéroglisseur : plage, eau, marais, sans s’arrêter."],
	"vesta": ["Vesta R", "Vesta Racing", 3, 1330, 230, 240, 1.36, 1, 0.1, 6, "l4", "a01014", "0b0b0d", 0.6, "Coupé sportif équilibré."],
	"mistral": ["Mistral", "Solane", 3, 1080, 118, 188, 1.24, 0, 0.2, 6, "l4", "e2b008", "0b0b0d", 0.4, "Ta première voiture. Vive et facile."],
	"solane": ["Solane S", "Solane", 3, 1520, 190, 220, 1.22, 1, 0.1, 8, "v6", "2c3238", "0b0b0d", 0.7, "Berline discrète et rapide."],
	"nomade": ["Nomade", "Ironside", 3, 1950, 200, 152, 1.12, 2, 1.0, 6, "diesel", "4c5a3c", "101114", 0.15, "Vrai 4x4 à l’ancienne."],
	"bucheron": ["Bûcheron", "Ironside", 3, 2150, 280, 170, 1.1, 2, 0.8, 6, "v8", "7a2412", "101114", 0.4, "Pick-up de travail."],
	"atlas": ["Atlas", "Solane", 3, 2050, 260, 196, 1.16, 2, 0.6, 8, "v6", "d8dade", "101114", 0.7, "Grand SUV confortable."],
	"livreur": ["Livreur", "Solane", 3, 1980, 110, 142, 1.0, 0, 0.2, 6, "diesel", "e6e6e4", "2060a0", 0.1, "Fourgon. Lent, mais il passe partout en ville."],
	"criquet": ["Criquet 450", "Ripasso", 3, 122, 42, 136, 1.3, 1, 1.0, 5, "cross", "d85a08", "f0f0f0", 0.1, "Moto-cross, saute tout."],
	"vagabonde": ["Vagabonde", "Ripasso", 3, 215, 55, 160, 1.2, 1, 0.3, 5, "bicyl", "20302a", "6a3010", 0.5, "Bicylindre rétro pour prendre son temps."],
	"libellule": ["Libellule", "Solane", 3, 118, 16, 92, 1.12, 1, 0.2, 1, "scoot", "9cc4b4", "7a1a14", 0.2, "Scooter italien. La ville sans effort."],
	"mule": ["Mule", "Dunes & Fils", 3, 290, 40, 112, 1.2, 2, 1.0, 5, "cross", "8a1410", "101114", 0.2, "Quad robuste."],
	"puce": ["Puce", "Écurie Vaste", 3, 95, 24, 128, 1.9, 1, 0.0, 1, "kart", "c81410", "101114", 0.1, "Kart de compétition au ras du sol."],
	"ecume": ["Écume", "Cala Marine", 3, 900, 165, 88, 1.0, 1, 0.0, 1, "bateau", "d8d8d4", "14161a", 0.1, "Semi-rigide polyvalent."],
	"raie": ["Raie", "Cala Marine", 3, 340, 150, 108, 1.0, 1, 0.0, 1, "jetski", "d01c0c", "101114", 0.3, "Jet-ski nerveux."],
	"alize": ["Alizé", "Aérion", 3, 860, 170, 245, 1.0, 1, 0.0, 1, "helice", "e4e6e8", "1a4a8a", 0.2, "Avion de tourisme, idéal pour apprendre."],
	"cormoran": ["Cormoran", "Aérion", 3, 1350, 280, 232, 1.0, 1, 0.0, 1, "helice", "d0a010", "101114", 0.2, "Hydravion : pose-toi sur n’importe quel lac."],
}
const PNJ := {"taxi": ["Taxi", "Solane", 3, 1560, 180, 220, 1.2, 1, 0.1, 8, "l4", "e0a008", "0b0b0d", 0.3, ""], "police": ["Patrouille", "Solane", 3, 1620, 300, 265, 1.35, 1, 0.1, 8, "v8", "101418", "f0f0f0", 0.4, ""], "bus": ["Bus", "Solane", 3, 11000, 260, 110, 0.95, 1, 0.0, 6, "diesel", "1a5a8a", "e8e8e8", 0.2, ""], "camion": ["Camion", "Ironside", 3, 7500, 240, 120, 0.95, 1, 0.1, 6, "diesel", "8a2010", "e0e0e0", 0.2, ""]}
const NITRO := ["selene", "vulcan", "aurion", "kryos", "tempest", "monoplace", "chronos", "neon86", "celeste", "brutus", "kairos", "vesta", "lumen", "faucon", "spectre", "lame", "raie", "martinet"] # sportives : la nitro s'achète à l'atelier
const NITRO_ORIGINE := ["comete", "zephyr", "foudre", "reacteur", "orbe"] # fusée et réacteurs : fournie avec le véhicule
static func nitro(id: String) -> int: return 2 if id in NITRO_ORIGINE else (1 if id in NITRO else 0) ## 0 : jamais, 1 : à acheter, 2 : d'origine
const K := ["nom", "marque", "etoiles", "kg", "kw", "vmax", "grip", "trans", "off", "rap", "son", "c1", "c2", "metal", "texte"]
static var _c := {}
static func fiche(id: String) -> Dictionary:
	if _c.has(id): return _c[id]
	var a: Array = V[id] if V.has(id) else PNJ[id]; var r := {"id": id}
	for i in K.size(): r[K[i]] = a[i]
	var d: Dictionary = Modele.data()[id]; r["genre"] = d.genre; r["fusee"] = d.get("fusee", 0); r["vol"] = d.get("vol", 0); _c[id] = r; return r
static func par_etoiles(e: int) -> Array[String]:
	var r: Array[String] = []; for k: String in V: if V[k][2] == e: r.append(k)
	return r
static func type(id: String) -> String: ## famille affichée
	var g: String = Modele.data()[id].genre; return {"voiture": "Voiture", "moto": "Moto", "quad": "Quad", "bateau": "Bateau", "aeroglisseur": "Aéroglisseur", "sousmarin": "Sous-marin", "avion": "Avion", "helico": "Hélicoptère", "motovolante": "Moto volante", "marcheur": "Marcheur à quatre pattes", "jetpack": "Sac à dos volant", "traineau": "Aérotraîneau", "vis": "Engin à vis", "attelage": "Char à moteur", "soucoupe": "Soucoupe"}.get(g, g)
