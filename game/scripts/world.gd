extends Node
## Données du monde : altitude, routes, constantes. Partagé par le rendu et le jeu.
const SIZE := 12288.0
const HALF := 6144.0
const LAKE_Y := 26.0
var hq := true
var hd: PackedByteArray
var hn := 6144
var cell := 2.0
var minmax: PackedFloat32Array
var lake: PackedByteArray
var tex := {}
var surf: PackedByteArray
const BIOMES := ["Plaines d’Émeline", "Port-Solane", "Mer d’Ambre", "Couronne Blanche", "Lac Sélène", "Hautes-Dorées", "Côte Céladon", "Sylve d’Émeraude", "Terres de Cendre"]
const WV := [[0.92, 0.39, 61.0, 0.42], [0.66, 0.75, 37.0, 0.26], [0.98, -0.19, 23.0, 0.16], [0.31, 0.95, 14.6, 0.095], [0.77, -0.64, 9.3, 0.058], [-0.35, 0.94, 6.1, 0.034]]
var swell := 1.0
var wt := 0.0

func _enter_tree() -> void:
	hq = RenderingServer.get_current_rendering_method() != "gl_compatibility"
	hn = 6144 if hq and FileAccess.file_exists("res://assets/world/height_hi.bin") else 3072
	cell = SIZE / hn
	hd = Donnees.lire("res://assets/world/height_%s.bin" % ("hi" if hn == 6144 else "lo"))
	minmax = Donnees.lire("res://assets/world/minmax.bin").to_float32_array()
	lake = Donnees.lire("res://assets/world/lake.bin")
	surf = Donnees.lire("res://assets/world/surf.bin")
	tex.height = ImageTexture.create_from_image(Image.create_from_data(hn, hn, false, Image.FORMAT_RG8, hd))
	for k: String in ["normal", "soil", "road", "noise", "splat0", "splat1", "macro", "lampmap"]: tex[k] = Donnees.tex("res://assets/world/%s.png" % k)
	for k: String in ["height", "normal", "soil", "road", "noise"]: RenderingServer.global_shader_parameter_set("w_" + k, tex[k])
	RenderingServer.global_shader_parameter_set("w_lamp", tex.lampmap); tex.bio = ImageTexture.create_from_image(Image.create_from_data(768, 768, false, Image.FORMAT_RGBA8, Donnees.lire("res://assets/world/bio.bin"))); RenderingServer.global_shader_parameter_set("w_bio", tex.bio)
	var rg := Donnees.lire("res://assets/world/regions.bin") # couleurs du sol et de la roche de chaque région (tools/world/regions.py)
	for i in 2:
		var k: String = ["sol", "roc"][i]; var im := rg.slice(i * 2359296, (i + 1) * 2359296); var mo := i == 1 and not hq
		if mo: im.append_array(Donnees.lire("res://assets/world/monts.bin")) # téléphone : heures de soleil derrière les montagnes, rangées sous les roches
		tex[k] = ImageTexture.create_from_image(Image.create_from_data(768, 1536 if mo else 768, false, Image.FORMAT_RGBA8, im)); RenderingServer.global_shader_parameter_set("w_" + k, tex[k])

func height(x: float, z: float) -> float:
	var fx := clampf((x + HALF) / cell, 0.0, hn - 1.001); var fz := clampf((z + HALF) / cell, 0.0, hn - 1.001)
	var ix := int(fx); var iz := int(fz); fx -= ix; fz -= iz; var o := (iz * hn + ix) * 2; var r := hn * 2
	var a := hd.decode_u16(o); var b := hd.decode_u16(o + 2); var c := hd.decode_u16(o + r); var d := hd.decode_u16(o + r + 2)
	return ((a * (1.0 - fx) + b * fx) * (1.0 - fz) + (c * (1.0 - fx) + d * fx) * fz) * (1600.0 / 65535.0) - 310.0

