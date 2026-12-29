# ライガの剣技の見た目: 地をはう魔神剣、昇って落ちる虎牙破斬、突きの雨の秋沙雨
class_name Blade
extends RefCounted

const RED := Color(1.0, 0.26, 0.30)
const CREAM := Color(1.0, 0.95, 0.84)
const HOT := Color(1.0, 0.56, 0.30)

# 名前のある技なら自分で描いて true を返す(いつもの弧は出さない)
static func art(r: Ren, s: Dictionary, idx: int, fwd: Vector3) -> bool:
	var g := r.global_position; var rt := fwd.cross(Vector3.UP); var at := g + fwd * 1.0
	if s.n == "" and s.clip in ["sw_a", "sw_b"]:   # いつもの一太刀: 前へふくらむ大きな弧。左右へ振り分ける
		_sweep(g + fwd * 0.35 + Vector3(0, 1.1, 0), fwd, 1.0 if s.clip == "sw_a" else -1.0, 1.75)
		return true
	if r.style == "fist" and s.clip in ["jab", "cross"]:   # 素手: まっすぐ伸びる短い筋
		_thrust(g + fwd * 0.15 + Vector3(0, 1.22, 0) + rt * (0.14 if s.clip == "cross" else -0.14), fwd, CREAM, 0.0, 0.62); return true
	if r.style == "fist" and s.clip == "hook":
		_sweep(g + fwd * 0.2 + Vector3(0, 1.2, 0), fwd, -1.0, 1.15, Color(0.36, 0.52, 0.86)); Fx.dust(g + fwd * 0.3, 0.3); return true
	match s.n:
		"虎牙破斬":
			if idx == 0:   # 斬り上げ: 縦の大きな弧と、昇る火花
				_vertical(g + fwd * 0.55 + Vector3(0, 1.15, 0), fwd, 1.0, 2.1)
				Fx.rise_sparks(at, HOT, 5)
			else:          # 斬り下ろし: 地面が割れて土煙が上がる
				_vertical(g + fwd * 0.65 + Vector3(0, 1.25, 0), fwd, -1.0, 2.3)
				Fx.ring(at + fwd * 0.6, HOT, 4.6, 0.32); Fx.dust(at + fwd * 0.6, 0.8); HitFeel.add_trauma(0.22)
			return true
		"秋沙雨":
			var last: bool = idx == (s.hits as Array).size() - 1
			if not last:
				for k in 3: _thrust(g + Vector3(0, 1.1, 0) + rt * randf_range(-0.45, 0.45) + Vector3(0, randf_range(-0.45, 0.55), 0), (fwd + rt * randf_range(-0.10, 0.10) + Vector3(0, randf_range(-0.06, 0.12), 0)).normalized(), RED if k else Color(1.0, 0.92, 0.80), k * 0.018)
			else:
				_vertical(g + fwd * 0.6 + Vector3(0, 1.2, 0), fwd, 1.0, 2.5); Fx.rise_sparks(at, RED, 9); HitFeel.add_trauma(0.15)
			return true
	return false

static func _sweep(c: Vector3, fwd: Vector3, side: float, rad: float, back_col := RED) -> void:
	if not (Fx.root and is_instance_valid(Fx.root)): return
	var cam := Fx.root.get_viewport().get_camera_3d(); if cam == null: return
	var to := (cam.global_position - c).normalized(); var n := (to * 0.55 + Vector3.UP * 0.55 + fwd.cross(Vector3.UP) * 0.38 * side).normalized()
	var u := (fwd - n * fwd.dot(n)).normalized(); var x := n.cross(-u) * side; var nn := n * side
	for k in 2:
		var b := Basis(x, nn, -u); var back := -to * (0.08 if k == 0 else 0.0)
		Fx.slash(Transform3D(b, c - u * 0.35 + back), back_col if k == 0 else Color(1.0, 0.90, 0.70), rad * (1.1 if k == 0 else 1.0), 2.7, 0.0, 0.62 if k == 0 else 0.36, 0.23 if k == 0 else 0.19)

# カメラから面が見える向きに立てた、大きな三日月。up=1 で下から上、-1 で上から下
static func _vertical(c: Vector3, fwd: Vector3, up: float, rad: float) -> void:
	if not (Fx.root and is_instance_valid(Fx.root)): return
	var cam := Fx.root.get_viewport().get_camera_3d(); if cam == null: return
	var n := (cam.global_position - c).normalized(); var rt := fwd.cross(Vector3.UP); if rt.dot(cam.global_basis.x) < 0.0: rt = -rt
	var u := fwd * 0.7 + rt * 0.9 + Vector3(0, 0.10 * up, 0); u = (u - n * u.dot(n)).normalized()   # 弧のふくらむ向き
	var x := n.cross(-u)
	if x.y * up > 0.0: n = -n; x = -x
	for k in 2:   # 後ろに太い赤、手前に明るい刃
		var b := Basis(x, n, -u)
		var back := (c - cam.global_position).normalized() * (0.10 if k == 0 else 0.0)
		Fx.slash(Transform3D(b, c - u * 0.55 + back), RED if k == 0 else Color(1.0, 0.86, 0.62), rad * (1.12 if k == 0 else 0.98), 2.9, 0.0, 1.05 if k == 0 else 0.55, 0.30 if k == 0 else 0.25)

