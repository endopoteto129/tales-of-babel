extends Node3D
# 開発用：レンを大きく撮る。 -- --shots=クリップ@秒@向き@枠(body|head|top|leg)@表情@口,... --out=/tmp/x.png --cols=4 --cell=500x700
func _arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + k + "="): return a.substr(k.length() + 3)
	return d
func _ready() -> void:
	var env := WorldEnvironment.new(); env.environment = Environment.new(); env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.66, 0.72); env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.72, 0.8); env.environment.ambient_light_energy = 0.5; add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-38, 150, 0); add_child(sun)
	var cam := Camera3D.new(); add_child(cam); cam.fov = 20.0
	var cs := _arg("cell", "450x640").split("x"); var cw := int(cs[0]); var ch := int(cs[1]); var cols := int(_arg("cols", "4"))
	var vp := SubViewport.new(); vp.size = Vector2i(cw, ch); vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.own_world_3d = false; add_child(vp)
	remove_child(cam); vp.add_child(cam)
	var sh := _arg("shots", "ual1/Idle@0.5@0@body").split(",")
	var sheet := Image.create(cw * cols, ch * ceili(sh.size() / float(cols)), false, Image.FORMAT_RGB8)
	var b := Body.new(); add_child(b); b.setup_model(_arg("who", "ren")); await get_tree().process_frame
	if _arg("nosim","") != "": b.hum._cloth.active = false
	var bp: BookProp = null
	for i in sh.size():
		var q := sh[i].split("@"); var fr: String = q[3] if q.size() > 3 else "body"
		b.hum.hold_book(q[0].ends_with("FoldArms") and _arg("who", "ren") == "lilica")
		var mo := q[0].begins_with("mo:"); if _arg("book", "") != "" and bp == null: bp = BookProp.new().setup(b); b.hand_l.add_child(bp)
		if mo: b.ap.speed_scale = 1.0; b.motion(q[0].substr(3), Moves.length(q[0].substr(3)))
		else: b.clip = ""; b.ap.play(q[0], 0.0); b.ap.seek(float(q[1]), true); b.ap.speed_scale = 0.0
		if q.size() > 4: b.hum.expr = q[4]
		RenderingServer.render_loop_enabled = false   # --fixed-fps 60 が要る。GPU粒子を足したら外す
		for k in (int(float(q[1]) * 60.0) if mo else 14): await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		var hp := b.sk.global_transform * b.sk.get_bone_global_pose(b.sk.find_bone("Head")).origin; var pel := b.sk.global_transform * b.sk.get_bone_global_pose(b.sk.find_bone("Hips")).origin
		var at: Vector3 = {"body": Vector3(pel.x, 0.95, pel.z), "head": hp + Vector3(0, 0.10, 0), "face": hp + Vector3(0, 0.055, 0), "top": hp + Vector3(0, -0.28, 0), "leg": Vector3(pel.x, 0.45, pel.z), "hand": b.hand_r.global_position}[fr]
		var h: float = {"body": 2.15, "head": 0.42, "face": 0.26, "top": 0.95, "leg": 1.15, "hand": 0.32}[fr]
		if q.size() > 5 and b.hum.face3d:
			b.hum.set_process(false); for kv in q[5].split("+"): var e := kv.split(":"); b.hum.face3d.mi.set_blend_shape_value(b.hum.face3d._blend[e[0]], float(e[1]))
			await get_tree().process_frame
		var a := deg_to_rad(float(q[2])); cam.position = at + Vector3(sin(a), 0.03, -cos(a)) * (h / 2.0 / tan(deg_to_rad(10.0))); cam.look_at(at)
		await get_tree().process_frame; await RenderingServer.frame_post_draw
		var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); sheet.blit_rect(im, Rect2i(0, 0, cw, ch), Vector2i(i % cols * cw, i / cols * ch))
		if q.size() > 5: for k in b.hum.face3d._blend.values(): b.hum.face3d.mi.set_blend_shape_value(k, 0.0)
	sheet.save_png(_arg("out", "/tmp/r2/g.png")); get_tree().quit()
