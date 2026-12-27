class_name Occlusion extends CompositorEffect
## Ombres de contact calculées depuis la profondeur seule (PC), en demi-résolution puis lissées sans déborder des contours. Évite la passe de normales du moteur.
const TETE := "#version 450
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(set = 0, binding = 1) uniform sampler2D prof;
layout(push_constant, std430) uniform P { vec2 taille; vec2 inv; float a; float b; float tour; float force; } p;
float dist(ivec2 q) { float d = texelFetch(prof, clamp(q, ivec2(0), ivec2(p.taille) - 1), 0).r; return p.b / max(d + p.a, 0.0000001); }
"
const CALCUL := TETE + "layout(rg16f, set = 0, binding = 0) uniform writeonly image2D sortie;
vec3 pos(ivec2 q) { float z = dist(q); vec2 n = (vec2(q) + 0.5) / p.taille * 2.0 - 1.0; return vec3(n * p.inv * z, z); }
void main() {
	ivec2 h = ivec2(gl_GlobalInvocationID.xy), q = h * 2; if (q.x >= int(p.taille.x) + 1 || q.y >= int(p.taille.y) + 1) return;
	vec3 c = pos(q); if (c.z > 240.0) { imageStore(sortie, h, vec4(1.0, min(c.z, 60000.0), 0.0, 0.0)); return; }
	vec3 r = pos(q + ivec2(1, 0)) - c, l = c - pos(q - ivec2(1, 0)), u = pos(q + ivec2(0, 1)) - c, w = c - pos(q - ivec2(0, 1));
	vec3 n = normalize(cross(abs(r.z) < abs(l.z) ? r : l, abs(u.z) < abs(w.z) ? u : w)); if (dot(n, c) > 0.0) n = -n;
	float ech = p.taille.y / (2.0 * abs(p.inv.y) * c.z), g = fract(52.9829189 * fract(dot(vec2(h) + 5.588238 * p.tour, vec2(0.06711056, 0.00583715)))), o = 0.0; float bi = 0.012 + 0.0018 * c.z;
	for (int i = 0; i < 12; i++) {
		float R = i % 2 == 0 ? 0.55 : 2.1, k = (float(i) + g) / 12.0, an = 6.2831853 * (float(i) * 0.38196601 + g), rp = clamp(R * ech * mix(0.12, 1.0, k), 2.0, 130.0);
		vec3 v = pos(q + ivec2(vec2(cos(an), sin(an)) * rp)) - c; float vv = dot(v, v), f = max(1.0 - vv / (R * R), 0.0); o += max(dot(v, n) - bi, 0.0) / (sqrt(vv) + 0.02) * f * (i % 2 == 0 ? 1.0 : 1.3);
	}
	float ao = clamp(1.0 - o * 0.33, 0.0, 1.0); ao *= ao; imageStore(sortie, h, vec4(mix(ao, 1.0, smoothstep(110.0, 240.0, c.z)), c.z, 0.0, 0.0));
}"
const POSE := TETE + "layout(rgba16f, set = 0, binding = 0) uniform image2D img;
layout(set = 0, binding = 2) uniform sampler2D ao;
void main() {
	ivec2 q = ivec2(gl_GlobalInvocationID.xy); if (q.x >= int(p.taille.x) || q.y >= int(p.taille.y)) return;
	float z = dist(q); if (z > 240.0) return; ivec2 h = (q - 3) / 2, m = textureSize(ao, 0) - 1; float s = 0.0, t = 0.0, k = 1.0 / (0.015 * z + 0.03);
	for (int y = 0; y < 4; y++) for (int x = 0; x < 4; x++) { vec2 e = texelFetch(ao, clamp(h + ivec2(x, y), ivec2(0), m), 0).rg; float w = exp(-abs(e.y - z) * k) + 0.0005; s += e.x * w; t += w; }
	float a = s / t; if (p.force > 5.0) { imageStore(img, q, vec4(vec3(a * 0.3), 1.0)); return; }
	vec4 co = imageLoad(img, q); float lum = dot(co.rgb, vec3(0.25, 0.60, 0.15)); imageStore(img, q, vec4(co.rgb * mix(1.0, a, p.force * mix(1.0, 0.5, smoothstep(0.15, 1.4, lum))), co.a));
}"
var rd: RenderingDevice; var sh: Array[RID] = []; var pipe: Array[RID] = []; var ech: RID; var tour := 0; var force := 0.78; var ok := true
func _init() -> void: effect_callback_type = EFFECT_CALLBACK_TYPE_POST_OPAQUE; access_resolved_depth = false
func _prep() -> void:
	rd = RenderingServer.get_rendering_device(); if rd == null: ok = false; return
	for c: String in [CALCUL, POSE]:
		var s := RDShaderSource.new(); s.language = RenderingDevice.SHADER_LANGUAGE_GLSL; s.source_compute = c; var b := rd.shader_compile_spirv_from_source(s)
		if b.compile_error_compute != "": push_error("occlusion : " + b.compile_error_compute); ok = false; return
		var r := rd.shader_create_from_spirv(b); sh.append(r); pipe.append(rd.compute_pipeline_create(r))
	var e := RDSamplerState.new(); e.min_filter = RenderingDevice.SAMPLER_FILTER_NEAREST; e.mag_filter = RenderingDevice.SAMPLER_FILTER_NEAREST; ech = rd.sampler_create(e)
func _u(b: int, t: RID, image := false) -> RDUniform:
	var u := RDUniform.new(); u.binding = b
	if image: u.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE; u.add_id(t)
	else: u.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE; u.add_id(ech); u.add_id(t)
	return u
func _render_callback(_t: int, d: RenderData) -> void:
	if not ok: return
	if rd == null: _prep()
	if not ok: return
	var t := d.get_render_scene_buffers() as RenderSceneBuffersRD; if t == null: return
	var z := t.get_internal_size(); if z.x < 16 or z.y < 16: return
	var P := d.get_render_scene_data().get_cam_projection(); tour = (tour + 1) % 32; var h := Vector2i((z.x + 1) / 2, (z.y + 1) / 2)
	var ao := t.create_texture("vaste", "ao", RenderingDevice.DATA_FORMAT_R16G16_SFLOAT, RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT, RenderingDevice.TEXTURE_SAMPLES_1, h, 1, 1, true, false)
	var pc := PackedFloat32Array([z.x, z.y, 1.0 / P.x.x, 1.0 / P.y.y, P.z.z, P.w.z, tour, force]).to_byte_array(); var pr := t.get_depth_layer(0)
	for i in 2:
		var U: Array[RDUniform] = [_u(0, ao, true), _u(1, pr)]
		if i == 1: U = [_u(0, t.get_color_layer(0), true), _u(1, pr), _u(2, ao)]
		var g := h if i == 0 else z; var cl := rd.compute_list_begin(); rd.compute_list_bind_compute_pipeline(cl, pipe[i]); rd.compute_list_bind_uniform_set(cl, UniformSetCacheRD.get_cache(sh[i], 0, U), 0); rd.compute_list_set_push_constant(cl, pc, pc.size()); rd.compute_list_dispatch(cl, (g.x + 7) / 8, (g.y + 7) / 8, 1); rd.compute_list_end()
func _notification(w: int) -> void:
	if w == NOTIFICATION_PREDELETE and rd:
		for r: RID in sh + [ech]: if r.is_valid(): rd.free_rid(r)
