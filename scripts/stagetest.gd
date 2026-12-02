# イベントの「ドットの芝居」の確認用：層のマップでストーリーを再生し、何行かおきに画面を撮る
# 使い方: -- --stagetest [層] [ストーリーid]
extends Node

func _ready() -> void:
	var main: Main = get_parent()
	var args := OS.get_cmdline_user_args()
	var i := args.find("--stagetest")
	var fl := int(args[i + 1]) if args.size() > i + 1 else 3
	var sid: String = args[i + 2] if args.size() > i + 2 else "f3_mid"
	await get_tree().create_timer(0.5).timeout
	Game.debug_setup(fl, false)
	Game.flags["floor_started_%d" % fl] = true
	for k in DB.Tutorials.ORDER:
		Game.flags["tut_" + k] = true
	main.busy = false
	main.goto("map", {})
	await get_tree().create_timer(1.5).timeout
	Game.map["pos"] = [main.screen.ppos.x, main.screen.ppos.y]
	main.play_story(sid)
	await get_tree().create_timer(1.0).timeout
	var d: Node = main.overlay.get_child(main.overlay.get_child_count() - 1)
	var n := 0
	while is_instance_valid(d) and n < 60:
		if n in [1, 3, 6, 9, 13, 18]:
			d.typing = false
			d.text_label.visible_characters = -1
			await get_tree().create_timer(0.35).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("/home/claude/shots/stage_%s_%02d.png" % [sid, n])
			print("[stage] shot ", n)
		var e := InputEventAction.new()
		e.action = "ui_accept"
		e.pressed = true
		Input.parse_input_event(e)
		await get_tree().create_timer(0.05).timeout
		var e2 := InputEventAction.new()
		e2.action = "ui_accept"
		e2.pressed = false
		Input.parse_input_event(e2)
		await get_tree().create_timer(0.6).timeout
		n += 1
	print("[stage] done")
	get_tree().quit()
