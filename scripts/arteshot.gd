# 術技の演出の確認（12-08）：レンのコンボを撮って、コマを並べる
# 使い方: -- --arteshot
extends Node


func _act(a: String, on: bool) -> void:
	var e = InputEventAction.new()
	e.action = a
	e.pressed = on
	Input.parse_input_event(e)


func _ready() -> void:
	var main: Main = get_parent()
	await get_tree().create_timer(0.5).timeout
	Game.debug_setup(7, false)
	for k in DB.Tutorials.DATA:
		Game.flags["tut_" + k] = true
	main.busy = false
	main.goto("battle", {"enemies": ["golem"], "kind": "battle"})
	await get_tree().create_timer(3.0).timeout
	var b = main.screen
	var p = b.player
	for e in b.enemies:
		e.ai_t = 999.0
		e.hp = e.max_hp * 50
		e.x = p.x + 260
	for q in b.party:
		if q != p:
			q.visible = false
			q.x = -2000
			q.ai_t = 999.0
	b.chat_cd = 999.0
	p.arte_slots = ["kogahazan", "sanzasame", "shunjinken", "rekkuuzan", "shishisenkou", "senkuu", "houou", "souga"]
	p.charge_t = 99.0
	_act("guard", true)
	await get_tree().create_timer(0.2).timeout
	_act("attack", true)
	await get_tree().process_frame
	_act("attack", false)
	_act("guard", false)
	DirAccess.make_dir_recursive_absolute("/home/claude/shots/arte")
	for i in range(64):
		await get_tree().create_timer(0.07).timeout
		await RenderingServer.frame_post_draw
		var img: Image = get_viewport().get_texture().get_image()
		var cx: int = clampi(int(p.position.x + b.world.position.x) - 320, 0, 640)
		img = img.get_region(Rect2i(cx, 150, 640, 400))
		img.save_png("/home/claude/shots/arte/a_%02d.png" % i)
	print("[arte] done")
	get_tree().quit()
