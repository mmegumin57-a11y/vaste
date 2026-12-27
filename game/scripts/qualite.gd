class_name Qualite extends Node
## Qualité d'image : Fluide, Équilibre, Beauté. En automatique, surveille les images par seconde ; sur téléphone, la résolution interne s'ajuste en continu.
var main: Node3D
var niv := 1
var auto := true
var ech := 0.62 # résolution interne (téléphone)
var ao: CompositorEffect # occlusion.gd, chargé seulement sur PC : ses classes n'existent pas dans un navigateur
var comp: Compositor
var dern := 0; var som := 0.0; var nb := 0; var patience := 6.0; var essai := -1.0; var depuis := 0.0
var lab: Label; var couche: CanvasLayer; var ips := false; var li := 0.0; var ln := 0
const LIGNES := [Vector3(380, 480, 600), Vector3(460, 600, 780), Vector3(620, 780, 1080)] # téléphone : hauteur de l'image 3D en lignes (au plus bas, au départ, au mieux)
func bornes() -> Vector3: var h := maxf(float(get_window().size.y), 1.0); var l: Vector3 = LIGNES[niv]; return Vector3(minf(l.x / h, 0.9), minf(l.y / h, 1.0), minf(l.z / h, 1.0))
func _ready() -> void:
	process_priority = -50; process_mode = Node.PROCESS_MODE_ALWAYS
	if World.hq: ao = load("res://scripts/occlusion.gd").new(); comp = Compositor.new(); comp.compositor_effects = [ao]; main.cam.compositor = comp
	couche = CanvasLayer.new(); couche.layer = 30; add_child(couche); lab = UI.ombre(UI.texte("", 17, 600), 0.6, 6); couche.add_child(lab); UI.ancre(lab, Control.PRESET_TOP_RIGHT, -30, 78); lab.visible = false; get_window().size_changed.connect(func() -> void: appliquer(niv if not auto else -1, false)); appliquer(-1)
func trafic() -> int: return ([40, 52, 60] if World.hq else [8, 12, 14])[niv]
func appliquer(n: int, neuf := true) -> void: ## -1 : automatique
	auto = n < 0; if neuf: niv = 1 if auto else n
	som = 0.0; nb = 0; patience = 6.0; var vp := get_viewport(); var h := float(get_window().size.y); var e: Environment = main.atmos.env
	if World.hq:
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2; vp.scaling_3d_scale = clampf([0.50, 0.59, 0.77][niv] + clampf((1440.0 - h) / 1440.0 * 0.35, 0.0, 0.25), 0.4, 1.0); vp.anisotropic_filtering_level = Viewport.ANISOTROPY_8X
		RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 4096][niv], true); e.ssao_enabled = false; e.ssil_enabled = niv == 2; main.water.mirror_scale = [0.34, 0.5, 0.6][niv]
	else:
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR; var b := bornes(); ech = clampf(b.y if neuf else ech, b.x, b.z); vp.scaling_3d_scale = ech; vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][niv]; RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 2048][niv], true); e.glow_enabled = niv > 0; main.veg.couvert(niv)
func _process(_dt: float) -> void:
	var t := Time.get_ticks_usec(); var d := (t - dern) * 1e-6; dern = t
	li += d; ln += 1
	if li > 0.5:
		if ips: lab.text = "%d images/s" % roundi(ln / li); lab.reset_size()
		li = 0.0; ln = 0
	lab.visible = ips; if d > 0.25 or get_tree().paused or not get_window().has_focus(): som = 0.0; nb = 0; return
	som += d; nb += 1; patience -= d; depuis += d
	if World.hq:
		if auto and som > 5.0:
			var m := som / nb; som = 0.0; nb = 0
			if patience < 0.0 and m > 1.0 / 56.0: # sous 56 images par seconde : on allège d'un cran
				if niv > 0: niv -= 1; appliquer(-1, false)
				else: get_viewport().scaling_3d_scale = maxf(get_viewport().scaling_3d_scale - 0.06, 0.40)
	elif som > 0.8:
		var m := som / nb; som = 0.0; nb = 0; var b := bornes(); var a := ech
		if m > 0.0185: ech = maxf(ech - (0.10 if m > 0.024 else 0.05), b.x); patience = 45.0 if essai >= 0.0 and depuis - essai < 3.0 else 8.0; essai = -1.0
		elif patience < 0.0 and m < 0.0174 and ech < b.z: ech = minf(ech + 0.04, b.z); essai = depuis; patience = 3.0 # il y a peut-être de la marge : petit essai
		if ech != a: get_viewport().scaling_3d_scale = ech
		if auto and m > 0.022 and ech <= b.x + 0.001 and niv > 0: niv -= 1; appliquer(-1, false)
