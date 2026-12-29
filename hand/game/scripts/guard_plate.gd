# オートガード: 庇う仲間の前に開く、六角の光の盾
class_name GuardPlate
extends RefCounted

static func show(host: Node3D, c: Vector3, fwd: Vector3, col: Color, dur: float) -> void:
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hex := func(o: Vector2, r: float, i: int) -> Vector3: var a := TAU * i / 6.0 + PI / 6.0; return Vector3(o.x + cos(a) * r, o.y + sin(a) * r, 0)
	var ring := func(o: Vector2, r0: float, r1: float, k: Color, z: float) -> void:
		for i in 6:
			var q := [hex.call(o, r0, i), hex.call(o, r1, i), hex.call(o, r1, i + 1), hex.call(o, r0, i + 1)]
			for v in [0, 1, 2, 0, 2, 3]: s.set_color(k); s.add_vertex(q[v] + Vector3(0, 0, z))
	ring.call(Vector2.ZERO, 0.0, 1.0, Color(col, 0.30), 0.0)
	for q in [Vector2.ZERO, Vector2(0.52, 0), Vector2(-0.52, 0), Vector2(0.26, 0.45), Vector2(-0.26, 0.45), Vector2(0.26, -0.45), Vector2(-0.26, -0.45)]: ring.call(q, 0.255, 0.285, Color(col.lightened(0.55), 0.85), 0.01)
	ring.call(Vector2.ZERO, 0.97, 1.09, Color(1.0, 0.97, 0.90, 1.0), 0.02); ring.call(Vector2.ZERO, 1.09, 1.15, Color(0.09, 0.07, 0.16, 1.0), 0.02)
	var mi := MeshInstance3D.new(); mi.mesh = s.commit()
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.disable_fog = true
	mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; host.add_child(mi)
	mi.global_position = c; mi.look_at(c - fwd); mi.scale = Vector3.ONE * 0.35
	var tw := mi.create_tween(); tw.tween_property(mi, "scale", Vector3.ONE * 1.05, 0.06).set_ease(Tween.EASE_OUT); tw.tween_interval(dur * 0.4)
	tw.tween_callback(func() -> void: StopFx._go(StopFx._ball(), c, col, 0.9, 4.0, 4.0, 0.6)); tw.tween_property(mi, "scale", Vector3.ONE * 0.05, 0.08); tw.tween_callback(mi.queue_free)
