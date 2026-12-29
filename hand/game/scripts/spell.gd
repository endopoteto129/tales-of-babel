# リリカの魔法の見た目: 手の前の魔法陣、火の玉、氷の槍、雷、詠唱封じの印
class_name Spell
extends RefCounted

static func el(s: Dictionary) -> String:   # 技の属性。魔法でなければ空
	if not s.get("mag", false): return ""
	if s.kind == "bolt": return "thunder"
	if s.kind != "orb": return ""
	if s.get("big", false): return "seal"
	return "ice" if s.n == "アイシクル" else "fire"

static func _circle(pos: Vector3, look: Vector3, col: Color, size: float, hold: float, spin := 2.4) -> void:
	var mi := MeshInstance3D.new(); mi.mesh = Fx._quad(Vector2.ONE * size)
	var m := Toon.fx_mat(col, 10); mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Fx._add(mi)
	if not mi.is_inside_tree(): mi.free(); return
	mi.global_position = pos; mi.look_at(pos + look, Vector3.UP if absf(look.y) < 0.9 else Vector3.RIGHT)
	mi.scale = Vector3.ONE * 0.15
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE, minf(0.18, hold * 0.6)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(maxf(0.01, hold - 0.18))
	tw.tween_property(mi, "scale", Vector3.ONE * 1.35, 0.2).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_method(func(v: float) -> void: m.set_shader_parameter("alpha", v), 1.0, 0.0, 0.2)
	tw.tween_callback(mi.queue_free)
	var t2 := mi.create_tween().set_loops()
	t2.tween_callback(func() -> void: mi.rotate_object_local(Vector3.BACK, spin * 0.02)).set_delay(0.02)

# 構えた時: レンの手の前と、並んで読むリリカの前に、同じ色の魔法陣が開く
static func cast(r: Ren, s: Dictionary, wait: float, foe: Node3D) -> void:
	var e := el(s)
	if e == "": return
	var fwd := -r.body.global_basis.z
	_circle(r.global_position + Vector3(0, 1.35, 0) + fwd * 0.95, fwd, s.col, 1.4 if e != "seal" else 2.2, wait)
	for g: Body in r._spirits:
		if g.visible and not g.top_level and r.mates[r._spirits.find(g)] == "lilica": _circle(g.global_position + Vector3(0, 1.3, 0) + fwd * 0.8, fwd, s.col, 1.3, wait, -2.4)
	if e == "thunder" and foe: _circle(foe.global_position + Vector3(0, 0.07, 0), Vector3.UP, s.col, 4.6, wait + 0.1, 3.5)

# ---------- 氷
static var _ice_mesh: ArrayMesh
static func _ice() -> ArrayMesh:   # 長さ1の六角の結晶。-Z が先
	if _ice_mesh: return _ice_mesh
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols := [Color(0.93, 0.99, 1.0), Color(0.50, 0.80, 0.98), Color(0.30, 0.58, 0.92), Color(0.70, 0.92, 1.0), Color(0.38, 0.68, 0.96), Color(0.24, 0.46, 0.84)]
	for i in 6:
		var a := i * TAU / 6.0; var b := (i + 1) * TAU / 6.0
		var p := Vector3(cos(a) * 0.15, sin(a) * 0.15, 0.15); var q := Vector3(cos(b) * 0.15, sin(b) * 0.15, 0.15)
		for t in [[p, q, Vector3(0, 0, -0.62), 0.0], [q, p, Vector3(0, 0, 0.38), 0.12]]:
			var c: Color = (cols[i] as Color).darkened(t[3])
			for k in 3: st.set_color(c); st.set_normal((t[k] as Vector3).normalized()); st.add_vertex(t[k])
	_ice_mesh = st.commit(); return _ice_mesh

static var _ice_mat: StandardMaterial3D
static func shard(sz: Vector3) -> MeshInstance3D:
	if _ice_mat == null:
		_ice_mat = StandardMaterial3D.new(); _ice_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _ice_mat.vertex_color_use_as_albedo = true; _ice_mat.vertex_color_is_srgb = true; _ice_mat.cull_mode = BaseMaterial3D.CULL_DISABLED; _ice_mat.disable_fog = true
		var o := StandardMaterial3D.new(); o.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; o.albedo_color = Color(0.06, 0.09, 0.26); o.cull_mode = BaseMaterial3D.CULL_FRONT; o.grow = true; o.grow_amount = 0.022; _ice_mat.next_pass = o
	var mi := MeshInstance3D.new(); mi.mesh = _ice(); mi.material_override = _ice_mat; mi.scale = sz; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

