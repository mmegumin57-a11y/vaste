// Données partagées du monde : altitude, normales, bruit, ombre des nuages.
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
#define HQ
#endif
#include "res://shaders/couleur.gdshaderinc"
global uniform vec3 cam_pos;
global uniform vec3 sun_dir;
global uniform vec3 sun_col;
global uniform vec3 sky_amb;
global uniform float wtime;
global uniform vec4 wind;
global uniform float wet;
global uniform float night;
global uniform vec4 cloud;
global uniform float jit; // décalage du tramage quand l'anticrénelage temporel est actif
global uniform highp sampler2D w_height : filter_nearest, repeat_disable;
global uniform sampler2D w_normal : filter_linear_mipmap_anisotropic, repeat_disable;
global uniform sampler2D w_soil : filter_linear_mipmap, repeat_disable;
global uniform sampler2D w_road : filter_linear_mipmap, repeat_disable;
global uniform sampler2D w_noise : filter_linear_mipmap, repeat_enable;
global uniform sampler2D w_lamp : filter_linear_mipmap, repeat_disable; // éclairage nocturne posé au sol
global uniform sampler2D w_bio : filter_linear, repeat_disable; // neige, sable, feuilles mortes, ville
global uniform sampler2D w_sol : filter_linear, repeat_disable; // couleur du sol et des plantes selon la région (128 = inchangé) ; a : sable mêlé à l'herbe
global uniform sampler2D w_roc : filter_linear, repeat_disable; // couleur de la roche selon la région ; a : mousse
const float W_HALF = 6144.0;

float wh_px(ivec2 q, int n) { vec2 c = texelFetch(w_height, clamp(q, ivec2(0), ivec2(n - 1)), 0).rg; return (c.r * 255.0 + c.g * 65280.0) * (1600.0 / 65535.0) - 310.0; }
float wh(vec2 p) { int n = textureSize(w_height, 0).x; vec2 t = (p + W_HALF) * (float(n) / 12288.0), i = floor(t), f = t - i; ivec2 q = ivec2(i); return mix(mix(wh_px(q, n), wh_px(q + ivec2(1, 0), n), f.x), mix(wh_px(q + ivec2(0, 1), n), wh_px(q + ivec2(1, 1), n), f.x), f.y); }
vec2 w_uv(vec2 p, float n) { return (p + W_HALF) / 12288.0 + 0.5 / n; }
// À lire dans vertex() seulement : le téléphone n'accepte que 16 textures par pixel.
vec4 reg_sol(vec2 p) { return textureLod(w_sol, w_uv(p, 768.0), 0.0) * vec4(2.0, 2.0, 2.0, 1.0); }
#ifdef HQ
vec4 reg_roc(vec2 p) { return textureLod(w_roc, w_uv(p, 768.0), 0.0) * vec4(2.0, 2.0, 2.0, 1.0); }
#else
vec4 reg_roc(vec2 p) { return textureLod(w_roc, clamp(w_uv(p, 768.0), 0.001, 0.999) * vec2(1.0, 0.5), 0.0) * vec4(2.0, 2.0, 2.0, 1.0); } // la moitié basse porte les ombres des montagnes
#endif
// Dunes : part de sable dans l'herbe, en taches. n : bruit à 170, 57 et 14 m.
float dune(float a, vec3 n) { return a * smoothstep(0.42, 0.58, dot(n, vec3(0.52, 0.30, 0.18)) + (a - 0.5) * 0.12); }
float dusk() { return smoothstep(0.02, 0.34, night); } // allumage des lumières au crépuscule
global uniform vec4 salle_a; global uniform vec4 salle_b; // salle fermée la plus proche : axe (x, z, x, z), puis sol, hauteur, rayon, force (lampes.gd)
float dans_salle(vec3 p) { if (salle_b.w < 0.01) return 0.0; vec2 q = p.xz - salle_a.xy, b = salle_a.zw - salle_a.xy; float t = clamp(dot(q, b) / max(dot(b, b), 0.01), 0.0, 1.0); return salle_b.w * smoothstep(salle_b.z, salle_b.z - 0.8, length(q - b * t)) * step(salle_b.x - 1.5, p.y) * step(p.y, salle_b.x + salle_b.y); }
float val_rose(vec2 p) { return smoothstep(1.06, 0.92, length((p - vec2(-1250.0, -4440.0)) / vec2(1150.0, 640.0))); } // Val des Pétales : 1 dans la vallée
float lumieres(vec3 p) { return max(max(dusk(), smoothstep(-34.0, -100.0, p.y)), max(dans_salle(p), val_rose(p.xz) * 0.85)); } // au fond de la mer et dans les salles fermées, les lumières restent allumées le jour
vec3 stade_lum(vec3 p) { vec2 q = p.xz - vec2(1352.0, 2560.0); float r = length(q / vec2(124.0, 142.0)); if (r > 1.6 || p.y > 80.0 || p.y < 4.0) return vec3(0.0); vec3 c = mix(vec3(0.10, 0.62, 1.0), vec3(1.0, 0.22, 0.60), 0.5 + 0.5 * q.x / max(length(q), 1.0)); return vec3(0.90, 0.96, 1.0) * 0.30 * smoothstep(1.02, 0.88, r) + c * 0.13 * smoothstep(0.96, 1.04, r) * smoothstep(1.6, 1.15, r); } // projecteurs du Stade des Sept Étoiles, lueur des étoiles sur le parvis
vec3 lamp_light(vec3 p, float up) { float fe = lumieres(p); if (fe < 0.001) return vec3(0.0); vec4 l = texture(w_lamp, w_uv(p.xz, 3072.0)); float y = l.a * 1600.0 - 310.0; return l.rgb * l.rgb * 2.0 * fe * smoothstep(9.0, -2.0, p.y - y) * smoothstep(-24.0, -14.0, p.y - y) * (0.45 + 0.55 * clamp(up, 0.0, 1.0)) * 0.40 + stade_lum(p) * fe; }
vec3 w_nrm(vec2 p) { vec2 t = textureLod(w_normal, w_uv(p, 6144.0), 0.0).rg * 2.0 - 1.0; return vec3(t.x, sqrt(max(0.02, 1.0 - dot(t, t))), t.y); }
float cloud_cov(vec2 q) { float a = textureLod(w_noise, q * 0.0000361, 0.0).r, b = textureLod(w_noise, q * 0.000143 + 0.37, 0.0).g; return clamp(cloud.z + (a - 0.5) * 1.5 + (b - 0.5) * 0.85, 0.0, 1.0); }
float cloud_shadow(vec3 p) { vec2 q = p.xz + sun_dir.xz / max(sun_dir.y, 0.12) * (1900.0 - p.y) - cloud.xy; float c = cloud_cov(q) + (textureLod(w_noise, q * 0.00052, 0.0).r - 0.5) * 0.42; return 1.0 - cloud.w * smoothstep(0.42, 0.72, c); }
float caustique(vec2 p) { vec2 q = p / 26.0; float a = textureLod(w_noise, q + vec2(0.0042, 0.0027) * wtime, 2.6).r, b = textureLod(w_noise, q.yx * 1.17 - vec2(0.0036, 0.0048) * wtime, 2.6).g, v = 1.0 - clamp(abs(a - b) * 8.5, 0.0, 1.0); return v * v * v; } // réseau de lumière projeté par les vagues
float sous_lum(vec3 p, float up) { if (cam_pos.y > 0.3 || p.y > -0.05) return 1.0; vec2 q = p.xz - sun_dir.xz * 0.75 * p.y; float k = smoothstep(-0.05, -1.4, p.y) * smoothstep(-26.0, -7.0, p.y) * smoothstep(0.0, 0.25, sun_dir.y) * (0.35 + 0.65 * clamp(up, 0.0, 1.0)); float ca = caustique(q);
#ifdef HQ
	return mix(1.0, 0.66 + 2.3 * ca, k); }
