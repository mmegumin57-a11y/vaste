class_name Lieux
## Noms de quartiers, de rues et repères de la carte.
const Q := [["La Flèche", 430, 2330, 230], ["Vieux-Port", 60, 2720, 330], ["Les Docks", 1010, 3080, 300], ["Quartier d’affaires", 700, 2250, 300], ["La Promenade", 520, 3000, 420], ["Les Hauts-Solane", 560, 1880, 420], ["Garage Hélios", 100, 400, 130], ["Académie des Étoiles", -2766, -260, 480], ["Arbre-Soleil", 760, -2080, 520], ["Circuit de Nacre", -60, 3560, 960], ["Cimeblanche", 20, -2480, 230], ["Station Cimeblanche", -760, -2830, 300], ["Domaine skiable", -1050, -2750, 860], ["Cité de Thalassa", 2060, 3620, 330], ["Chutes de Thalassa", 2060, 3860, 130], ["Trou bleu", 3240, 3500, 90], ["Grotte des Lanternes", 3246, 3610, 70], ["Station Abysse", 2760, 3750, 120], ["Épave de l’Aurélie", 2440, 3985, 190], ["Fumeurs noirs", 3310, 3905, 100], ["Lac de saumure", 3060, 3985, 80], ["Porte des Abysses", 3560, 3870, 130], ["Arkaïne", 3130, 15, 230], ["Plateau des Pyramides", 1950, 760, 470], ["Mer de dunes", 3560, 420, 620], ["Grand Canyon", 3000, -640, 520], ["Fort Cendre", 2800, -2860, 320], ["Circuit de la Cala", 2480, 2160, 480], ["Aérodrome", 1350, 1440, 640], ["Cratère Ardent", 2980, -2800, 420], ["Casino du Grand Soleil", 640, 2830, 130], ["Stade des Sept Étoiles", 1352, 2560, 235], ["Palais de l’Onde", -1330, -4960, 260], ["Belvédère du Val", -578, -3892, 110], ["Gare des Bruyères", -4016, -494, 130], ["Château du Loch", -4700, -480, 220], ["Bourg des Landes", -3846, -35, 220], ["Piste du Record", 4760, 630, 420], ["Cimetière des avions", 4500, 560, 170], ["Centrale solaire", 5074, 307, 240], ["Village du Sel", 4267, 953, 190], ["Port-Basalte", 3537, -4985, 260], ["Bains de lave", 3184, -4488, 150], ["Moulin à riz", 3760, 2060, 150], ["Village flottant", 4530, 2910, 240], ["Village des pêcheurs", -5016, 2322, 220]]
const TERRES := [["Val des Pétales", -1278, -4448, 1900], ["Champs de Cendre", 3439, -3463, 1900], ["Désert de Sel", 4523, -100, 1400], ["Rizières de Céladon", 4220, 2270, 1050], ["Delta de la Sylve", -4100, 2771, 1650], ["Landes d’Argent", -4387, -610, 1250]] # terres ajoutées par le monde de 12 km
static var J := {}
static func mon() -> Dictionary:
	if J.is_empty(): J = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/monuments.json"))
	return J
static func ou(p: Vector3) -> Array: ## [lieu, rue]
	var a := ""; var bd := 1.0
	for q: Array in Q: var d: float = Vector2(p.x - float(q[1]), p.z - float(q[2])).length() / float(q[3]); if d < bd: bd = d; a = q[0]
	if a == "" and p.y < -100.0 and p.z > 3400.0: a = "Fosse de Thalassa"
	if a == "":
		bd = 1.0
		for q: Array in TERRES: var d: float = Vector2(p.x - float(q[1]), p.z - float(q[2])).length() / float(q[3]); if d < bd and World.biome(p.x, p.z) != 1: bd = d; a = q[0]
	if a == "": a = World.BIOMES[World.biome(p.x, p.z)]
	return [a, Reseau.rue(p)]