static func _thrust(p: Vector3, d: Vector3, col: Color, wait: float, k := 1.0) -> void:   # 突き: 前へ伸びる鋭い筋
	var mi := MeshInstance3D.new(); mi.mesh = Fx._quad(Vector2(0.34, 3.0) * k); var m := Toon.fx_mat(col, 9); mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Fx._add(mi)
	if not mi.is_inside_tree(): mi.free(); return
	var cam := mi.get_viewport().get_camera_3d(); var n := (cam.global_position - p) if cam else Vector3.UP
	n = (n - d * n.dot(d)).normalized(); mi.global_transform = Transform3D(Basis(d.cross(n), d, n), p + d * 0.4); mi.scale = Vector3(1, 0.2, 1)
	var tw := mi.create_tween()
	tw.tween_interval(maxf(0.001, wait)); tw.tween_property(mi, "scale", Vector3.ONE, 0.06)
	tw.parallel().tween_property(mi, "global_position", p + d * 1.7 * k, 0.09).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("alpha", v), 1.0, 0.0, 0.10); tw.tween_callback(mi.queue_free)

# 魔神剣: 地面をはって進む衝撃波。前に立つ刃と、左右へ開く波
static func wave(p: Node3D, col: Color, big: bool) -> void:
	var k := 1.45 if big else 1.0
	for i in 3:
		var mi := MeshInstance3D.new(); var q := Fx._quad(Vector2(2.3, 1.5) * k * (1.0 if i == 0 else 0.82)); q.center_offset = Vector3(0, q.size.y * 0.5, 0); mi.mesh = q
		mi.material_override = Toon.fx_mat(RED if i else HOT, 7); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.add_child(mi)
		mi.position = Vector3([0.0, -0.35, 0.35][i] * k, 0, [0.0, 0.5, 0.5][i] * k); mi.rotation.y = [0.0, 0.75, -0.75][i]

static func wave_trail(p: Node3D, dir: Vector3, col: Color) -> void:
	var g := Vector3(p.global_position.x, 0.05, p.global_position.z)
	Fx.sparks(g + Vector3(0, 0.25, 0), col, 2, 6.0)
	var rt := dir.cross(Vector3.UP); _scar(g, dir, rt)

static func _scar(g: Vector3, d: Vector3, rt: Vector3) -> void:   # 地面に残る焼けた筋。すぐ消える
	var mi := MeshInstance3D.new(); mi.mesh = Fx._quad(Vector2(0.55, 1.5)); var m := Toon.fx_mat(HOT, 9); mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; Fx._add(mi)
	if not mi.is_inside_tree(): mi.free(); return
	mi.global_transform = Transform3D(Basis(rt, d, rt.cross(d)), g + rt * randf_range(-0.12, 0.12))
	var tw := mi.create_tween(); tw.tween_method(func(v: float) -> void: m.set_shader_parameter("alpha", v), 1.0, 0.0, 0.42); tw.tween_callback(mi.queue_free)

static func wave_hit(f: Node3D, at: Vector3, dir: Vector3, col: Color, big: bool) -> void:
	var g := Vector3(f.global_position.x, 0, f.global_position.z)
	Fx.pillar(g, col, 1.3 if big else 0.9, 3.4 if big else 2.4, 0.35); Fx.ring(g, col, 5.0 if big else 3.4, 0.3)
	if big: Fx.dust(g, 1.2); Fx.streak(at, col, dir); HitFeel.add_trauma(0.25)

# 走りぬけた跡: a から b へ残る色の帯
static func dash(a: Vector3, b: Vector3, col: Color) -> void:
	var ln := a.distance_to(b)
	if ln < 0.3: return
	var mi := MeshInstance3D.new(); mi.mesh = Fx._quad(Vector2(0.5, ln * 1.15)); var m := Toon.fx_mat(col, 9); mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; Fx._add(mi)
	if not mi.is_inside_tree(): mi.free(); return
	var cam := mi.get_viewport().get_camera_3d(); var p := (a + b) * 0.5; var d := (b - a) / ln; var n := (cam.global_position - p) if cam else Vector3.UP
	n = (n - d * n.dot(d)).normalized(); mi.global_transform = Transform3D(Basis(d.cross(n), d, n), p)
	var tw := mi.create_tween(); tw.tween_method(func(v: float) -> void: m.set_shader_parameter("alpha", v), 1.0, 0.0, 0.32); tw.tween_callback(mi.queue_free)

# 敵の中心を斜めに走る、仲間の色の一撃
static func cross(c: Vector3, dir: Vector3, col: Color, rad: float, i: int) -> void:
	var cam := Fx.root.get_viewport().get_camera_3d() if Fx.root and is_instance_valid(Fx.root) else null
	if cam == null: return
	var n := (cam.global_position - c).normalized(); var x := cam.global_basis.x * (1.0 if i % 2 == 0 else -1.0)
	var d := (x + Vector3(0, 0.55, 0)); d = (d - n * d.dot(n)).normalized()
	for k in 2:
		var mi := MeshInstance3D.new(); mi.mesh = Fx._quad(Vector2(0.62 if k == 0 else 0.26, rad * (2.0 if k == 0 else 1.75))); var m := Toon.fx_mat(col if k == 0 else Color(1.0, 0.97, 0.90), 9); mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; Fx._add(mi)
		mi.global_transform = Transform3D(Basis(d.cross(n), d, n), c + n * (0.9 + 0.05 * k) * rad * 0.5); mi.scale = Vector3(1.0, 0.15, 1.0)
		var tw := mi.create_tween(); tw.tween_property(mi, "scale", Vector3(1.0, 1.0, 1.0), 0.06); tw.tween_property(mi, "scale", Vector3(0.1, 1.15, 1.0), 0.24); tw.tween_callback(mi.queue_free)
