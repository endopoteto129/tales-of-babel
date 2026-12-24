extends Node3D
func _ready():
	var cam := Camera3D.new(); add_child(cam); cam.position = Vector3(0, 4, 12); cam.look_at(Vector3(0, 2, 0))
	var env := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.35, 0.5, 0.3); env.environment = e; add_child(env)
	var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(40, 40); g.mesh = pm; add_child(g)
	Fx.root = self
	await get_tree().process_frame
	Fx.bolt(Vector3(-5, 0, 0), Color(1, 0.95, 0.4), 10.0)
	Fx.rise_sparks(Vector3(0, 0, 0), Color(1, 0.55, 0.3), 14)
	Fx.dust(Vector3(5, 0, 0), 1.4)
	await get_tree().create_timer(0.12).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/fxt/a.png")
	await get_tree().create_timer(0.15).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/fxt/b.png")
	get_tree().quit()
