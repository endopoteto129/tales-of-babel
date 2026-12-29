# 敵の3Dモデル。形は hand/art_src/models/foes/*.py が書き出した _foe.bin。骨と動きはマネキン(UAL)のものを使う
class_name FoeModel

static var _cache := {}
static var _mat: ShaderMaterial

static func has(k: String) -> bool:
	return FileAccess.file_exists("res://assets/foes/%s_foe.bin" % k)

static func material() -> ShaderMaterial:
	if _mat: return _mat
	_mat = ShaderMaterial.new(); _mat.shader = preload("res://shaders/foe_toon.gdshader")
	var o := ShaderMaterial.new(); o.shader = preload("res://shaders/foe_ink.gdshader")
	_mat.next_pass = o
	return _mat

# マネキンの体を隠し、同じ骨に鎧の形を付ける
static func wear(b: Body, k: String) -> MeshInstance3D:
	var d: Array = _load(k)
	var mi := MeshInstance3D.new()
	mi.mesh = d[0]
	var skin := Skin.new()
	for n: String in d[1]:
		var i := b.sk.find_bone(n)
		skin.add_named_bind(n, b.sk.get_bone_global_rest(i).affine_inverse())
	b.sk.add_child(mi)
	mi.skin = skin; mi.skeleton = NodePath("..")
	mi.material_override = material()
	mi.extra_cull_margin = 0.8
	b.mesh.visible = false
	b.mesh = mi
	return mi

static func _load(k: String) -> Array:
	if _cache.has(k): return _cache[k]
	var f := FileAccess.open("res://assets/foes/%s_foe.bin" % k, FileAccess.READ)
	var hl := f.get_32(); var raw := f.get_32()
	var h: Dictionary = JSON.parse_string(f.get_buffer(hl).get_string_from_utf8())
	var b := f.get_buffer(f.get_length() - f.get_position()).decompress(raw, FileAccess.COMPRESSION_DEFLATE)
	var nv := int(h.nv); var nf := int(h.nf); var o := 0
	var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v3(b.slice(o, o + nv * 12).to_float32_array()); o += nv * 12
	a[Mesh.ARRAY_NORMAL] = _v3(b.slice(o, o + nv * 12).to_float32_array()); o += nv * 12
	var c := b.slice(o, o + nv * 16).to_float32_array(); o += nv * 16
	var cols := PackedColorArray(); cols.resize(nv)
	for i in nv: cols[i] = Color(c[i * 4], c[i * 4 + 1], c[i * 4 + 2], c[i * 4 + 3])
	a[Mesh.ARRAY_COLOR] = cols
	var t := b.slice(o, o + nv * 8).to_float32_array(); o += nv * 8
	var uv := PackedVector2Array(); uv.resize(nv)
	for i in nv: uv[i] = Vector2(t[i * 2], t[i * 2 + 1])
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_BONES] = b.slice(o, o + nv * 16).to_int32_array(); o += nv * 16
	a[Mesh.ARRAY_WEIGHTS] = b.slice(o, o + nv * 16).to_float32_array(); o += nv * 16
	a[Mesh.ARRAY_INDEX] = b.slice(o, o + nf * 12).to_int32_array()
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_cache[k] = [am, h.bones]
	return _cache[k]

static func _v3(f: PackedFloat32Array) -> PackedVector3Array:
	var r := PackedVector3Array(); r.resize(f.size() / 3)
	for i in r.size(): r[i] = Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2])
	return r
