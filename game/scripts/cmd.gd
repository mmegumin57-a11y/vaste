class_name Cmd
## Commandes : clavier (positions physiques : marche en AZERTY et QWERTY), manette et tactile réunis.
static var tact := {"x": 0.0, "y": 0.0, "gaz": 0.0, "frein": 0.0, "main": 0.0, "turbo": 0.0, "monte": 0.0, "lacet": 0.0}
static var tactile := false
static var regard := Vector2.ZERO # déplacement de caméra cumulé (souris, doigt)
static var inverse := false
static func init() -> void:
	var A := {"avancer": [KEY_W, JOY_AXIS_TRIGGER_RIGHT, 1], "reculer": [KEY_S, JOY_AXIS_TRIGGER_LEFT, 1], "gauche": [KEY_A, JOY_AXIS_LEFT_X, -1], "droite": [KEY_D, JOY_AXIS_LEFT_X, 1], "haut": [KEY_UP, JOY_AXIS_LEFT_Y, -1], "bas": [KEY_DOWN, JOY_AXIS_LEFT_Y, 1], "rgauche": [KEY_LEFT, JOY_AXIS_RIGHT_X, -1], "rdroite": [KEY_RIGHT, JOY_AXIS_RIGHT_X, 1], "vhaut": [KEY_NONE, JOY_AXIS_RIGHT_Y, -1], "vbas": [KEY_NONE, JOY_AXIS_RIGHT_Y, 1],
		"vol_plus": [KEY_SHIFT, JOY_AXIS_TRIGGER_RIGHT, 1], "vol_moins": [KEY_CTRL, JOY_AXIS_TRIGGER_LEFT, 1]} # en vol : plus et moins de gaz
	for k: String in A:
		if not InputMap.has_action(k): InputMap.add_action(k, 0.15)
		if A[k][0] != KEY_NONE: var e := InputEventKey.new(); e.physical_keycode = A[k][0]; InputMap.action_add_event(k, e)
		var j := InputEventJoypadMotion.new(); j.axis = A[k][1]; j.axis_value = A[k][2]; InputMap.action_add_event(k, j)
	var B := {"saut": [KEY_SPACE, JOY_BUTTON_A], "sprint": [KEY_SHIFT, JOY_BUTTON_X], "descendre": [KEY_CTRL, JOY_BUTTON_B], "action": [KEY_E, JOY_BUTTON_Y], "camera": [KEY_V, JOY_BUTTON_RIGHT_STICK], "klaxon": [KEY_H, JOY_BUTTON_LEFT_STICK], "phares": [KEY_L, JOY_BUTTON_DPAD_LEFT], "reset": [KEY_R, JOY_BUTTON_DPAD_DOWN], "carte": [KEY_M, JOY_BUTTON_BACK], "menu": [KEY_ESCAPE, JOY_BUTTON_START], "garage": [KEY_G, JOY_BUTTON_DPAD_UP], "voler": [KEY_F, JOY_BUTTON_RIGHT_SHOULDER], "photo": [KEY_P, JOY_BUTTON_LEFT_SHOULDER], "arriere": [KEY_B, JOY_BUTTON_INVALID], "service": [KEY_T, JOY_BUTTON_INVALID],
		"vol_monte": [KEY_S, JOY_BUTTON_A], "vol_baisse": [KEY_W, JOY_BUTTON_B], "vol_nitro": [KEY_SPACE, JOY_BUTTON_X]} # en vol, comme un manche : S tire (monter), Z pousse (descendre)
	for k: String in B:
		if not InputMap.has_action(k): InputMap.add_action(k)
		var e := InputEventKey.new(); e.physical_keycode = B[k][0]; InputMap.action_add_event(k, e)
		if B[k][1] != JOY_BUTTON_INVALID: var j := InputEventJoypadButton.new(); j.button_index = B[k][1]; InputMap.action_add_event(k, j)
static func axe(a: String, b: String) -> float: return Input.get_action_strength(b) - Input.get_action_strength(a)
static func mouvement() -> Vector2: return Vector2(axe("gauche", "droite") + tact.x, axe("reculer", "avancer") + axe("bas", "haut") - tact.y).limit_length(1.0)
static func en_vol(v: Vehicule) -> bool: return v.genre in ["avion", "helico", "motovolante"] or v.genre in Engin.VOLE or v.en_vol ## commandes de vol
static func vehicule(v: Vehicule) -> void: ## remplit les commandes du véhicule du joueur
	var gaz := clampf(Input.get_action_strength("avancer") + tact.gaz, 0.0, 1.0); var fr := clampf(Input.get_action_strength("reculer") + tact.frein, 0.0, 1.0); var x := clampf(axe("gauche", "droite") + tact.x, -1.0, 1.0); v.turbo = v.a_nitro and (Input.is_action_pressed("sprint") or tact.turbo > 0.5); v.gaz = gaz; v.frein = fr
	if en_vol(v): # S monte, Z descend ; Maj et Ctrl : plus et moins de gaz (avion), avancer et reculer (les autres) ; Espace : nitro. Manette et doigt : comme avant
		var mt: float = Input.get_action_strength("vol_monte") - Input.get_action_strength("vol_baisse") + tact.monte; v.gaz = clampf(Input.get_action_strength("vol_plus") + tact.gaz, 0.0, 1.0); v.frein = clampf(Input.get_action_strength("vol_moins") + tact.frein, 0.0, 1.0); v.turbo = v.a_nitro and (Input.is_action_pressed("vol_nitro") or tact.turbo > 0.5); v.dir = x; v.main = 0.0
		if v.genre == "avion": v.tang = clampf((axe("haut", "bas") + tact.y) * (-1.0 if inverse else 1.0) + mt, -1.0, 1.0); v.lacet = axe("rgauche", "rdroite") if not tactile else 0.0
		else: v.tang = 0.0; v.monte = clampf(mt + axe("bas", "haut") * (1.0 if v.genre != "helico" else 0.0), -1.0, 1.0)
		return
	if v.genre == "sousmarin" or v.genre in Engin.MANCHE: v.dir = x; v.monte = clampf(Input.get_action_strength("saut") - Input.get_action_strength("descendre") + tact.monte + axe("bas", "haut"), -1.0, 1.0); v.tang = 0.0; v.main = 0.0; return
	v.tang = clampf(axe("haut", "bas") + tact.y, -1.0, 1.0) if v.genre == "moto" else 0.0 # tirer le guidon à soi ou pousser dessus
	v.dir = signf(x) * pow(absf(x), 1.25); v.main = clampf(Input.get_action_strength("saut") + tact.main, 0.0, 1.0)
