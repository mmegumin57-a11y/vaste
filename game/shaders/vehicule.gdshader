shader_type spatial;
render_mode cull_back, diffuse_burley;
#include "res://shaders/world.gdshaderinc"
#include "res://shaders/monts.gdshaderinc"
// Matériau unique de tous les véhicules. COLOR : r occlusion, a matière (0 à 25). UV en mètres.
uniform vec3 peinture : source_color = vec3(0.45, 0.03, 0.04);
uniform vec3 peinture2 : source_color = vec3(0.02, 0.02, 0.025);
uniform vec3 cuir : source_color = vec3(0.045, 0.042, 0.04);
uniform vec3 fonte : source_color = vec3(0.42); // bloc moteur peint, propre à chaque voiture
uniform vec3 accent : source_color = vec3(0.35, 0.05, 0.04);
uniform vec3 jante : source_color = vec3(0.62, 0.63, 0.65);
uniform vec3 neon : source_color = vec3(0.85, 0.93, 1.0);
uniform float metal = 0.6; // 0 laque, 1 métallisé
uniform float mat_ = 0.0; // peinture mate
uniform float nacre = 0.0; // reflet changeant
uniform float sale = 0.0;
uniform vec3 sale_c = vec3(0.17, 0.135, 0.10); // couleur de la saleté : boue, poussière, sable, neige, sel
uniform float phares = 0.0;
uniform float feux = 0.0;
uniform float frein = 0.0;
uniform vec2 cligno = vec2(0.0);
uniform float recul = 0.0; // feux de recul
uniform vec4 lampes = vec4(0.0); // place des feux, en distance au milieu : feu arrière dedans, dehors, phare dedans, dehors
uniform vec2 ambre = vec2(1.0); // 1 : la carrosserie a déjà ses clignotants, avant et arrière
uniform float chaud = 0.0; // réacteur, échappement
uniform float rouge = 0.0; // métal rougi : les vis de la Salamandre au sortir de la lave
uniform float usure = 0.0;
uniform float gyro = 0.0; // gyrophares
uniform vec4 bord = vec4(0.7, 0.4, 0.0, 0.0); // carburant, température, clignotants, heure
uniform vec3 gant : source_color = vec3(0.30, 0.165, 0.085);
uniform vec3 manche : source_color = vec3(0.22, 0.25, 0.29);
global uniform vec4 sky_h;
global uniform vec4 sky_z;
uniform float fp = 0.0; // vue conducteur : masque la planche simple
uniform vec4 cab = vec4(9.0, 0.6, -9.0, 0.0); // volume de la cabine : la caisse y est ouverte en vue conducteur
uniform vec3 ciel : source_color = vec3(0.36, 0.35, 0.33);
uniform float planche = 0.0; // 1 : la planche de bord simple laisse la place à la détaillée
uniform float dedans = 0.0; // habitacle détaillé
uniform sampler2D car_ : filter_linear_mipmap, repeat_disable;
uniform sampler2D retro : filter_linear, repeat_disable;
uniform sampler2D plaques : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform int plaque = 3; // numéro de plaque, 0 à 15
uniform float retro_on = 0.0;
uniform vec4 cadran = vec4(0.0); // vitesse km/h, régime 0..1, rapport, éclat
uniform vec4 air = vec4(0.0); // avions et hélicoptères : altitude (m), montée (m/s), roulis, tangage (rad)
uniform vec4 air2 = vec4(0.0); // cap (rad), échelle du compteur (0 : pas un appareil volant), panne moteur
uniform vec4 foyer = vec4(0.0); // moteur qui a brûlé : place, puis noirci de 0 à 1
uniform vec4 casse = vec4(0.0); // phares avant gauche, avant droit, feux arrière gauche, arrière droit : 1 = cassé
uniform float capcar = 0.0; // 1 : capot en carbone, 2 : en gardant ses bandes
uniform vec4 baquet = vec4(0.0); // place des sièges avant remplacés (x, y, z) ; w = 1 : ceux d'origine sont cachés
uniform int motif = 0; // bandes peintes : 1 deux bandes, 2 bande décalée, 3 bas de caisse
uniform int fre = -1; // freins d'origine : 0 petits et étriers gris, 1 cachés (ceux de l'atelier prennent leur place), -1 tels quels
uniform vec3 phare_c : source_color = vec3(1.0); // teinte des phares
uniform int deco_on = 0; // décoration du joueur (deco.gd) : une image, cinq faces
uniform int plaque_on = 0; // plaque au texte choisi, dans la même image
uniform sampler2D deco : filter_linear_mipmap_anisotropic, repeat_disable; // couleurs déjà multipliées par l'opacité, encodées
uniform vec3 deco_d = vec3(1.8, 1.4, 4.4); // largeur, hauteur, longueur
uniform vec2 deco_k = vec2(0.1); // part de l'image par mètre
uniform float gomme = 0.0; // niveau des pneus, 0 à 3 : de moins en moins de sculptures
uniform int ote = 0; // pièces d'origine remplacées : drapeaux écrits dans le bleu des sommets par atelier.py
#include "res://shaders/tole.gdshaderinc"
varying float ao_l; // ombre douce, pour light()
#define AOL ao_l
varying float vern_; // vernis, pour light()
varying vec3 lp; varying vec3 ln; varying float dm; varying vec3 wp;
float h31(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
vec3 h33(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.xxy + p.yxx) * p.zyx); }
#include "res://shaders/cadran.gdshaderinc"
vec3 dlin(vec3 x) { return x * (x * (x * 0.305306011 + 0.682171111) + 0.012522878); }
vec4 colle(vec4 a, vec4 b) { return a * (1.0 - b.a) + b; }
vec4 stickers(vec3 p, vec3 no, vec2 gx, vec2 gy) { // couleur et opacité au point p de la tôle ; une face se fond quand la tôle tourne trop
	vec3 d = deco_d, a = abs(no); float l = d.z + 0.2, h = d.y + 0.1, w = d.x + 0.2, y = h - 0.05 - p.y; vec4 r = vec4(0.0);
	if (no.y > 0.30) r = textureGrad(deco, vec2(p.z + l * 0.5, 2.0 * h + w * 0.5 - p.x) * deco_k, gx, gy) * smoothstep(0.30, 0.42, no.y);
	if (a.z > 0.35) r = colle(r, textureGrad(deco, (no.z < 0.0 ? vec2(l + w * 0.5 - p.x, y) : vec2(l + w * 0.5 + p.x, h + y)) * deco_k, gx, gy) * smoothstep(0.35, 0.47, a.z));
	if (a.x > 0.30) r = colle(r, textureGrad(deco, (no.x < 0.0 ? vec2(p.z + l * 0.5, y) : vec2(l * 0.5 - p.z, h + y)) * deco_k, gx, gy) * smoothstep(0.30, 0.42, a.x));
	return r.a > 0.004 ? vec4(dlin(r.rgb / r.a), r.a) : vec4(0.0); }
