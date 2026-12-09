# 初戦の術技コンボ練習のテスト（--combotut）。2回成功でCLEARになり、敵が動き出すか
extends Node


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("/home/claude/shots")
	get_viewport().get_texture().get_image().save_png("/home/claude/shots/combotut_%s.png" % name)


func _act(a: String, on: bool) -> void:
	var e = InputEventAction.new()
	e.action = a
	e.pressed = on
	Input.parse_input_event(e)


func _ready() -> void:
	var main: Main = get_parent()
	await get_tree().create_timer(0.5).timeout
	Game.debug_setup(1, false)
	for k in DB.Tutorials.DATA:
		Game.flags["tut_" + k] = true
	main.busy = false
	main.goto("battle", {"enemies": DB.floor_data(1)["groups"][0], "kind": "battle"})
	await get_tree().create_timer(2.5).timeout
	var b = main.screen
	var p = b.player
	print("[ctut] start combo_tut=%d" % b.combo_tut)
	await _shot("a_start")
	for round in range(3):
		p.x = b.enemies[0].x - 90.0
		p.facing = 1
		if round < 2:
			_act("guard", true)
			await get_tree().create_timer(2.0).timeout
			if round == 0:
				await _shot("b_charged")
		else:
			# ジャストの練習：ジャストを起こしてスロー中に攻撃
			print("[ctut] just stage attacker=%s" % (b.combo_tut_attacker.cid if b.combo_tut_attacker else "-"))
			b.combo_tut_attacker.ai_t = 99.0
			p.hitstun = 0.0
			p.set_state("idle")
			b.just_feedback(p)
			await get_tree().create_timer(0.4).timeout
			await _shot("b2_justslow")
			print("[ctut] before attack state=%s just_slow=%s window=%s" % [p.state, b.just_slow, p.in_just_window()])
		_act("attack", true)
		await get_tree().process_frame
		await get_tree().process_frame
		_act("attack", false)
		_act("guard", false)
		await get_tree().create_timer(0.3).timeout
		print("[ctut] after press state=%s chain=%d/%d tut_just=%s" % [p.state, p.chain_pos, p.chain_total, b.combo_tut_just])
		await get_tree().create_timer(2.7).timeout
		print("[ctut] round %d combo_tut=%d chain_max=%d enemy_hp=%.0f/%.0f" % [round, b.combo_tut, p.charge_max(), b.enemies[0].hp, b.enemies[0].max_hp])
		if b.combo_tut < 0:
			break
	await _shot("c_clear")
	print("[ctut] done flag=%s" % Game.flags.get("combo_tut_done", false))
	get_tree().quit()
