// Tôle froissée et pièces détachables, partagées par la carrosserie et les vitres. Les mêmes calculs sont dans modele.gd (enfonce), pour les roues.
uniform vec4 bosses[10]; // point du choc + rayon
uniform vec4 creux[10]; // direction de poussée + enfoncement, en mètres
uniform int nbosses = 0;
uniform float demi = 2.2; // demi-longueur de la voiture : l'habitacle résiste mieux que l'avant et l'arrière
uniform int ouvert = 0; // pièces dessinées à part : 1 capot, 2 pare-chocs avant, 4 pare-chocs arrière, 8 porte gauche, 16 porte droite
uniform int garde = 0; // ne dessine que cette pièce
uniform vec2 z_po[18]; uniform int z_npo = 0; uniform vec4 z_pi; // portières : contour vu de côté (z, y), limite intérieure (épaisseur, ceinture, pente au-dessus), limite extérieure ; épaisseur négative : verrière, entière si z vaut 1
uniform vec3 z_cp[4]; uniform vec2 z_cy; uniform vec3 z_cb; uniform vec2 z_av; uniform vec2 z_ar;
vec3 enfonce(vec3 p, inout float k_) { // le métal se tasse dans la direction du choc et plisse en accordéon ; ne dépend que de la position : aucune fente entre les tôles
	vec3 o = p; float cel = 1.0 - 0.25 * smoothstep(0.62, 0.30, abs(o.z) / demi);
	for (int i = 0; i < nbosses; i++) {
		vec3 a = creux[i].xyz, d = p - bosses[i].xyz; float f = creux[i].w * cel, h = dot(d, a); vec3 l = d - a * h; float s = dot(l, l) / (bosses[i].w * bosses[i].w); if (s >= 1.0) continue;
		float g = (1.0 - s) * (1.0 - s) * (1.0 + 2.0 * s), L = 0.30 + f * 2.4, u = clamp(1.0 - h / L, 0.0, 1.4), uu = clamp(u, 0.0, 1.0); vec3 q = o + bosses[i].zxy * 3.0;
		vec3 b = vec3(o.x, (o.y - 0.40) * 1.4, 0.0) * 1.1; b -= a * dot(a, b);
		p += a * f * g * u * (1.0 + 0.13 * sin(q.x * 9.0 + 1.3 * sin(q.y * 7.0)) * sin(q.y * 8.0 + q.z * 5.0)) + b * f * g * uu * (1.0 - uu) * 4.0 * (0.07 + 0.11 * cos(h * 21.0 + 1.6 * sin(q.x * 5.0 + q.y * 3.0))) * (1.0 - 0.65 * smoothstep(0.75, 1.15, o.y));
		k_ = max(k_, g * uu * min(f * 6.0, 1.0));
	}
	return p;
}
int portiere(vec3 p) { // 8 : porte gauche, 16 : porte droite
	if (abs(p.x) < z_pi.x + max(p.y - z_pi.y, 0.0) * z_pi.z || abs(p.x) > z_pi.w) return 0;
	bool d = false; vec2 a = z_po[z_npo - 1];
	for (int i = 0; i < z_npo; i++) { vec2 b = z_po[i]; if ((a.y > p.y) != (b.y > p.y) && p.z < a.x + (b.x - a.x) * (p.y - a.y) / (b.y - a.y)) d = !d; a = b; }
	return d ? (p.x < 0.0 || (z_pi.x < 0.0 && z_pi.z > 0.5) ? 8 : 16) : 0;
}
int piece(vec3 p) { // à quelle pièce détachable appartient ce point de la carrosserie
	if (z_npo > 0 && ((ouvert | garde) & 24) != 0) { int q = portiere(p); if (q != 0) return q; }
	float x = abs(p.x), e = 0.007 * sin(p.x * 61.0) + 0.005 * sin(p.x * 143.0 + p.z * 90.0);
	if (p.z < z_av.x && p.y < z_av.y + e) return 2;
	if (p.z > z_ar.x && p.y < z_ar.y + e) return 4;
	if (p.y > z_cy.x + z_cy.y * p.z && (p.z - z_cb.x - z_cb.y * x * x) * z_cb.z < 0.0) { for (int i = 0; i < 4; i++) if (x * z_cp[i].x + p.z * z_cp[i].y > z_cp[i].z) return 0; return 1; }
	return 0;
}
bool cachee(vec3 p) { if (ouvert == 0 && garde == 0) return false; int q = piece(p); return garde > 0 ? q != garde : (q & ouvert) != 0; }
