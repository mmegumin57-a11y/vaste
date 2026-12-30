// Couleurs d'un passant tirées de sa graine : haut, pantalon, peau, cheveux. Demande h1().
void teintes_gens(float g, out vec3 haut, out vec3 pant, out vec3 peau, out vec3 chev) {
	vec3 H[14] = vec3[14](vec3(0.60, 0.60, 0.58), vec3(0.012, 0.012, 0.014), vec3(0.30, 0.31, 0.32), vec3(0.036, 0.038, 0.042), vec3(0.017, 0.027, 0.066), vec3(0.26, 0.37, 0.52), vec3(0.13, 0.016, 0.024), vec3(0.075, 0.082, 0.040), vec3(0.42, 0.34, 0.24), vec3(0.36, 0.20, 0.045), vec3(0.020, 0.058, 0.036), vec3(0.24, 0.072, 0.032), vec3(0.50, 0.32, 0.30), vec3(0.024, 0.10, 0.115));
	vec3 P[7] = vec3[7](vec3(0.045, 0.074, 0.135), vec3(0.018, 0.028, 0.054), vec3(0.013), vec3(0.28, 0.22, 0.14), vec3(0.10, 0.10, 0.105), vec3(0.052, 0.052, 0.032), vec3(0.030, 0.050, 0.095));
	vec3 S[5] = vec3[5](vec3(0.56, 0.36, 0.265), vec3(0.44, 0.255, 0.17), vec3(0.34, 0.19, 0.115), vec3(0.185, 0.095, 0.056), vec3(0.080, 0.040, 0.026));
	vec3 C[6] = vec3[6](vec3(0.012, 0.010, 0.009), vec3(0.034, 0.018, 0.010), vec3(0.080, 0.042, 0.020), vec3(0.32, 0.21, 0.10), vec3(0.28, 0.27, 0.26), vec3(0.14, 0.045, 0.018));
	int sk = int(h1(g * 3.7 + 0.3) * 4.999); haut = H[int(h1(g * 7.1 + 0.1) * 13.999)] * (0.85 + 0.3 * h1(g * 2.9)); pant = P[int(h1(g * 5.3 + 0.7) * 6.999)]; peau = S[sk]; chev = C[sk > 2 ? int(h1(g * 9.1) * 1.999) : int(h1(g * 9.1) * 5.999)];
}
// Tenues des intérieurs : 1 croupier, 2 garde, 3 barman, 4 soirée, 5 blouse, 6 cuisinier, 7 danse, 8 à 12 football
void tenue(int k, float g, inout vec3 haut, inout vec3 pant) {
	vec3 S[8] = vec3[8](vec3(0.010), vec3(0.012, 0.018, 0.045), vec3(0.16, 0.010, 0.022), vec3(0.62, 0.60, 0.56), vec3(0.010, 0.060, 0.045), vec3(0.42, 0.30, 0.16), vec3(0.070, 0.020, 0.085), vec3(0.030, 0.032, 0.036));
	if (k == 1) { haut = vec3(0.14, 0.008, 0.016); pant = vec3(0.010); } else if (k == 2) { haut = vec3(0.011, 0.011, 0.013); pant = vec3(0.010); } else if (k == 3) { haut = vec3(0.66, 0.65, 0.62); pant = vec3(0.012); }
	else if (k == 4) { haut = S[int(h1(g * 7.3 + 0.2) * 7.999)]; pant = h1(g * 4.1) > 0.75 ? haut * 0.8 : S[int(h1(g * 2.7) * 1.999)]; } else if (k == 5) { haut = vec3(0.64, 0.68, 0.70); pant = vec3(0.60, 0.63, 0.66); } else if (k == 6) { haut = vec3(0.70); pant = vec3(0.030, 0.034, 0.042); } else if (k == 7) { haut = h1(g * 3.3) > 0.5 ? vec3(0.55, 0.34, 0.08) : vec3(0.42, 0.012, 0.035); pant = haut * 0.7; }
	else if (k == 8) { haut = vec3(0.030, 0.42, 0.72); pant = vec3(0.70); } else if (k == 9) { haut = vec3(0.72, 0.045, 0.24); pant = vec3(0.022, 0.026, 0.075); } else if (k == 10) { haut = vec3(0.70, 0.60, 0.05); pant = vec3(0.012); } else if (k == 11) { haut = vec3(0.06, 0.46, 0.12); pant = haut; } else if (k == 12) { haut = vec3(0.78, 0.28, 0.03); pant = haut; } // stade : deux équipes, arbitres, gardiens
}
