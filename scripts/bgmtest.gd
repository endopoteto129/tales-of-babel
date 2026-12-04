# ボス戦の曲が流れるか：各層のボス前会話からボス戦に入り、鳴っている曲を表示する
# 使い方: -- --bgmtest
extends Node


func _ready() -> void:
	var main: Main = get_parent()
	await get_tree().create_timer(0.5).timeout
	main.goto("title")
	await get_tree().create_timer(1.5).timeout
	print("[bgm] title current=", Bgm.current, " playing=", Bgm._players[Bgm._active].playing)
	for fl in [1, 2, 4]:
		Game.debug_setup(fl, false)
		for k in DB.Tutorials.ORDER:
			Game.flags["tut_" + k] = true
		main.busy = false
		main.goto("map", {})
		await get_tree().create_timer(1.5).timeout
		var m = main.screen
		m.locked = false
		print("[bgm] before boss current=", Bgm.current, " playing=", Bgm._players[Bgm._active].playing, " stack=", Bgm._stack)
		m._start_boss()
		# 会話を送る
		for i in range(200):
			await get_tree().create_timer(0.05).timeout
			var e = InputEventAction.new()
			e.action = "ui_accept"
			e.pressed = i % 2 == 0
			Input.parse_input_event(e)
			if i == 3:
				print("[bgm] in story current=", Bgm.current, " stack=", Bgm._stack)
			if main.screen_name == "battle":
				print("[bgm] battle entered at i=", i, " current=", Bgm.current, " stack=", Bgm._stack)
				break
		await get_tree().create_timer(2.5).timeout
		var p: AudioStreamPlayer = Bgm._players[Bgm._active]
		print("[bgm] floor ", fl, " screen=", main.screen_name, " current=", Bgm.current, " playing=", p.playing, " vol=", p.volume_db, " stack=", Bgm._stack)
	get_tree().quit()