func normal(x: float, z: float, e := 2.0) -> Vector3:
	return Vector3(height(x - e, z) - height(x + e, z), 2.0 * e, height(x, z - e) - height(x, z + e)).normalized()

func in_lake(x: float, z: float) -> bool:
	var i := int((x + HALF) / 16.0); var j := int((z + HALF) / 16.0)
	return i >= 0 and j >= 0 and i < 768 and j < 768 and lake[j * 768 + i] > 0

func water_y(x: float, z: float) -> float:
	return LAKE_Y if in_lake(x, z) else 0.0

var sous := 0.0 # 1 quand la caméra est dans le tunnel : ni pluie, ni ciel dans les vitres
var _tunnels: Array = [] # [emprise, demi-largeur, axe]
func en_tunnel(p: Vector3) -> bool: ## ce point est-il dans le tunnel ? Le relief passe alors au-dessus : ne pas s'y recaler
	if _tunnels.is_empty():
		for d: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/tunnels.json")):
			var l := PackedVector3Array(); for q: Array in d.p: l.append(Vector3(q[0], q[1], q[2]))
			var r := Rect2(l[0].x, l[0].z, 0, 0); for q in l: r = r.expand(Vector2(q.x, q.z))
			_tunnels.append([r.grow(d.h + 1.0), float(d.h) + 0.5, l])
	var c := Vector2(p.x, p.z)
	for t: Array in _tunnels:
		if not (t[0] as Rect2).has_point(c): continue
		var l: PackedVector3Array = t[2]
		for i in l.size() - 1:
			var a := Vector2(l[i].x, l[i].z); var ab := Vector2(l[i + 1].x, l[i + 1].z) - a; var k := (c - a).dot(ab) / ab.length_squared()
			if k < 0.0 or k > 1.0 or (c - a - ab * k).length() > t[1]: continue
			var y := lerpf(l[i].y, l[i + 1].y, k); if p.y > y - 2.0 and p.y < y + 9.0: return true
	return false

func biome(x: float, z: float) -> int:
	return surf[clampi(int((z + HALF) / 16.0), 0, 767) * 768 + clampi(int((x + HALF) / 16.0), 0, 767)]

func verglas(p: Vector3) -> float: ## plaques de glace des routes de montagne, de 0 à 1 : même calcul que verglas() dans bati.gdshader
	if p.y < 470.0 or biome(p.x, p.z) != 3: return 0.0
	var v := smoothstep(0.62, 0.86, sin(p.x * 0.043 + p.z * 0.019) * sin(p.z * 0.037 - p.x * 0.023) + 0.42 * sin(p.x * 0.117 + p.z * 0.071)) * smoothstep(470.0, 520.0, p.y)
	return 0.0 if v > 0.0 and en_tunnel(p) else v
func route(x: float, z: float) -> float: ## distance au bord de la route (négatif : sur la chaussée)
	var fx := clampf((x + HALF) / 4.0, 0.0, 3070.99); var fz := clampf((z + HALF) / 4.0, 0.0, 3070.99); var ix := int(fx); var iz := int(fz); fx -= ix; fz -= iz; var o := 589824 + iz * 3072 + ix
	return lerpf(lerpf(surf[o], surf[o + 1], fx), lerpf(surf[o + 3072], surf[o + 3073], fx), fz) / 8.0 - 8.0

func vague(x: float, z: float) -> float: ## hauteur de l'eau avec la houle (même calcul que le shader)
	var lac := in_lake(x, z); var lv := LAKE_Y if lac else 0.0; var a := (0.16 if lac else 1.0) * swell * lerpf(0.10, 1.0, smoothstep(0.5, 11.0, lv - height(x, z))); var y := lv
	for w: Array in WV: var k: float = TAU / w[2]; y += cos(k * (w[0] * x + w[1] * z) - sqrt(9.81 * k) * wt) * w[3] * a
	return y
