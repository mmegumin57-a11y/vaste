// Mini-carte en relief : palette commune, de jour et de nuit. Les couleurs s'écrivent comme à l'écran ; sor() les convertit pour le rendu en cours.
vec3 sor(vec3 c) {
#ifdef HQ
	return pow(max(c, vec3(0.0)), vec3(2.2));
#else
	return c;
#endif
}
uniform float nuit = 0.0; // 0 jour, 1 nuit
uniform float recul = 600.0; // distance de la caméra au centre de la carte
uniform float brume = 1.0;
vec3 ciel() { return mix(vec3(0.81, 0.89, 0.93), vec3(0.135, 0.170, 0.310), nuit); }
vec3 loin(vec3 c, float z) { return mix(c, ciel(), brume * smoothstep(recul * 1.5, recul * 3.6, z)); }
