shader_type canvas_item;
// Verre dépoli : flou de l'image derrière, teinte du panneau, fin reflet en haut.
uniform sampler2D ecran : hint_screen_texture, filter_linear_mipmap, repeat_disable;
void fragment() { vec4 c = COLOR; vec2 px = SCREEN_PIXEL_SIZE * 9.0; vec3 b = textureLod(ecran, SCREEN_UV, 4.0).rgb * 0.36; for (int i = 0; i < 4; i++) { float a = float(i) * 1.5708 + 0.785; b += textureLod(ecran, SCREEN_UV + vec2(cos(a), sin(a)) * px, 4.0).rgb * 0.16; } float l = dot(b, vec3(0.299, 0.587, 0.114)); b = mix(vec3(l), b, 1.35); b = b / (1.0 + 0.35 * l); float t = clamp(c.a, 0.0, 1.0); float k = smoothstep(0.0, 0.10, t); COLOR = vec4(mix(b, c.rgb, t < 0.2 ? 0.35 : t), k); }
