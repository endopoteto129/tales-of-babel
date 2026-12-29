# 敵の最期: 体が影のかけらになってほどけ、空へ昇って消える
class_name FoeFade
extends RefCounted

static var _tri_m: ArrayMesh
static func play(f: Node3D, size: float, dur: float) -> void:
	var mats := []
	for mi: MeshInstance3D in f.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree(): continue
		var m := mi.material_override as ShaderMaterial
		if m == null or m.shader == null or not _fades(m.shader): 
			if mi.mesh: f.get_tree().create_timer(dur * 0.55).timeout.connect(func() -> void: if is_instance_valid(mi): mi.visible = false)
			continue
		mi.material_overlay = null
		var c: ShaderMaterial = m.duplicate()   # ほかの敵と同じ材質なので、この1体の分だけ分ける
		if m.next_pass: c.next_pass = m.next_pass.duplicate()
		mi.material_override = c; mats.append(c)
		if c.next_pass is ShaderMaterial: mats.append(c.next_pass)
	var tw := f.create_tween()
	tw.tween_method(func(v: float) -> void:
		for c: ShaderMaterial in mats: c.set_shader_parameter("gone", v), 0.0, 1.0, dur)
	_chips(f.global_position, size, dur)

static func _fades(s: Shader) -> bool: return s.resource_path.get_file() in ["foe_toon.gdshader", "char_toon.gdshader"]

static func _chips(at: Vector3, size: float, dur: float) -> void:
	if _tri_m == null:
		var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v in [Vector3(-0.05, -0.03, 0), Vector3(0.055, -0.02, 0), Vector3(-0.005, 0.06, 0)]: s.add_vertex(v)
		_tri_m = s.commit()
	for k in 2:   # 暗いかけらと、ふちの光るかけら
		var p := CPUParticles3D.new(); p.amount = int((34 if k == 0 else 16) * minf(size, 2.0)); p.lifetime = 1.3; p.one_shot = true; p.explosiveness = 0.25; p.mesh = _tri_m
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.disable_fog = true; m.albedo_color = Color(0.17, 0.10, 0.30) if k == 0 else Color(0.80, 0.52, 1.0); p.material_override = m
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.emission_box_extents = Vector3(0.75, 0.22, 0.75) * size
		p.direction = Vector3(0.15, 1, 0); p.spread = 24.0; p.initial_velocity_min = 0.7; p.initial_velocity_max = 2.4; p.gravity = Vector3(0.3, 0.9, 0)
		p.particle_flag_rotate_y = true; p.angle_max = 360.0; p.angular_velocity_min = -220.0; p.angular_velocity_max = 220.0; p.scale_amount_min = 0.7; p.scale_amount_max = 1.9
		var c := Curve.new(); c.add_point(Vector2(0, 0.2)); c.add_point(Vector2(0.15, 1)); c.add_point(Vector2(1, 0)); p.scale_amount_curve = c
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; Fx._add(p)
		if not p.is_inside_tree(): p.free(); return
		p.global_position = at + Vector3(0, 0.3 * size, 0); p.emitting = true
		p.get_tree().create_timer(2.8).timeout.connect(p.queue_free)
