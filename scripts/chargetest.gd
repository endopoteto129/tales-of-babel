# ガードためとジャストの確認（12-04）：七層で8連、OVL中の速さ、ジャストの光
# 使い方: -- --chargetest
extends Node


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("/home/claude/shots")
	get_viewport().get_texture().get_image().save_png("/home/claude/shots/charge_%s.png" % name)
	print("[charge] shot ", name)


func _act(a: String, on: bool) -> void:
	var e = InputEventAction.new()
	e.action = a
	e.pressed = on
	Input.parse_input_event(e)


func _press(action: String) -> void:
	_act(action, true)
	await get_tree().process_frame
	await get_tree().process_frame
	_act(action, false)


func _ready() -> void:
	var main: Main = get_parent()
	await get_tree().create_timer(0.5).timeout
	for fl in [1, 7]:
		Game.debug_setup(fl, false)
		for k in DB.Tutorials.ORDER:
			Game.flags["tut_" + k] = true
		main.busy = false
		main.goto("battle", {"enemies": DB.floor_data(fl)["groups"][0], "kind": "battle"})
		await get_tree().create_timer(3.0).timeout
		var b = main.screen
		var p = b.player
		for e in b.enemies:
			e.ai_t = 999.0
			e.hp = e.max_hp * 50
		_act("guard", true)
		await get_tree().create_timer(4.0).timeout
		print("[charge] F%d max=%d stage=%d" % [fl, p.charge_max(), p.charge_stage()])
		await _shot("f%d_full" % fl)
		await _press("attack")
		_act("guard", false)
		var names: Array = []
		for i in range(140):
			await get_tree().create_timer(0.05).timeout
			if p.state == "act" and p.act_name != "" and (names.is_empty() or names[-1] != p.act_name or p.act_t < 0.06):
				if names.is_empty() or names[-1] != p.act_name:
					names.append(p.act_name)
		print("[charge] F%d chain(%d) -> %s" % [fl, names.size(), str(names)])
		if fl == 7:
			# オーバーリミッツ中は、ためが速い
			b.ovl_t = 10.0
			_act("guard", true)
			await get_tree().create_timer(0.8).timeout
			print("[charge] OVL 0.8s stage=%d / %d" % [p.charge_stage(), p.charge_max()])
			_act("guard", false)
			b.ovl_t = 0.0
			await get_tree().create_timer(0.5).timeout
			b.just_feedback(p)
			await get_tree().create_timer(0.06).timeout
			await _shot("just_a")
			await get_tree().create_timer(0.12).timeout
			await _shot("just_b")
			print("[charge] shake after just=%.2f" % b.shake_amt)
	# 術技セット画面（一層＝2枠、七層＝8枠）
	for fl in [1, 7]:
		Game.debug_setup(fl, false)
		for k in DB.Tutorials.ORDER:
			Game.flags["tut_" + k] = true
		for k in DB.Tutorials.DATA:
			Game.flags["tut_" + k] = true
		main.busy = false
		main.goto("menu", {"back": "map"})
		await get_tree().create_timer(0.8).timeout
		main.screen.tab = 2
		main.screen._rebuild()
		await get_tree().create_timer(0.5).timeout
		await _shot("menu_f%d" % fl)
	print("[charge] done")
	get_tree().quit()
