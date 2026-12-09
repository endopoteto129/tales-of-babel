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
			# コンボ中に左を倒すと、次の技の出だしで左を向く。ガードで止まる
			p.x = 640.0
			_act("guard", true)
			await get_tree().create_timer(4.0).timeout
			_act("guard", false)
			await get_tree().process_frame
			_act("guard", true)
			await _press("attack")
			_act("guard", false)
			await get_tree().create_timer(0.1).timeout
			p.facing = 1
			var f0: int = p.facing
			_act("move_left", true)
			await get_tree().create_timer(0.9).timeout
			print("[charge] turn: facing before=%d after=%d queue=%d" % [f0, p.facing, p.arte_queue.size()])
			_act("move_left", false)
			print("[charge] before guard: state=%s ground=%s" % [p.state, p.on_ground()])
			_act("guard", true)
			await get_tree().process_frame
			await get_tree().process_frame
			print("[charge] cancel by guard: state=%s queue=%d" % [p.state, p.arte_queue.size()])
			_act("guard", false)
			await get_tree().create_timer(0.3).timeout
			_act("guard", true)
			await get_tree().create_timer(4.0).timeout
			await _press("attack")
			_act("guard", false)
			await get_tree().create_timer(0.4).timeout
			await _press("dodge")
			await get_tree().process_frame
			print("[charge] cancel by dodge: state=%s dodge_t=%.2f queue=%d" % [p.state, p.dodge_t, p.arte_queue.size()])
			await get_tree().create_timer(1.2).timeout
			# 地上で：出だしの魔神剣の途中でガード
			_act("guard", true)
			await get_tree().create_timer(4.0).timeout
			await _press("attack")
			_act("guard", false)
			await get_tree().create_timer(0.08).timeout
			var st0: String = p.state
			_act("guard", true)
			await get_tree().process_frame
			await get_tree().process_frame
			print("[charge] ground cancel: before=%s ground=%s after=%s queue=%d" % [st0, p.on_ground(), p.state, p.arte_queue.size()])
			_act("guard", false)
			await get_tree().create_timer(0.6).timeout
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
	# レン以外でOVL・秘奥義
	Game.debug_setup(7, false)
	for k in DB.Tutorials.DATA:
		Game.flags["tut_" + k] = true
	main.busy = false
	main.goto("battle", {"enemies": DB.floor_data(7)["groups"][0], "kind": "battle"})
	await get_tree().create_timer(3.0).timeout
	var b2 = main.screen
	b2.switch_to(b2.skill_slots()["down"])
	await get_tree().create_timer(0.5).timeout
	b2.ovl_gauge = b2.OVL_MAX
	b2._press_overlimit()
	await get_tree().create_timer(0.3).timeout
	print("[charge] OVL by %s: ovl_t=%.1f" % [b2.player.cid, b2.ovl_t])
	b2.myst = 160.0
	await get_tree().create_timer(0.3).timeout
	await _shot("myst_gauge")
	b2.myst = b2.MYST_MAX
	b2._press_overlimit()
	await get_tree().create_timer(4.0).timeout
	print("[charge] mystic by %s done, ovl_t=%.1f link=%.0f" % [b2.player.cid if b2.player else "-", b2.ovl_t, b2.link])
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
