shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, world_vertex_coords;
#include "res://shaders/world.gdshaderinc"
// Particules ambiantes repliées autour de la caméra. mode : 0 flocon, 1 pluie, 2 luciole, 3 braise, 4 feuille, 5 poussière
uniform vec3 boite = vec3(40.0, 24.0, 40.0);
uniform vec3 vit = vec3(1.0, -2.0, 0.5);
uniform vec3 vcam; // vitesse de la caméra
uniform float taille = 0.03;
uniform float trait_ = 0.0;
uniform float dens = 1.0;
uniform int mode = 0;
uniform vec4 col = vec4(1.0);
uniform vec3 ph_pos; uniform vec3 ph_dir = vec3(0.0, 0.0, -1.0); uniform float ph_e = 0.0; // phares du joueur : ils allument la pluie et la neige devant la voiture
varying vec4 vc; varying float gr;
void vertex() {
	vec3 s = INSTANCE_CUSTOM.xyz; gr = INSTANCE_CUSTOM.w; vec3 p = s * boite + vit * wtime * (0.75 + 0.5 * gr); float tu = mode == 1 ? 0.0 : mode == 2 ? 1.6 : 0.8; p += vec3(sin(wtime * (0.7 + gr) + s.x * 40.0), 0.5 * sin(wtime * (0.9 + s.y) + s.y * 50.0), cos(wtime * (0.6 + s.z) + s.z * 40.0)) * tu; vec3 ctr = cam_pos; if (mode == 1) ctr -= INV_VIEW_MATRIX[2].xyz * boite.x * 0.30; p = mod(p - ctr, boite) - boite * 0.5 + ctr; vec3 e = p - cam_pos, ec = p - ctr; float di = length(e); vec3 vd = e / max(di, 0.01), vr = vit - vcam; float l = length(vr); vec3 up = l > 0.1 ? vr / l : vec3(0.0, 1.0, 0.0); vec3 x = normalize(cross(vd, up) + 1e-5); if (trait_ <= 0.0 && l * 0.012 < taille) { up = normalize(cross(x, vd)); }
	float lo = max(taille, trait_ > 0.0 ? trait_ * l : l * 0.010), sz = taille * (0.6 + 0.8 * gr); if (mode == 4) { float a = wtime * (1.5 + 3.0 * gr) + gr * 30.0; x = normalize(vec3(cos(a), sin(a * 0.7), sin(a))); up = normalize(cross(x, vec3(0.3, 1.0, 0.2 * sin(a)))); lo = taille * 1.5; }
	float fin = 1.0; if (mode == 1) { float px = di * 1.3 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y); if (sz < px) { fin = sqrt(sz / px); sz = px; } } // une goutte lointaine garde au moins un pixel de large, sinon elle disparaît
	vec2 q = UV * 2.0 - 1.0; VERTEX = p + x * q.x * sz + up * q.y * lo; float bord = smoothstep(boite.x * 0.5, boite.x * 0.36, max(abs(ec.x), abs(ec.z))) * smoothstep(boite.y * 0.5, boite.y * 0.38, abs(ec.y)) * (mode == 1 ? smoothstep(0.35, 1.2, di) : smoothstep(0.7, 2.6, di)); // un flocon ou une braise collé à la caméra devenait une grosse boule lumineuse
	vec3 li = mode == 2 || mode == 3 ? vec3(1.0) : sky_amb * 1.15 + sun_col * 0.30; if (mode != 2 && mode != 3) li += lamp_light(p, 0.5) * (mode == 1 ? 3.2 : 0.7);
	if (mode < 2 && ph_e > 0.05) { vec3 h = p - ph_pos; float dh = length(h), co = dot(h, ph_dir) / max(dh, 0.01); li += vec3(1.0, 0.94, 0.84) * ph_e * smoothstep(0.86, 0.97, co) * smoothstep(1.0, 4.0, dh) * exp(-dh * 0.075); }
	vc = vec4(col.rgb * li, col.a * bord); if (mode == 1) vc.a *= fin * (1.0 + 1.6 * clamp(max(li.r, li.b) - 0.30, 0.0, 1.0)) * mix(1.0, smoothstep(2.0, 11.0, di), 0.85 * smoothstep(18.0, 50.0, l)); // une goutte éclairée se voit mieux, une goutte dans le noir reste discrète ; à grande vitesse, les gouttes proches s'effacent pour ne pas barrer la route
	 if (mode == 2) vc.a *= pow(max(sin(wtime * (0.8 + gr) + gr * 60.0), 0.0), 3.0); if (mode == 3) vc.rgb *= 0.6 + 0.8 * abs(sin(wtime * (4.0 + 5.0 * gr) + gr * 90.0)); if (fract(gr * 17.31) > dens || p.y < wh(p.xz) - 0.1 && mode != 1 || mode == 6 && p.y > -0.15 && wh(p.xz) < 0.0) VERTEX = vec3(0.0, -9000.0, 0.0);
}
void fragment() { vec2 q = UV * 2.0 - 1.0; float r = length(q), a; if (mode == 1) a = (1.0 - abs(q.x)) * smoothstep(1.0, 0.2, abs(q.y)); else if (mode == 4) a = step(abs(q.x), (1.0 - q.y * q.y) * 0.62); else a = smoothstep(1.0, mode == 0 ? 0.35 : 0.0, r); ALBEDO = cecr(vc.rgb * (mode == 4 ? 0.7 + 0.6 * gr : 1.0) * (mode == 2 || mode == 3 ? 3.5 : 1.0)); ALPHA = vc.a * a; }
