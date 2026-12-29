# 確認用: 巨大な手だけを4方向から撮る
extends Node3D
func _ready() -> void:
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.45, 0.36, 0.52); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.6, 0.5, 0.8); e.ambient_light_energy = 0.5; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; we.environment = e; add_child(we)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-40, 35, 0); add_child(l)
	var c := Camera3D.new(); c.fov = 35; add_child(c)
	var h := VoidHand.new(); add_child(h)
	var vs := [[Vector3(0.3, 0.6, 2.5), [0.1, 0.05, 0.1, 0.15, 0.1], 0.8], [Vector3(-0.6, 0.9, -2.4), [0.25, 0.2, 0.25, 0.3, 0.3], 0.5], [Vector3(2.7, 0.5, 0.9), [0.5, 0.5, 0.5, 0.5, 0.5], 0.4], [Vector3(-3.0, 0.9, -4.2), [0.0, 0.4, 0.8, 1.0, 0.9], 0.2]]
	for i in vs.size():
		h.curl = vs[i][1]; h.spread = vs[i][2]; h.core_mat.albedo_color.a = 0.8 if i == 0 else 0.0
		c.look_at_from_position(vs[i][0], Vector3(0, 0.35 if i < 3 else -0.5, 0)); l.rotation_degrees.y = 35 if i in [0, 2] else 200
		for k in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("/tmp/hand_shots/look_%d.jpg" % i, 0.9)
	get_tree().quit()
