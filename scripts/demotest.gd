# 体験版のテスト（--demotest）：案内画面、第二戦の開始、勝利後の画面
extends Node


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("/home/claude/shots")
	get_viewport().get_texture().get_image().save_png("/home/claude/shots/demo_%s.png" % name)


func _ready() -> void:
	var main: Main = get_parent()
	await get_tree().create_timer(1.5).timeout
	await _shot("0_title")
	main.busy = false
	main.goto("demo", {"step": 0})
	await get_tree().create_timer(1.2).timeout
	await _shot("a_intro")
	main.screen._start(1)
	await get_tree().create_timer(3.0).timeout
	var b = main.screen
	print("[demo] stage1 floor=%d combo_tut=%d party=%s" % [Game.floor_num, b.combo_tut, str(b.party.map(func(p): return p.cid))])
	await _shot("b_stage1")
	b.finish_victory()
	await get_tree().create_timer(1.2).timeout
	print("[demo] after stage1 screen=%s step=%d" % [main.screen_name, main.screen.step])
	await _shot("c_between")
	main.screen._start(2)
	await get_tree().create_timer(3.0).timeout
	b = main.screen
	var hp := 0.0
	for e in b.enemies:
		hp += e.max_hp
	print("[demo] stage2 floor=%d charge_max=%d ovl=%.0f link=%.0f enemies_hp=%.0f party=%s save_blocked=%s" % [Game.floor_num, b.player.charge_max(), b.ovl_gauge, b.link, hp, str(b.party.map(func(p): return p.cid)), Game.demo])
	for m in Game.party:
		print("[demo] slots ", m["id"], " ", m["slots"])
	await _shot("c2_gauge_full")
	b.switch_to(b.party[1])
	await get_tree().create_timer(0.25).timeout
	await _shot("c3_switch")
	b.switch_to(b.party[0])
	await get_tree().create_timer(0.8).timeout
	b.just_feedback(b.player)
	await get_tree().create_timer(0.15).timeout
	await _shot("c35_justslow")
	b.end_just_slow()
	await get_tree().create_timer(0.3).timeout
	b._press_overlimit()
	await get_tree().create_timer(1.2).timeout
	await _shot("c4_ovl")
	b.myst = 300.0
	await get_tree().create_timer(0.3).timeout
	await _shot("d_stage2_ovl")
	b.finish_victory()
	await get_tree().create_timer(1.2).timeout
	print("[demo] after stage2 screen=%s step=%d" % [main.screen_name, main.screen.step])
	await _shot("e_end")
	# 比較：本編の第六層ボス
	Game.demo = false
	Game.debug_setup(6, true)
	main.busy = false
	main.goto("battle", {"enemies": DB.floor_data(6)["boss"], "kind": "boss"})
	await get_tree().create_timer(2.0).timeout
	hp = 0.0
	for e in main.screen.enemies:
		hp += e.max_hp
	print("[demo] main-game F6 boss hp=%.0f" % hp)
	get_tree().quit()