# ---------- 飛ぶ弾。battle.gd の弾の親に付ける(-Z が進む向き)
static func dress(p: Node3D, e: String, col: Color) -> void:
	match e:
		"fire":
			var f := Fx.fireball(0.5); p.add_child(f)
		"ice":
			for i in 3:
				var h := shard(Vector3(1.0, 1.0, 1.5 if i == 0 else 1.1)); p.add_child(h)
				h.position = [Vector3.ZERO, Vector3(-0.42, 0.22, 0.45), Vector3(0.42, 0.12, 0.55)][i]
		"seal":
			for i in 2:
				var c := MeshInstance3D.new(); c.mesh = Fx._quad(Vector2.ONE * (1.7 - i * 0.6)); c.material_override = Toon.fx_mat(col, 10); c.position.z = -0.25 * i; c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.add_child(c)
				c.create_tween().set_loops().tween_property(c, "rotation:z", TAU * (1 if i else -1), 0.5).as_relative()

static func trail(p: Node3D, e: String, dir: Vector3) -> void:   # 飛んでいる間、少しずつ残すもの
	match e:
		"fire": Fx.ember(p.global_position - dir * 0.3, -dir, 0.17, 0.5, 0.3)
		"ice": Fx.sparks(p.global_position - dir * 0.4, Color(0.70, 0.92, 1.0), 2, 3.0)
		"seal": Fx.sparks(p.global_position, Color(0.85, 0.65, 1.0), 2, 4.0)

# ---------- 当たった時
static func hit(f: Node3D, e: String, at: Vector3, dir: Vector3, col: Color) -> void:
	var g := Vector3(f.global_position.x, 0, f.global_position.z); var sz: float = f.size
	match e:
		"fire":
			Fx.fire_hit(at, dir); Fx.fire_pillar(g, 0.75 + sz * 0.35, 2.0 + sz, 0.55); Se.play("explode", -7.0, 1.15)
		"ice":
			Se.play("shatter", -8.0, 1.5)
			Fx.ring(g, Color(0.70, 0.92, 1.0), 4.4 + sz, 0.4)
			for i in 8:
				var a := i * TAU / 8.0 + randf_range(-0.2, 0.2); var d := Vector3(cos(a), 0, sin(a)); var ln := randf_range(1.2, 2.1) * (1.0 if i % 2 else 0.7)
				var h := shard(Vector3(1.7, 1.7, ln)); Fx._add(h)
				if not h.is_inside_tree(): h.free(); return
				var up := (Vector3.UP + d * randf_range(0.35, 0.75)).normalized(); var p := g + d * (0.45 + sz * 0.7)
				h.look_at_from_position(p - up * 0.9, p + up * 5.0, d); h.scale = Vector3(1.7, 1.7, ln)
				var tw := h.create_tween()
				tw.tween_property(h, "global_position", p + up * ln * 0.3, 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(i * 0.012)
				tw.tween_interval(0.34 + i * 0.015)
				tw.tween_callback(func() -> void: Fx.sparks(h.global_position + up * 0.4, Color(0.82, 0.96, 1.0), 4, 9.0))
				tw.tween_property(h, "scale", Vector3(0.05, 0.05, 0.05), 0.12).set_ease(Tween.EASE_IN)
				tw.tween_callback(h.queue_free)
		"seal":
			Se.play("link", -5.0, 0.8); Fx.pillar(g, col, 1.6 + sz, 4.5, 0.55)
			for i in 3:
				var c := MeshInstance3D.new(); c.mesh = Fx._quad(Vector2.ONE * (3.0 + sz)); var m := Toon.fx_mat(col, 10); c.material_override = m; c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; Fx._add(c)
				if not c.is_inside_tree(): c.free(); return
				c.global_position = g + Vector3(0, 0.1 + i * 1.0, 0); c.rotation.x = -PI * 0.5; c.scale = Vector3.ONE * 1.7
				var tw := c.create_tween()   # 三つの輪が縮んで、敵を縛る
				tw.tween_property(c, "scale", Vector3.ONE * 0.62, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(i * 0.05)
				tw.parallel().tween_property(c, "rotation:z", 2.5 * (1 if i % 2 else -1), 0.6)
				tw.tween_method(func(v: float) -> void: m.set_shader_parameter("alpha", v), 1.0, 0.0, 0.25)
				tw.tween_callback(c.queue_free)

# 雷: 太い一本と細い枝。少し遅れてもう一度落ちる
static func thunder(at: Vector3, col: Color) -> void:
	var g := Vector3(at.x, 0, at.z)
	Fx.bolt(g, col, 14.0, 0.42)
	for i in 3: Fx.bolt(g + Vector3(randf_range(-1.6, 1.6), 0, randf_range(-1.6, 1.6)), col, 11.0, 0.13)
	Fx.burst(g + Vector3(0, 0.9, 0), col, 2.0, 0.2); Fx.ring(g, col, 6.0, 0.4); Fx.sparks(g + Vector3(0, 0.6, 0), Color(1.0, 0.92, 0.55), 12, 15.0); Fx.rise_sparks(g, col, 7)
	HitFeel.add_trauma(0.25)
	if Fx.root and is_instance_valid(Fx.root):
		Fx.root.get_tree().create_timer(0.11, false).timeout.connect(func() -> void: Fx.bolt(g + Vector3(0.25, 0, 0), col.lightened(0.2), 13.0, 0.22))
