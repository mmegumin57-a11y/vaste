class_name Mes
## Mesure du temps passé dans chaque module (tests seulement) : moyenne et pire image.
static var on := false
static var s := {}; static var mx := {}; static var n := 0; static var t0 := 0; static var pires: Array = []; static var im := {}
static func deb() -> void: if on: t0 = Time.get_ticks_usec()
static func fin(k: String) -> void:
	if not on: return
	var d := (Time.get_ticks_usec() - t0) * 0.001; s[k] = float(s.get(k, 0.0)) + d; mx[k] = maxf(float(mx.get(k, 0.0)), d); im[k] = float(im.get(k, 0.0)) + d; t0 = Time.get_ticks_usec()
static func image(dt: float) -> void:
	if not on: return
	n += 1
	if dt > 0.030: var L: Array = im.keys().filter(func(k: String) -> bool: return im[k] > 1.5); pires.append("%d ms : %s" % [int(dt * 1000.0), ", ".join(L.map(func(k: String) -> String: return "%s %.0f" % [k, im[k]]))])
	im = {}
static func raz() -> void: s = {}; mx = {}; n = 0; pires = []; im = {}; on = true
static func bilan() -> String:
	var K := s.keys(); K.sort_custom(func(a: String, b: String) -> bool: return s[a] > s[b]); var o := ""
	for k: String in K: if s[k] / maxf(n, 1.0) > 0.03 or mx[k] > 2.0: o += "%s %.2f (max %.1f)  " % [k, s[k] / maxf(n, 1.0), mx[k]]
	return o + ("\n   images lentes : " + " | ".join(pires.slice(0, 12)) if pires.size() > 0 else "")
static var t_etape := 0
static func etape(n: String) -> void: ## chronomètre du démarrage (--temps)
	if t_etape < 0: return
	if t_etape == 0 and not "--temps" in OS.get_cmdline_user_args(): t_etape = -1; return
	var t := Time.get_ticks_msec(); print("DÉMARRAGE %6d ms (+%5d) %s" % [t, t - t_etape, n]); t_etape = t
