class_name Purge extends CompositorEffect
## Répare les pixels au calcul impossible (NaN, infini) avant l'anticrénelage et le halo (PC) : sans cela, un seul pixel devient un éclair blanc.
const CODE := "#version 450
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(rgba16f, set = 0, binding = 0) uniform image2D img;
layout(set = 0, binding = 1, std430) buffer B { uint n; uint x; uint y; uint r; } b;
layout(push_constant, std430) uniform P { ivec2 taille; int vu; int r; } p;
bool faux(vec3 c) { return any(isnan(c)) || any(isinf(c)); }
void main() {
	ivec2 q = ivec2(gl_GlobalInvocationID.xy); if (q.x >= p.taille.x || q.y >= p.taille.y) return;
	vec4 c = imageLoad(img, q); if (!faux(c.rgb) && c.a == c.a) return;
	vec3 s = vec3(0.0); float t = 0.0;
	for (int y = -2; y <= 2; y++) for (int x = -2; x <= 2; x++) { vec3 v = imageLoad(img, clamp(q + ivec2(x, y), ivec2(0), p.taille - 1)).rgb; if (!faux(v)) { s += min(v, vec3(64.0)); t += 1.0; } }
	imageStore(img, q, vec4(t > 0.0 ? s / t : vec3(0.0), 1.0)); atomicAdd(b.n, 1u); b.x = uint(q.x); b.y = uint(q.y);
}"
static var compte := {} # essais : nombre de pixels réparés par étape (--purge)
var rd: RenderingDevice; var sh: RID; var pipe: RID; var buf: RID; var ok := true; var suivi := false; var nom := "transparent"
func _init(opaque := false) -> void: effect_callback_type = EFFECT_CALLBACK_TYPE_POST_OPAQUE if opaque else EFFECT_CALLBACK_TYPE_POST_TRANSPARENT; nom = "opaque" if opaque else "transparent"; suivi = "--purge" in OS.get_cmdline_user_args()
func _prep() -> void:
	rd = RenderingServer.get_rendering_device(); if rd == null: ok = false; return
	var s := RDShaderSource.new(); s.language = RenderingDevice.SHADER_LANGUAGE_GLSL; s.source_compute = CODE; var b := rd.shader_compile_spirv_from_source(s)
	if b.compile_error_compute != "": push_error("purge : " + b.compile_error_compute); ok = false; return
	sh = rd.shader_create_from_spirv(b); pipe = rd.compute_pipeline_create(sh); var z := PackedByteArray(); z.resize(16); buf = rd.storage_buffer_create(16, z)
func _render_callback(_t: int, d: RenderData) -> void:
	if not ok: return
	if rd == null: _prep()
	if not ok: return
	var t := d.get_render_scene_buffers() as RenderSceneBuffersRD; if t == null: return
	var z := t.get_internal_size(); if z.x < 16 or z.y < 16: return
	var u := RDUniform.new(); u.binding = 0; u.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE; u.add_id(t.get_color_layer(0)); var w := RDUniform.new(); w.binding = 1; w.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER; w.add_id(buf); var U: Array[RDUniform] = [u, w]
	var pc := PackedInt32Array([z.x, z.y, 0, 0]).to_byte_array(); var cl := rd.compute_list_begin(); rd.compute_list_bind_compute_pipeline(cl, pipe); rd.compute_list_bind_uniform_set(cl, UniformSetCacheRD.get_cache(sh, 0, U), 0); rd.compute_list_set_push_constant(cl, pc, pc.size()); rd.compute_list_dispatch(cl, (z.x + 7) / 8, (z.y + 7) / 8, 1); rd.compute_list_end()
	if suivi: rd.buffer_get_data_async(buf, _lu.bind(z))
func _lu(o: PackedByteArray, z: Vector2i) -> void:
	var n := o.decode_u32(0); if n != int(compte.get(nom, 0)): print("PURGE %s : %d pixels, dernier (%.4f, %.4f)" % [nom, n, float(o.decode_u32(4)) / z.x, float(o.decode_u32(8)) / z.y]); compte[nom] = n
func _notification(w: int) -> void:
	if w == NOTIFICATION_PREDELETE and rd:
		for r: RID in [pipe, sh, buf]: if r.is_valid(): rd.free_rid(r)