void vertex() { MONTS((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
	lp = VERTEX; ln = NORMAL; dm = 0.0;
	if (nbosses > 0) { vec3 t = normalize(abs(NORMAL.y) < 0.8 ? cross(NORMAL, vec3(0.0, 1.0, 0.0)) : cross(NORMAL, vec3(1.0, 0.0, 0.0))), b = cross(NORMAL, t); float z = 0.0; VERTEX = enfonce(lp, dm); if (int(floor(COLOR.a * 255.0 / 8.0 + 0.01)) == 15) VERTEX += NORMAL * 0.03 * dm; if (dm > 0.0) NORMAL = normalize(cross(enfonce(lp + t * 0.02, z) - VERTEX, enfonce(lp + b * 0.02, z) - VERTEX)); }
	if ((fp > 0.5 || planche > 0.5) && COLOR.b > 0.5) VERTEX = vec3(0.0, 0.2, 0.0);
	if (ote > 0) { int bl = int(COLOR.b * 255.0 + 0.5); if (bl < 255 && (bl & ote) != 0) VERTEX = vec3(0.0, 0.2, 0.0); }
	if (fre >= 0) { int mf = int(floor(COLOR.a * 255.0 / 8.0 + 0.01)); if (mf == 12 && fre == 0) VERTEX.yz *= 0.86; else if (fre > 0 && (mf == 12 || mf == 13)) VERTEX = vec3(0.0, 0.2, 0.0); }
	if (baquet.w > 0.5) { vec3 q = vec3(abs(lp.x) - baquet.x, lp.yz - baquet.yz); int mb = int(floor(COLOR.a * 255.0 / 8.0 + 0.01)); if ((mb == 10 || mb == 11) && abs(q.x) < 0.236 && q.y > -0.19 && q.y < 0.76 && q.z > -0.29 && q.z < 0.53) VERTEX = vec3(0.0, 0.2, 0.0); }
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	if (cachee(lp)) discard;
	int m = int(floor(COLOR.a * 255.0 / 8.0 + 0.01)); float ao = COLOR.r; if (fp > 0.5 && (m <= 2 || m == 20 || m == 24 || m == 16 || (m == 6 && cab.w > 50.0)) && lp.y < cab.w && lp.y > 0.25 && abs(lp.x) < cab.y && lp.z < cab.z && lp.z > cab.x + 0.25 * (lp.x / cab.y) * (lp.x / cab.y)) discard; vec3 n = NORMAL, V = VIEW; float nv = clamp(dot(n, V), 0.0, 1.0), px = length(fwidth(lp)); if (capcar > 0.5 && (m == 0 || (m == 1 && capcar < 1.5) || m == 23) && piece(lp) == 1) m = 20; vec3 al = vec3(0.5), em = vec3(0.0); float ro = 0.5, me = 0.0, sp = 0.5, cc = 0.0, cr = 0.03, dirt = 1.0;
	float n1 = texture(w_noise, lp.xz * 0.9 + lp.y * 0.61).r, n2 = texture(w_noise, vec2(lp.z + lp.x * 0.7, lp.y) * 2.3).g; float on = max(phares, 0.0);
	if (dm > 0.03 && m != 7 && m != 8 && m != 15) { // froissures fines, à l'échelle du pixel
		vec3 a1 = vec3(1.0, 0.0, 0.0), a2 = vec3(0.0, 0.0, 1.0); if (abs(ln.y) < 0.6) { a2 = vec3(0.0, 1.0, 0.0); if (abs(ln.x) > 0.6) a1 = vec3(0.0, 0.0, 1.0); }
		vec2 q = vec2(dot(lp, a1), dot(lp, a2)) * 0.42; float c0 = abs(texture(w_noise, q).r - 0.5), c1 = abs(texture(w_noise, q + vec2(0.006, 0.0)).r - 0.5), c2 = abs(texture(w_noise, q + vec2(0.0, 0.006)).r - 0.5);
		n = normalize(n - (VIEW_MATRIX * MODEL_MATRIX * vec4(a1 * (c1 - c0) + a2 * (c2 - c0), 0.0)).xyz * 9.0 * smoothstep(0.03, 0.6, dm));
		q = q.yx * 3.1 + 0.37; c0 = abs(texture(w_noise, q).g - 0.5); c1 = abs(texture(w_noise, q + vec2(0.0, 0.012)).g - 0.5); c2 = abs(texture(w_noise, q + vec2(0.012, 0.0)).g - 0.5); n = normalize(n - (VIEW_MATRIX * MODEL_MATRIX * vec4(a1 * (c1 - c0) + a2 * (c2 - c0), 0.0)).xyz * 4.0 * smoothstep(0.1, 0.8, dm) * (1.0 - smoothstep(0.004, 0.02, px))); nv = clamp(dot(n, V), 0.0, 1.0); }
	int mp = m; if (m == 0 && motif > 0) { float x = abs(lp.x); if (motif == 1 ? (x > 0.09 && x < 0.30 && abs(ln.x) < 0.75) : (motif == 2 ? (lp.x > 0.22 && lp.x < 0.50 && abs(ln.x) < 0.75) : (lp.y < 0.46 + 0.05 * lp.z && abs(ln.x) > 0.35))) mp = 1; }
	vec4 st = vec4(0.0); vec2 gx_ = vec2(length(dFdx(lp)), 0.0) * deco_k, gy_ = vec2(0.0, length(dFdy(lp))) * deco_k; if (deco_on > 0 && (m == 0 || m == 1 || m == 23 || m == 20)) st = stickers(lp, normalize(ln), gx_, gy_);
	if (m == 0 || m == 1 || m == 23) { // clin(peinture) métallisée vernie
		vec3 p = mp == 0 ? clin(peinture) : (mp == 1 ? clin(peinture2) : vec3(0.80)); p = mix(p, st.rgb, st.a); float fl = 1.0 - pow(1.0 - nv, 2.0) * 0.45; al = mix(p, mix(p, vec3(p.b, p.r, p.g) * 0.8 + p * 0.4, 0.75), nacre * (1.0 - st.a) * pow(1.0 - nv, 1.4)) * mix(1.0, fl, metal);
		float k = metal * (1.0 - smoothstep(0.00012, 0.0005, px)); if (k > 0.01) { vec3 f = h33(floor(lp * 1900.0)) - 0.5; n = normalize(n + f * 0.14 * k); al *= 1.0 + (h31(floor(lp * 1900.0)) - 0.5) * 0.30 * k; }
		me = metal * 0.62 * (1.0 - 0.8 * st.a); ro = mix(0.42, 0.34, metal) + mat_ * 0.18; sp = 0.5; cc = 1.0 - mat_ * 0.92; cr = 0.018 + usure * 0.12;
		float g = 0.0;
		if (usure > 0.0) { // peinture fatiguée : ternie sur le dessus, petits éclats en bas de caisse et à l'avant, un peu de rouille autour
			vec2 q = abs(ln.y) > 0.6 ? lp.xz : vec2(lp.z + lp.x * 0.7, lp.y); float a1 = texture(w_noise, q * 0.9).r, a2 = texture(w_noise, q * 4.7 + 0.31).r, a3 = texture(w_noise, q * 0.31 + 0.6).r;
			float haut = smoothstep(0.35, 0.9, ln.y), bas_ = 1.0 - smoothstep(0.18, 0.62, lp.y), nez = smoothstep(0.30, 0.50, -lp.z / deco_d.z) * 0.6, gris = dot(al, vec3(0.3, 0.6, 0.1));
			al = mix(al, vec3(gris) * 0.75 + al * 0.35 + 0.015, usure * (0.16 + 0.34 * haut * smoothstep(0.35, 0.65, a3))); ro = mix(ro, 0.62, usure * (0.4 + 0.4 * haut)); al *= 1.0 - usure * 0.30 * bas_ * a1;
			float ch = a2 * 0.72 + a1 * 0.28 + 0.13 * max(bas_, nez); g = usure * smoothstep(0.705, 0.725, ch); al = mix(al, vec3(0.13, 0.055, 0.025), usure * 0.75 * smoothstep(0.665, 0.705, ch) * bas_); }
		if (dm > 0.15) { // éclats nets et rayures, là où la tôle a vraiment frotté
			float k2 = smoothstep(0.25, 0.95, dm), ry = lp.y * 150.0 + lp.z * 9.0 + n1 * 5.0, r0 = floor(ry), e1 = texture(w_noise, vec2((lp.z + lp.x) * 0.30 + r0 * 0.371, r0 * 0.0137)).r, e2 = texture(w_noise, vec2(lp.x + lp.z, lp.y) * 2.3).r;
			float ra_ = smoothstep(0.62, 0.70, e1 + 0.05 * k2) * (1.0 - smoothstep(0.25, 0.5, abs(fract(ry) - 0.5))) * (1.0 - smoothstep(0.004, 0.012, px)); g = max(g, k2 * max(ra_ * 0.8, smoothstep(0.76, 0.775, e2 + 0.05 * smoothstep(0.7, 1.0, dm)))); cc *= 1.0 - 0.55 * k2; ro = mix(ro, 0.5, 0.5 * k2); al *= 1.0 - 0.18 * k2 * n1; }
		if (g > 0.0) { al = mix(al, vec3(0.20, 0.20, 0.205), g * 0.85); me = mix(me, 0.6, g); ro = mix(ro, 0.50, g); cc *= 1.0 - g; }
	} else if (m == 2) { al = vec3(0.010, 0.010, 0.012); ro = 0.10; sp = 0.55; cc = 0.6; }
	else if (m == 3) { al = vec3(0.018) * (0.8 + 0.4 * n2); ro = 0.82; sp = 0.35; }
	else if (m == 4) { al = clin(jante); me = 1.0; ro = 0.10; }
	else if (m == 5 && abs(COLOR.b - 0.55) < 0.03) { al = clin(fonte) * (0.80 + 0.30 * n2); me = 0.25; ro = 0.42; sp = 0.5; }
	else if (m == 5) { al = clin(jante) * 0.72 * (0.86 + 0.22 * n2); me = 0.92; ro = 0.30; }
	if (m == 4 || m == 5) { if (abs(COLOR.b - 0.4) < 0.03) al = vec3(0.60, 0.235, 0.115) * (0.85 + 0.25 * n2); else if (abs(COLOR.b - 0.2196) < 0.02) { al = vec3(0.50, 0.325, 0.125) * (0.82 + 0.26 * n2); ro = 0.36; } } // cuivre (102), laiton (56) ; 255 : caché en vue conducteur, reste chromé
	else if (m == 6) { al = vec3(0.012, 0.015, 0.017); ro = 0.03; sp = 0.72; cc = 0.5; }
	else if (m == 7) { // optique avant : lentilles et réflecteurs sous une glace
		float w = max(COLOR.g, 0.02), L = w * 1.22, s0 = UV.x / L, c0 = fract(s0) - 0.5; vec2 q = vec2(c0 * L, (UV.y - 0.5) * w) / (0.5 * w); float r = length(q), lens = 1.0 - smoothstep(0.58, 0.63, r), ring = smoothstep(0.60, 0.64, r) * (1.0 - smoothstep(0.76, 0.82, r)); vec3 T = normalize(dFdx(VERTEX) * dFdy(UV.x) * -1.0 + dFdy(VERTEX) * dFdx(UV.x) + 1e-6);
		float rib = sin(UV.x * 520.0) * (1.0 - smoothstep(0.001, 0.004, px)); al = mix(vec3(0.045, 0.047, 0.052), vec3(0.55, 0.57, 0.60), ring); al = mix(al, vec3(0.10, 0.115, 0.13), lens); me = mix(0.75, 0.95, ring) * (1.0 - lens); ro = mix(0.24, 0.05, lens); n = normalize(n + T * (rib * 0.16 * (1.0 - lens) * (1.0 - ring)) + (h33(vec3(floor(q * 3.0), 2.0)) - 0.5) * 0.10 * (1.0 - lens) + vec3(q * vec2(0.55, -0.55) * lens, 0.0)); cc = 1.0; cr = 0.01; dirt = 0.4;
		em = clin(phare_c) * vec3(1.0, 0.97, 0.92) * on * (0.55 + 14.0 * lens * (1.0 - 0.6 * r) + 1.4 * ring) + vec3(0.9, 0.95, 1.0) * 0.55 * smoothstep(0.93, 0.965, abs(UV.y * 2.0 - 1.0));
		float ca = lp.x < 0.0 ? casse.x : casse.y; if (ca > 0.0) { float e_ = abs(texture(w_noise, lp.xy * 1.9).r - 0.5); em *= 1.0 - ca; al = mix(al, mix(vec3(0.02), vec3(0.55), smoothstep(0.035, 0.01, e_)), ca); me *= 1.0 - ca; ro = mix(ro, 0.7, ca); cc *= 1.0 - ca; } }
	else if (m == 8) { float li = step(0.9, COLOR.g); vec3 f = (h33(floor(lp * 70.0)) - 0.5) * (1.0 - li); n = normalize(n + f * 0.25); al = vec3(0.26, 0.006, 0.008); ro = 0.10; cc = 1.0; cr = 0.01; dirt = 0.4; float b = fract(lp.x * 26.0); em = vec3(1.0, 0.030, 0.022) * (0.10 + max(feux, on * 0.85) * 1.5 + frein * 7.0) * mix(0.55 + 0.6 * smoothstep(0.1, 0.4, b) * smoothstep(0.95, 0.65, b), 0.9, li); float ca = lp.x < 0.0 ? casse.z : casse.w; em *= 1.0 - ca; al = mix(al, vec3(0.05, 0.004, 0.004), ca); cc *= 1.0 - ca * 0.8; }
	else if (m == 9) { al = vec3(0.42, 0.13, 0.01); ro = 0.12; cc = 1.0; dirt = 0.4; }
	else if (m == 10 || m == 11 || m == 18) { al = m == 11 ? clin(accent) : (m == 10 ? clin(cuir) : (dedans > 0.5 ? clin(ciel) : clin(cuir) * 1.7)); vec3 f = vec3(texture(w_noise, UV * 6.0).rg - 0.5, 0.0) + vec3(texture(w_noise, UV * 47.0).rg - 0.5, 0.0) * 1.3; al *= 0.80 + 0.45 * texture(w_noise, UV * 31.0).b; n = normalize(n + f * 0.25); ro = m == 18 ? 0.92 : 0.52; sp = 0.4; dirt = 0.0; }
	else if (m == 12) { float r = UV.y; al = vec3(0.27, 0.265, 0.26) * (0.86 + 0.2 * sin(r * 1900.0) * (1.0 - smoothstep(0.0008, 0.003, px))); me = 0.95; ro = 0.30; al = mix(al, vec3(0.05), step(0.82, texture(w_noise, UV * 9.0).g) * 0.5);
		if (COLOR.g > 0.1 && abs(ln.x) > 0.7) { // disques de l'atelier : 0,25 rainurés, 0,5 percés et rainurés, 0,75 carbone-céramique
			float a_ = atan(lp.y, lp.z) / 6.2832, rr = length(lp.yz), fin_ = 1.0 - smoothstep(0.0015, 0.005, px);
			if (COLOR.g > 0.6) { al = vec3(0.105, 0.108, 0.112) * (0.55 + 0.9 * texture(w_noise, lp.yz * 21.0).r); al = mix(al, vec3(0.20, 0.20, 0.21), step(0.63, texture(w_noise, lp.zy * 47.0).g) * 0.55 * fin_); me = 0.25; ro = 0.42; sp = 0.6; }
			float ra = (abs(fract(a_ * (COLOR.g > 0.4 ? 6.0 : 10.0) + rr * 2.6) - 0.5)) * rr * 6.2832 / (COLOR.g > 0.4 ? 6.0 : 10.0); if (COLOR.g < 0.6) al *= mix(0.10, 1.0, smoothstep(0.0016, 0.0030, ra));
			if (COLOR.g > 0.4) { float rg = (rr - 0.142) / 0.0165, k_ = floor(rg); vec2 c_ = vec2((fract(a_ * 30.0 + k_ * 0.34) - 0.5) * rr * 0.20944, (fract(rg) - 0.5) * 0.0165); if (k_ >= 0.0 && k_ < 5.0) { al *= mix(0.05, 1.0, smoothstep(0.0036, 0.0048, length(c_))); me *= smoothstep(0.0030, 0.0040, length(c_)); } } } }
	else if (m == 13) { al = fre == 0 ? vec3(0.115, 0.115, 0.118) : clin(accent); ro = fre == 0 ? 0.55 : 0.35; cc = fre == 0 ? 0.0 : 0.7; }
	else if (m == 14) { float r = UV.y; al = vec3(0.013) * (0.85 + 0.35 * n2); ro = 0.86; sp = 0.22; float z = abs(lp.x); float side = smoothstep(0.55, 0.8, abs(ln.x)); float a = atan(lp.y, lp.z); if (side < 0.5) { float gr = max(smoothstep(0.045, 0.02, abs(fract(z * 22.0) - 0.5) * 0.5), smoothstep(0.44, 0.48, abs(fract(a * 14.0 + z * 6.0) - 0.5)) * 0.7); if (gomme > 1.5) gr = max(smoothstep(0.045, 0.02, abs(fract(z * 22.0) - 0.5) * 0.5) * step(z, gomme > 2.5 ? 0.045 : 0.2), gomme > 2.5 ? 0.0 : smoothstep(0.47, 0.49, abs(fract(a * 5.0 + z * 9.0) - 0.5)) * 0.7); al *= 1.0 - gr * 0.75 * (1.0 - smoothstep(0.003, 0.012, px)); ro = mix(ro, 0.62, step(1.5, gomme)); } al = mix(al, vec3(0.12, 0.10, 0.08), sale * 0.5); dirt = 0.6; if (COLOR.g > 0.1) { al = COLOR.g < 0.4 ? vec3(0.62) : (COLOR.g < 0.7 ? vec3(0.78, 0.50, 0.03) : vec3(0.62, 0.020, 0.018)); ro = 0.55; sp = 0.4; } } // liseré du flanc : blanc, jaune, rouge
	else if (m == 15) { vec2 q = clamp(UV, vec2(0.004), vec2(0.996)); float k = float(plaque); q = COLOR.g > 0.5 ? (q + vec2(mod(k, 8.0), floor(k / 8.0))) * vec2(0.125, 0.1875) + vec2(0.0, 0.5) : (q + vec2(mod(k, 4.0), floor(k / 4.0))) * vec2(0.25, 0.125); al = clin4(texture(plaques, q)).rgb * 0.82; if (plaque_on > 0) { vec2 u = clamp(UV, vec2(0.006), vec2(0.994)); float w = deco_d.x + 0.2; vec2 o = vec2(deco_d.z + 0.2, 2.0 * (deco_d.y + 0.1)); al = dlin(texture(deco, (o + (COLOR.g > 0.5 ? vec2(u.x * w * 0.5, w * 0.25 + 0.02 + u.y * w * 0.375) : u * vec2(w, w * 0.25))) * deco_k).rgb) * 0.82; } ro = 0.40; em = al * (0.04 + 0.30 * max(feux, on * 0.5)) * mix(0.25, 1.0, night); }
	else if (m == 16) { vec2 q = abs(ln.y) > 0.75 ? lp.xz : (abs(ln.z) > 0.45 ? lp.xy : lp.zy); q *= 46.0; q.x += step(1.0, mod(q.y, 2.0)) * 0.5; vec2 f = abs(fract(q) - 0.5); float h = smoothstep(0.30, 0.42, max(f.x, f.y)); h = mix(h, 0.45, smoothstep(0.004, 0.018, px)); al = mix(vec3(0.0015), vec3(0.030, 0.030, 0.033), h); ro = mix(0.95, 0.32, h); sp = mix(0.05, 0.5, h); }
	else if (m == 17) { float g = texture(w_noise, vec2(lp.x * 5.0 + texture(w_noise, lp.zx * 0.4).r * 1.6, lp.z * 0.35)).g; al = mix(vec3(0.16, 0.062, 0.022), vec3(0.36, 0.17, 0.07), g) * (1.0 - 0.75 * smoothstep(0.46, 0.49, abs(fract(lp.x * 11.0) - 0.5))); ro = 0.34; cc = 0.9; cr = 0.06; }
	else if (m == 19) { al = vec3(0.6); em = (COLOR.b > 0.15 && COLOR.b < 0.45 ? vec3(1.0, 0.42, 0.06) : clin(neon)) * (1.5 + on * 1.4) * (dedans > 0.5 ? mix(1.0, 0.16, night) : 1.0) * (gyro > 0.0 ? 3.5 * step(0.5, fract(wtime * 2.3 + (lp.x > 0.0 ? 0.5 : 0.0))) * step(0.4, fract(wtime * 11.0)) + 0.1 : 1.0); dirt = 0.2; if (abs(lp.z) > demi * 0.55) { vec2 c_ = lp.z < 0.0 ? casse.xy : casse.zw; float ca = lp.x < 0.0 ? c_.x : c_.y; em *= 1.0 - ca; al *= 1.0 - 0.8 * ca; } }
	else if (m == 20) { vec2 q = (abs(ln.y) > 0.6 ? lp.xz : (abs(ln.x) > 0.6 ? lp.zy : lp.xy)) * 90.0; float c = mod(floor(q.x) + floor(q.y), 2.0); vec2 f = fract(q) - 0.5; float w = 1.0 - smoothstep(0.002, 0.008, px); al = vec3(0.020, 0.021, 0.023) * (1.0 + (c - 0.5) * 0.9 * w); n = normalize(n + (c > 0.5 ? vec3(f.x, 0.0, 0.0) : vec3(0.0, f.y, 0.0)) * 0.35 * w); ro = 0.36; cc = 1.0; cr = 0.03; al = mix(al, st.rgb, st.a); }
	else if (m == 21) { al = vec3(0.16, 0.13, 0.12) * (0.7 + 0.6 * n2); me = 0.85; ro = 0.45; float ch = max(chaud, rouge); em = vec3(1.0, 0.16 + 0.14 * ch, 0.03) * ch * ch * mix(2.2, 5.0, rouge); }
	else if (m == 22) { al = vec3(0.03); ro = 0.9; em = mix(vec3(0.02, 0.05, 0.10), vec3(0.55, 0.75, 1.0), clamp(chaud, 0.0, 1.0)) * chaud * 9.0; }
	else if (m == 24) { al = vec3(0.022, 0.022, 0.024); { vec2 g = abs(ln.y) > 0.6 ? lp.xz : (abs(ln.x) > 0.6 ? lp.zy : lp.xy); n = normalize(n + vec3(texture(w_noise, g * 39.0).rg - 0.5, 0.0) * 0.30 * (1.0 - smoothstep(0.0008, 0.003, px))); } ro = 0.58; sp = 0.45; }
	else if (m == 26) { al = vec3(0.004); ro = 0.16; sp = 0.35; cc = 0.35; dirt = 0.0; em = cadr(UV, max(COLOR.g * 4.0, 0.2), MODEL_MATRIX[3].xz, normalize(-MODEL_MATRIX[2].xz + 1e-5)) * mix(0.50, 0.13, night) * (1.0 + 0.9 * smoothstep(0.1, 0.5, sun_dir.y) * (1.0 - night)) * (UV.x > 17.9 || UV.x > 3.9 && UV.x < 9.1 ? mix(3.2, 4.2, night) : 1.0); }
	else if (m == 27) { float s = fract(UV.y / 0.0056); if (UV.y > 0.0 && UV.x <= 1.001 && s < 0.22 && dedans > 0.5 && COLOR.b < 0.1 && COLOR.r > 0.999) discard; al = mix(clin(accent), vec3(0.55, 0.50, 0.42), 0.35) * 1.15; ro = 0.62; n = normalize(n + vec3((UV.x - 0.5) * 0.9, 0.0, 0.0)); dirt = 0.0; }
	else if (m == 28) { al = vec3(0.0); ro = 0.04; sp = 0.4; dirt = 0.0; vec3 rf = reflect(-V, n), wr = (INV_VIEW_MATRIX * vec4(rf, 0.0)).xyz; vec3 ar = normalize((MODEL_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz), dr = normalize((MODEL_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz); { float ra = dot(wr, ar), rb = wr.y; wr += ar * (ra * -0.13 - rb * 0.49) + vec3(0.0, ra * 0.49 - rb * 0.13, 0.0); float rl = dot(wr, dr); wr += dr * ((rl - sign(lp.x) * 0.40) * 2.4 - rl) + vec3(0.0, wr.y * 1.2, 0.0); } // glace bombée, réglée vers l'arrière
		vec3 ci = mix(sky_h.rgb, sky_z.rgb, pow(max(wr.y, 0.0), 0.5));
		if (wr.y < 0.0) { // rétroviseur simple : la route qui s'éloigne
			float q = 1.1 / max(-wr.y, 0.012), gx = dot(wr, dr) * q + 1.7, gz = dot(wr, ar) * q; vec3 rc = mix(sky_h.rgb * 0.27, sky_h.rgb * vec3(0.27, 0.30, 0.18), smoothstep(4.6, 5.0, abs(gx)));
			rc = mix(rc, sky_h.rgb * 0.8, clamp(step(abs(gx), 0.08) * step(0.6, fract((dot(cam_pos, ar) + gz) / 9.0)) + step(abs(abs(gx) - 4.3), 0.07), 0.0, 1.0) * exp(-q * 0.03)); ci = mix(rc, sky_h.rgb, 1.0 - exp(-q * 0.008)); } em = mix(ci, texture(retro, UV).rgb, retro_on) * 0.86; }
	else if (m == 29) { float f = texture(w_noise, UV * 23.0).r, f2 = texture(w_noise, UV * 3.1).g; al = vec3(0.020, 0.020, 0.022) * (0.55 + 0.9 * f) * (0.8 + 0.4 * f2) + vec3(0.030) * pow(1.0 - nv, 2.5); ro = 0.97; sp = 0.12; dirt = 0.0; n = normalize(n + vec3(texture(w_noise, UV * 61.0).rg - 0.5, 0.0) * 0.35); }
	else if (m == 30) { float g = texture(w_noise, UV * 55.0).r, g2 = texture(w_noise, UV * 14.0).g, g3 = texture(w_noise, UV * 4.5).r; al = clin(gant) * (0.62 + 0.45 * g2 + 0.35 * g3) * mix(0.80, 1.08, smoothstep(0.35, 0.6, g)); n = normalize(n + vec3(texture(w_noise, UV * 55.0).rg - 0.5, 0.0) * 0.55 + vec3(texture(w_noise, UV * 11.0).rg - 0.5, 0.0) * 0.45); ro = 0.50 + 0.16 * g; sp = 0.42; dirt = 0.0; }
	else if (m == 31) { float t = texture(w_noise, UV * 90.0).r, f = texture(w_noise, UV * 9.0).g; vec2 w = fract(UV * 520.0) - 0.5; al = mix(clin(manche), vec3(0.020, 0.021, 0.023), step(0.5, COLOR.g)) * (0.75 + 0.35 * t + 0.2 * f); n = normalize(n + vec3(texture(w_noise, UV * 7.0).rg - 0.5, 0.0) * 0.4 + vec3(w.x, w.y, 0.0) * 0.18 * (1.0 - smoothstep(0.0005, 0.0015, px))); ro = mix(0.66, 0.95, step(0.5, COLOR.g)); sp = 0.3; dirt = 0.0; }
	else if (m == 25) { al = vec3(0.75, 0.78, 0.8); ro = 0.05; cc = 1.0; }
	if (dedans > 0.5) { float hq_ = smoothstep(0.25, 1.05, lp.y); ao *= mix(0.42, 0.92, hq_ * clamp(ln.y * 0.5 + 0.62, 0.0, 1.0)); float pf = m == 18 ? 1.0 : 0.0; em += al * (1.0 - me * 0.6) * (mix(sky_amb.rgb, vec3(dot(sky_amb.rgb, vec3(0.33))) * vec3(1.06, 1.0, 0.92), 0.75 * pf) * (0.85 + 0.10 * pf * clamp(0.62 - 0.38 * ln.z - 0.15 * ln.y, 0.12, 1.0)) + vec3(0.020, 0.022, 0.028) + vec3(0.050, 0.043, 0.036) * max(phares, 0.0) * night) * mix(0.70, 1.0, hq_); } // lumière diffuse qui remplit l'habitacle à contre-jour
	if (cligno.x + cligno.y > 0.0 && m == 9) em += vec3(1.0, 0.36, 0.02) * (lp.x < 0.0 ? cligno.x : cligno.y) * 8.0;
	if (dedans < 0.5 && recul + cligno.x + cligno.y > 0.0) { // clignotants et feux de recul logés dans les feux existants
		float ax = abs(lp.x), cl = lp.x < 0.0 ? cligno.x : cligno.y;
		if (m == 8 && lp.z > 0.0 && lampes.y > 0.0) { float t = (ax - lampes.x) / max(lampes.y - lampes.x, 0.01), sain = 1.0 - (lp.x < 0.0 ? casse.z : casse.w);
			em = mix(em, vec3(1.0, 0.95, 0.88) * 7.0, step(0.26, t) * step(t, 0.50) * recul * sain); if (ambre.y < 0.5) em = mix(em, vec3(1.0, 0.30, 0.015) * 8.0, step(0.68, t) * step(t, 1.05) * cl * sain); }
		if (m == 7 && lp.z < 0.0 && lp.y < 1.4 && ambre.x < 0.5 && lampes.w > 0.3) { float t = (ax - lampes.z) / max(lampes.w - lampes.z, 0.01); em = mix(em, vec3(1.0, 0.30, 0.015) * 8.0, step(0.62, t) * step(t, 1.05) * cl * (1.0 - (lp.x < 0.0 ? casse.x : casse.y))); } }
	if (m == 23 && fp > 0.5) em += al * vec3(1.0, 0.80, 0.55) * 0.16 * on * night; // fond des manomètres, la nuit
	float ds = dirt * sale; if (ds > 0.0) { float low = smoothstep(0.75 + 0.65 * sale, 0.15, lp.y) * 0.80 + 0.12 + 0.16 * sale, k = clamp(ds * low * (0.5 + 1.2 * n1) * (0.6 + 0.8 * n2), 0.0, 0.92); al = mix(al, sale_c * (0.8 + 0.4 * n2), k); ro = mix(ro, 0.9, k); cc *= 1.0 - k; me *= 1.0 - k; }
	if (wet > 0.02 && m != 10 && m != 11 && m < 26 && dedans < 0.5) { vec3 wn_ = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); vec2 q = abs(wn_.y) > 0.55 ? lp.xz : vec2(lp.z + lp.x, lp.y * 0.55 + (wn_.y < 0.5 ? wtime * 0.05 : 0.0)); vec2 g = q * 62.0, id = floor(g); vec3 r = h33(vec3(id, 7.0)); vec2 d = fract(g) - 0.5 - (r.xy - 0.5) * 0.6; float R = 0.10 + 0.26 * r.z, b = smoothstep(R, R * 0.5, length(d)) * step(0.35, r.z) * wet * (1.0 - smoothstep(0.004, 0.02, px)); n = normalize(n + (VIEW_MATRIX * vec4(normalize(vec3(d.x, 0.25, d.y)), 0.0)).xyz * b * 0.9); ro = mix(ro, 0.06, max(b, wet * 0.35)); cc = max(cc, wet * 0.8); al *= 1.0 - 0.18 * wet * (1.0 - cc * 0.5); }
	if (foyer.w > 0.01 && m != 26) { // peinture cloquée, suie, braises au bord
		vec3 d_ = (lp - foyer.xyz) * vec3(0.75, 0.8, 0.9); float t_ = texture(w_noise, lp.xz * 0.9 + lp.y * 0.6).r * 0.6 + texture(w_noise, lp.zx * 3.7 + lp.yy * 2.0).g * 0.4, R_ = 0.35 + 1.55 * foyer.w, b_ = smoothstep(R_, R_ - 0.65, length(d_) + (t_ - 0.5) * 1.1) * min(foyer.w * 5.0, 1.0);
		al = mix(al, mix(vec3(0.007), vec3(0.060, 0.056, 0.054), smoothstep(0.52, 0.8, t_)), smoothstep(0.0, 0.7, b_)); ro = mix(ro, 0.93, b_); cc *= 1.0 - b_; me *= 1.0 - 0.8 * b_; em *= 1.0 - b_; }
	vec3 wn2 = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz); em += al * (1.0 - me * 0.6) * lamp_light(wp, wn2.y) * ao;
	ALBEDO = cecr(al); ROUGHNESS = max(ro, 0.05); METALLIC = me; SPECULAR = sp; NORMAL = n; AO = ao; ao_l = AO; AO_LIGHT_AFFECT = 0.25; CLEARCOAT = cc; vern_ = cc; CLEARCOAT_ROUGHNESS = max(cr, 0.045); EMISSION = cecr(em);
}
#define VERNIS
#include "res://shaders/lumiere.gdshaderinc"
