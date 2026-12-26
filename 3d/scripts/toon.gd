# マテリアルとメッシュを作る小道具
class_name Toon
extends RefCounted

static var _toon: Shader = preload("res://shaders/toon.gdshader")
static var _outline: Shader = preload("res://shaders/outline.gdshader")
static var _add: Shader = preload("res://shaders/additive.gdshader")
static var _cache := {}

# 岩・石材：手描きテクスチャを貼ったトゥーン材質（共通）
static var _rock_painted: ShaderMaterial
static func rock_mat() -> ShaderMaterial:
	if _rock_painted == null:
		_rock_painted = mat(Color(0.7, 0.67, 0.62), 0.01)
		_rock_painted.set_shader_parameter("paint_tex", load("res://assets/painted/rock.png"))
		_rock_painted.set_shader_parameter("paint", 1.0)
		_rock_painted.set_shader_parameter("paint_scale", 0.17)
		_rock_painted.set_shader_parameter("facet", 1.0)
		_rock_painted.set_shader_parameter("stone_gain", Vector3(0.80, 0.76, 0.66) if Look.is_pc() else Vector3(1.48, 1.52, 1.6))
		_rock_painted.set_shader_parameter("rim", 0.08)
		_rock_painted.set_shader_parameter("shade", Color(0.66, 0.54, 0.60))
	return _rock_painted

static func mat(c: Color, outline := 0.012, glow := 0.0, rim := 0.28) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _toon
	m.set_shader_parameter("albedo", c)
	# 影色：元の色を少し青紫に寄せて暗く
	var s := Color(c.r * 0.55 + 0.05, c.g * 0.5 + 0.05, c.b * 0.6 + 0.14)
	m.set_shader_parameter("shade", Color(s.r / max(c.r, 0.05), s.g / max(c.g, 0.05), s.b / max(c.b, 0.05)).clamp(Color(0.3, 0.3, 0.4), Color(1, 1, 1)))
	m.set_shader_parameter("glow", glow)
	m.set_shader_parameter("rim", rim)
	if outline > 0.0:
		var o := ShaderMaterial.new()
		o.shader = _outline
		o.set_shader_parameter("width", outline)
		o.set_shader_parameter("color", Color(c.r * 0.22, c.g * 0.16, c.b * 0.22 + 0.04))
		m.next_pass = o
	return m

static func add_mat(c: Color, shape := 0, alpha := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _add
	m.set_shader_parameter("color", c)
	m.set_shader_parameter("shape", shape)
	m.set_shader_parameter("alpha", alpha)
	return m

# 画風Cの平塗りエフェクト。shape は shaders/fx_graphic.gdshader
static func fx_mat(c: Color, shape := 1, alpha := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/fx_graphic.gdshader")
	m.set_shader_parameter("color", c)
	m.set_shader_parameter("shape", shape)
	m.set_shader_parameter("alpha", alpha)
	m.set_shader_parameter("seed", randf())
	return m

static func sphere(r: float, rings := 10, segs := 16) -> SphereMesh:
	var key := "s%.3f_%d_%d" % [r, rings, segs]
	if not _cache.has(key):
		var m := SphereMesh.new(); m.radius = r; m.height = r * 2.0; m.rings = rings; m.radial_segments = segs
		_cache[key] = m
	return _cache[key]

static func capsule(r: float, h: float) -> CapsuleMesh:
	var key := "c%.3f_%.3f" % [r, h]
	if not _cache.has(key):
		var m := CapsuleMesh.new(); m.radius = r; m.height = max(h, r * 2.0 + 0.001); m.rings = 4; m.radial_segments = 12
		_cache[key] = m
	return _cache[key]

static func cyl(top: float, bottom: float, h: float, segs := 14) -> CylinderMesh:
	var key := "y%.3f_%.3f_%.3f_%d" % [top, bottom, h, segs]
	if not _cache.has(key):
		var m := CylinderMesh.new(); m.top_radius = top; m.bottom_radius = bottom; m.height = h; m.radial_segments = segs; m.rings = 1
		_cache[key] = m
	return _cache[key]

static func box(s: Vector3) -> BoxMesh:
	var key := "b%s" % s
	if not _cache.has(key):
		var m := BoxMesh.new(); m.size = s
		_cache[key] = m
	return _cache[key]

static func part(parent: Node3D, mesh: Mesh, m: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi

static func pivot(parent: Node3D, pos: Vector3, nm := "") -> Node3D:
	var n := Node3D.new()
	n.position = pos
	if nm != "":
		n.name = nm
	parent.add_child(n)
	return n
