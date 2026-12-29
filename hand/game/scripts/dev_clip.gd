extends Node3D
# 開発用：クリップを時刻ごとに並べて撮る。 -- --clips=ual2/Sword_Regular_A,... --n=10 --yaw=60 --out=/tmp/x.jpg
func _arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + k + "="): return a.substr(k.length() + 3)
	return d
func _ready() -> void:
	var env := WorldEnvironment.new(); env.environment = Environment.new(); env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.66, 0.72); env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.72, 0.8); env.environment.ambient_light_energy = 0.5; add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-38, 150, 0); add_child(sun)
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; add_child(cam); cam.size = 3.0
	var a := deg_to_rad(float(_arg("yaw", "60"))); var at := Vector3(0, 1.1, 0)
	cam.position = at + Vector3(sin(a), 0.15, -cos(a)) * 5.0; cam.look_at(at)
	var cl := _arg("clips", "ual2/Sword_Regular_A").split(","); var n := int(_arg("n", "10")); var w := 200
	var sheet := Image.create(w * n, 250 * cl.size(), false, Image.FORMAT_RGB8)
	var b := Body.new(); add_child(b); b.setup_model("ren")
	var h := Node3D.new(); b.hand_r.add_child(h); h.rotation_degrees.z = -90; var sw: Node3D = load("res://assets/weapons/%s56.glb" % _arg("w", "sword")).instantiate(); h.add_child(sw); if _arg("w", "sword") == "sword": b.atk.blade = h
	await get_tree().process_frame
	for r in cl.size():
		if Moves.T.has(cl[r]):   # 技の動き。1/60秒ずつ進めて撮る
			b.play("idle", 1.0, 0.0); for i in 20: await get_tree().process_frame
			var ln := Moves.length(cl[r]); b.motion(cl[r], ln); var fr := int(ln * 60.0); var j := 0
			for f in fr + 1:
				if f >= int(j * fr / float(n - 1)) and j < n:
					RenderingServer.render_loop_enabled = true; await RenderingServer.frame_post_draw
					var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.resize(444, 250); sheet.blit_rect(im, Rect2i(122, 0, w, 250), Vector2i(j * w, r * 250)); j += 1
					RenderingServer.render_loop_enabled = false
				else: await get_tree().process_frame
			RenderingServer.render_loop_enabled = true
			continue
		var c := cl[r].split(":"); var an := b.ap.get_animation(c[0])
		if an == null: print("no ", c[0]); continue
		var t0 := float(c[1]) if c.size() > 1 else 0.0; var t1 := float(c[2]) if c.size() > 2 else an.length
		for i in n:
			b.ap.play(c[0], 0.0); b.ap.seek(lerpf(t0, t1, i / float(n - 1)), true); b.ap.speed_scale = 0.0
			await get_tree().process_frame; await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.resize(444, 250)
			sheet.blit_rect(im, Rect2i(122, 0, w, 250), Vector2i(i * w, r * 250))
	sheet.save_jpg(_arg("out", "/tmp/clip.jpg"), 0.88); get_tree().quit()
