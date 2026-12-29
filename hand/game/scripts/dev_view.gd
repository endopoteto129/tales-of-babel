extends Node3D
# 開発用：人物の見た目を並べて撮る。 -- --who=bram --clip=ual1/Idle --views=0:0.95:2.2,...（向き:高さ:縦の範囲） --out=/tmp/x.jpg
func _arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + k + "="):
			return a.substr(k.length() + 3)
	return d

func _ready() -> void:
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.66, 0.72)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.72, 0.8); env.environment.ambient_light_energy = 0.5
	add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-38, 150, 0); add_child(sun)
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; add_child(cam); cam.current = true
	var vs := _arg("views", "20:0.95:2.1,110:0.95:2.1,200:0.95:2.1,10:1.72:0.5").split(",")
	var W := 1280 / vs.size() if vs.size() < 4 else 1280 / 4
	var sheet := Image.create(W * mini(4, vs.size()), 720 * ((vs.size() + 3) / 4), false, Image.FORMAT_RGB8)
	var fk := _arg("foe", "")
	var b := Body.new(); add_child(b)
	if fk != "": b.setup(Color.WHITE, Color.WHITE); Foe.arm(b, fk)
	else: b.setup_model(_arg("who", "bram"))
	await get_tree().process_frame
	var ex := _arg("expr", "")
	if b.hum and ex != "": b.hum.expr = ex
	if _arg("clip", "") != "":
		if b.hum: b.hum.external_anim = true
		b.play(_arg("clip", ""))
	RenderingServer.render_loop_enabled = false   # 待つ間は描かない（--fixed-fps と併用）
	for i in int(_arg("wait", "40")): await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	for i in vs.size():
		var p := vs[i].split(":")
		var a := deg_to_rad(float(p[0]))
		var at := Vector3(0, float(p[1]), 0)
		cam.size = float(p[2])
		cam.position = at + Vector3(sin(a), 0.03, -cos(a)) * 5.0
		cam.look_at(at)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(im, Rect2i(640 - W / 2, 0, W, 720), Vector2i((i % 4) * W, (i / 4) * 720))
	sheet.save_jpg(_arg("out", "/tmp/view.jpg"), 0.9)
	get_tree().quit()
