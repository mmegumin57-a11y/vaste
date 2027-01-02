class_name Piquets extends Node
## Piquets, jalons et balises : les véhicules passent au travers. Le piquet touché se couche dans le sens du passage, puis se redresse comme un piquet de slalom.
const FIN := 0.145 # demi-largeur (m) au-dessous de laquelle un poteau est souple
const HAUT := 4.6
const SOUPLE := 128; const LAMPADAIRE := 256 # couches de collision : Rato à pied bute contre les deux, un véhicule seulement contre la seconde, et pas en course
const N := 3
static var G := {} # cases de 8 m -> [[position du pied, hauteur, tuile], …]
var L: Array = [] # piquets en train de plier : {p, c, a, w, dessus}
static func ajoute(p: Vector3, h: float, k: Vector2i) -> void:
	var c := Vector2i(floori(p.x / 8.0), floori(p.z / 8.0)); if not G.has(c): G[c] = []
	(G[c] as Array).append([p, h, k])
static func retire(k: Vector2i) -> void: ## la tuile de 128 m k n'est plus chargée
	for j in range(k.y * 16 - 768, k.y * 16 - 752): for i in range(k.x * 16 - 768, k.x * 16 - 752): G.erase(Vector2i(i, j))
func _physics_process(dt: float) -> void:
	var J: Node = Engin.jeu; if J == null or not is_instance_valid(J): return
	for e: Dictionary in L: e.dessus = false
	if J.veh: _passe(J.veh, true)
	if J.courses.etat == "course": for v: Variant in J.rivaux: if is_instance_valid(v): _passe(v, false)
	if L.is_empty(): return
	for e: Dictionary in L:
		if e.dessus: e.a = move_toward(e.a, 1.38, dt * 16.0); e.w = 0.0
		else: e.w += (-95.0 * e.a - 6.5 * e.w) * dt; e.a += e.w * dt
	L = L.filter(func(e: Dictionary) -> bool: return e.dessus or absf(e.a) > 0.008 or absf(e.w) > 0.08)
	var H := Vector4.ZERO
	for i in N:
		var on := i < L.size(); RenderingServer.global_shader_parameter_set("piquet%d" % i, Vector4(L[i].p.x, L[i].p.y, L[i].p.z, L[i].a) if on else Vector4.ZERO); if on: H[i] = L[i].c
	RenderingServer.global_shader_parameter_set("piquet_cap", H)
func _passe(v: Vehicule, moi: bool) -> void:
	if v.linear_velocity.length() < 0.8: return
	var X := v.global_transform; var I := X.affine_inverse(); var c := Vector2i(floori(X.origin.x / 8.0), floori(X.origin.z / 8.0)); var la: float = float(v.d.la) * 0.5 + 0.06; var l: float = float(v.d.l) * 0.5 + 0.10
	for j in range(-1, 2): for i in range(-1, 2):
		for q: Array in G.get(c + Vector2i(i, j), []):
			var p: Vector3 = q[0]; var o := I * Vector3(p.x, clampf(X.origin.y + 0.5, p.y, p.y + float(q[1])), p.z); if absf(o.x) > la or absf(o.z) > l or o.y < -0.6 or o.y > float(v.d.h) + 0.4: continue
			var e: Variant = null; for z: Dictionary in L: if z.p == p: e = z
			if e == null:
				if L.size() >= N:
					if not moi: continue
					L.pop_front()
				e = {"p": p, "c": atan2(v.linear_velocity.x, v.linear_velocity.z), "a": 0.0, "w": 0.0, "dessus": true}; L.append(e)
				if moi and Sons.I: Sons.I.jouer("heurt", clampf(v.linear_velocity.length() * 0.02, 0.15, 0.5), p + Vector3.UP * 0.6, randf_range(1.15, 1.4))
			e.dessus = true
