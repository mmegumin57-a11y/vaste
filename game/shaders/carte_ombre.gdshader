shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
stencil_mode read, write, compare_not_equal, 1; // chaque point n'est assombri qu'une fois
// Ombre des immeubles posée au sol : la même forme, couchée.
uniform float haut = 0.34; uniform float force = 0.36;
void vertex() { float h = min(VERTEX.y, 150.0) * haut * 0.8; VERTEX = vec3(VERTEX.x + h * 0.62, 0.0, VERTEX.z + h * 0.48); }
void fragment() { ALBEDO = vec3(0.01, 0.02, 0.04); ALPHA = force; }
