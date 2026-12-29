class_name EssaiChocs
## Dix chocs différents sur un plateau plat : tôle, roues, portières, puis comment la voiture roule encore. chocs:mistral,nomade
var E: Essai
const CAS := [ # nom, vitesse (droite, avant) en km/h, obstacle : taille (largeur, longueur) et place (droite, avant) par rapport à la voiture, tourné de
	["mur 50", 0, 50, 20.0, 1.0, 0.0, 12.0, 0.0], ["mur 110", 0, 110, 20.0, 1.0, 0.0, 12.0, 0.0], ["coin gauche 60", 0, 60, 2.0, 2.0, -1.45, 12.0, 0.0], ["coin gauche 120", 0, 120, 2.0, 2.0, -1.45, 12.0, 0.0], ["poteau 70", 0, 70, 0.4, 0.4, 0.0, 12.0, 0.0],
	["mur en biais 90", 0, 90, 30.0, 1.0, 0.0, 14.0, 0.6], ["côté droit 40", 40, 0, 0.4, 0.4, 5.0, 0.0, 0.0], ["côté droit 80", 80, 0, 0.4, 0.4, 6.0, 0.0, 0.0], ["roue arrière 70", 70, 0, 0.4, 0.4, 6.0, -1.4, 0.0], ["arrière 60", 0, -60, 20.0, 1.0, 0.0, -10.0, 0.0]]
func lancer(e: Essai, q: String) -> void:
	E = e; Sols.hum = 0.0; for id in q.get_slice(":", 1).split(","): for c: Array in CAS: await _un(id, c)
func _boite(s: Vector3, p: Vector3, r: float) -> StaticBody3D:
	var b := StaticBody3D.new(); b.collision_layer = 17; var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = s; c.shape = x; b.add_child(c); E.main.add_child(b); b.global_transform = Transform3D(Basis(Vector3.UP, r), p); return b
func _un(id: String, c: Array) -> void:
	var sol := _boite(Vector3(900, 4, 3000), Vector3(0, 2500, 0), 0.0); var v := Vehicule.neuf(id); E.main.add_child(v); v.joueur = true; v.sol_essai = 0; v.aide = 1.0; v.poser(Vector3(0, 2502.6, 0), 0.0); v.main = 1.0; await E._att(0.7); v.main = 0.0
	v.set_meta("m", 0.0); v.choc.connect(func(f: float, _p: Vector3) -> void: v.set_meta("m", maxf(v.get_meta("m"), f)))
	var o := _boite(Vector3(c[3], 4.0, c[4]), Vector3(c[5], 2504, -float(c[6])), c[7]); v.linear_velocity = Vector3(c[1], 0, -float(c[2])) / 3.6; await E._att(2.0); o.queue_free()
	var R := []; for i in v.wp.size(): R.append("partie" if v.sans[i] else ("%.1f" % v.voile[i] if v.voile[i] > 0.0 else "ok"))
	var Z := []; for z: int in v.m.zones: Z.append("%s %s" % [{1: "capot", 2: "pc avant", 4: "pc arrière", 8: "porte G", 16: "porte D"}[z], ["", "ouvert", "pend", "parti"][int(v.m.zones[z].e)]])
	v.poser(Vector3(0, v.global_position.y + 0.1, 0), 0.0); v.gaz = 1.0; await E._att(4.0); var p := v.global_position; var h := v.global_basis
	print("%-9s %-16s force %2.0f dégâts %.2f | roues %s | %s | ensuite 4 s à fond : %d km/h, écart %.0f m, penche %.0f° %.0f°" % [id, c[0], v.get_meta("m"), v.degats, " ".join(R), ", ".join(Z), v.linear_velocity.length() * 3.6, p.x, rad_to_deg(asin(h.x.y)), rad_to_deg(asin(-h.z.y))])
	v.queue_free(); sol.queue_free(); await E._att(0.05)
