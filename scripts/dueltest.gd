# 第四層のジョン戦の確認用： -- --dueltest
extends Node


func _press() -> void:
	var ev := InputEventAction.new()
	ev.action = "ui_accept"
	ev.pressed = true
	Input.parse_input_event(ev)
	await get_tree().create_timer(0.05).timeout
	var ev2 := InputEventAction.new()
	ev2.action = "ui_accept"
	ev2.pressed = false
	Input.parse_input_event(ev2)
	await get_tree().create_timer(0.05).timeout


func _ready() -> void:
	var main: Main = get_parent()
	await get_tree().create_timer(0.5).timeout
	Game.debug_setup(3, false)
	Game.floor_num = 4
	Game.init_field()
	Game.flags["floor_started_3"] = true
	for k in DB.Tutorials.ORDER:
		Game.flags["tut_" + k] = true
	main.busy = false
	main.goto("map", {"new_floor": true})
	var n := 0
	while not (main.screen is Node and main.screen.get_script() != null and str(main.screen.get_script().resource_path).ends_with("battle.gd")) and n < 400:
		await _press()
		n += 1
	print("[duel] in battle=", str(main.screen.get_script().resource_path), " kind=", main.screen.get("kind"))
	await get_tree().create_timer(2.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/home/claude/shots/duel_battle.png")
	var b = main.screen
	for e in b.enemies:
		e.hp = e.max_hp * 0.4
	b._check_end()
	n = 0
	while not str(main.screen.get_script().resource_path).ends_with("map.gd") and n < 100:
		await get_tree().create_timer(0.1).timeout
		n += 1
	n = 0
	while not Game.is_joined("john") and n < 400:
		await _press()
		n += 1
	print("[duel] john joined=", Game.is_joined("john"), " story=", Game.flags.get("story_f4_john", false), " room=", Game.map.get("room", ""))
	get_tree().quit()