#else
	return mix(1.0, 0.60 + 1.35 * ca, k); }
#endif
 // éclat des caustiques, seulement vu de sous la mer
float ign(vec2 px) { return fract(52.9829189 * fract(dot(px, vec2(0.06711056, 0.00583715)))); }
#ifdef HQ
#define NIVMIP(t, uv) max(0.0, textureQueryLod(t, uv).x)
#else
#define NIVMIP(t, uv) max(0.0, log2(max(length(dFdx(uv)), length(dFdy(uv))) * float(textureSize(t, 0).x)))
#endif
float leaf_cut(vec2 px, float mip) { // seuil de découpe : net de près, tramé de loin (lissé par l'anticrénelage temporel)
#ifdef HQ
	return mix(0.42, 0.06 + 0.88 * ign(px + jit), clamp(mip * 0.26 - 0.10, 0.0, 0.85));
#else
	return 0.40;
#endif
}
// Val des Pétales : 1 dans la vallée des cerisiers, 0 ailleurs

global uniform vec4 saison; // neige de l'hiver, roux de l'automne, fleurs du printemps (0 à 1), selon la région (meteo.gd)
// Saison à cet endroit : ni neige ni feuilles rousses sur le sable et la neige éternelle, ni au Val des Pétales, toujours en fleurs.
vec3 sais(vec2 p) { if (saison.x + saison.y + saison.z < 0.01) return vec3(0.0); vec4 b = textureLod(w_bio, (p + W_HALF) / 12288.0, 0.0); return saison.xyz * vec3(1.0 - b.g, (1.0 - b.g) * (1.0 - b.r), 1.0 - b.r) * (1.0 - val_rose(p)); }
vec4 bio_s(vec2 p, float k) { vec4 b = textureLod(w_bio, (p + W_HALF) / 12288.0, 0.0); float v = (1.0 - b.g) * (1.0 - val_rose(p)); b.b = max(b.b, saison.y * 0.6 * v * (1.0 - b.r)); b.r = max(b.r, saison.x * k * v); return b; }
vec3 roux(vec3 al, float r) { float l = dot(al, vec3(0.30, 0.59, 0.11)) * 2.3; return l * (r < 0.36 ? mix(vec3(1.25, 0.62, 0.10), vec3(1.35, 0.86, 0.16), r * 2.7) : r < 0.74 ? mix(vec3(1.15, 0.36, 0.07), vec3(1.30, 0.55, 0.10), (r - 0.36) * 2.6) : mix(vec3(0.95, 0.20, 0.07), vec3(0.85, 0.52, 0.18), (r - 0.74) * 3.8)); } // feuillage d'automne
vec3 fleurs(vec3 al, float r) { float l = clamp(dot(al, vec3(0.30, 0.59, 0.11)) * 4.2, 0.0, 1.0); return mix(mix(vec3(0.42, 0.230, 0.300), vec3(0.50, 0.320, 0.390), r), mix(vec3(0.84, 0.640, 0.710), vec3(0.90, 0.780, 0.830), r), l); } // fleurs de cerisier, claires au soleil et plus soutenues au cœur
