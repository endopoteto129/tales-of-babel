# 道にいる小鳥の群れ。近づくと一斉に飛び立つ
class_name Birds
extends Node3D

var who: Node3D            # この人が近づいたら飛ぶ
var _b: Array = []         # [体, 左の羽, 右の羽, 飛ぶ向き, 飛び始めの遅れ, 拍子]
var _go := -1.0
var shy := 0.0             # 戦いの音で飛び立つまでの秒
var _scared := false
func startle() -> void: _scared = true
var _t := 0.0

func setup(at: Array, w: Node3D) -> Birds:
	who = w
	var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var body := _mesh([[Vector3(0, .02, -.13), Vector3(.072, .055, .02), Vector3(0, .11, -.05)], [Vector3(0, .02, -.13), Vector3(-.072, .055, .02), Vector3(0, .11, -.05)],
		[Vector3(0, .11, -.05), Vector3(.072, .055, .02), Vector3(0, .06, .17)], [Vector3(0, .11, -.05), Vector3(-.072, .055, .02), Vector3(0, .06, .17)],
		[Vector3(0, .02, -.13), Vector3(.072, .055, .02), Vector3(0, .0, .03)], [Vector3(0, .02, -.13), Vector3(-.072, .055, .02), Vector3(0, .0, .03)],
		[Vector3(0, .13, -.19), Vector3(.035, .10, -.11), Vector3(0, .17, -.12)], [Vector3(0, .13, -.19), Vector3(-.035, .10, -.11), Vector3(0, .17, -.12)], [Vector3(0, .17, -.12), Vector3(.035, .1, -.11), Vector3(0, .09, -.03)], [Vector3(0, .17, -.12), Vector3(-.035, .1, -.11), Vector3(0, .09, -.03)]], Color(0.46, 0.34, 0.27), Color(0.93, 0.88, 0.78))
	var wing := _mesh([[Vector3(0, 0, -.06), Vector3(.24, .0, .0), Vector3(0, 0, .07)], [Vector3(.12, 0, -.035), Vector3(.26, 0, .05), Vector3(.1, 0, .06)]], Color(0.30, 0.22, 0.20), Color(0.62, 0.48, 0.36))
	for i in at.size():
		var n := Node3D.new(); add_child(n); n.position = at[i]; n.rotation.y = i * 2.4; n.scale = Vector3.ONE * (1.6 + 0.2 * (i % 3))
		var parts := [n]
		for k in 3:
			var x := MeshInstance3D.new(); x.mesh = body if k == 0 else wing; x.material_override = m; x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(x)
			if k > 0: x.position = Vector3(0.03 if k == 1 else -0.03, 0.09, -0.01); x.scale.x = 1.0 if k == 1 else -1.0; parts.append(x)
		var a := -0.9 + 1.8 * i / maxf(1.0, at.size() - 1.0)
		_b.append(parts + [Vector3(sin(a) * 2.6, 2.7 + (i % 3) * 0.5, -3.4 - (i % 2)), (i * 0.37) - floorf(i * 0.37), i * 1.7])
	return self

static func _mesh(tris: Array, a: Color, b: Color) -> ArrayMesh:
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in tris.size():
		for v in tris[i]: s.set_color(b if i in [4, 5] else (a if i % 2 else a.lightened(0.12))); s.add_vertex(v)
	return s.commit()

func _process(d: float) -> void:
	_t += d
	if _go < 0.0:
		for b in _b:   # 地面をつつく。羽はたたんでおく
			b[0].rotation.x = -0.75 * maxf(0.0, sin(_t * 2.2 + b[5])) ** 6
			b[1].rotation = Vector3(0.0, -1.5, 0.0); b[2].rotation = Vector3(0.0, 1.5, 0.0)
		if _scared: shy -= d
		if (_scared and shy <= 0.0) or who.global_position.distance_to(_b[0][0].global_position) < 5.0: _go = 0.0; Se.play("birds", -3.0)
		return
	_go += d
	for b in _b:
		var k: float = _go - b[4] * 0.35
		if k <= 0.0: continue
		var v: Vector3 = b[3] * minf(1.0, 0.35 + k * 0.45)
		b[0].position += v * d; b[0].rotation = Vector3(0.3, atan2(-v.x, -v.z), 0)
		var f := sin(_go * 38.0 + b[5]) * 0.95
		b[1].rotation = Vector3(0, 0, f + 0.15); b[2].rotation = Vector3(0, 0, -f - 0.15)
	if _go > 6.0: queue_free()
