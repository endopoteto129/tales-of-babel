# 能動エンカウントと術技ボタンの確認：マップで剣を当てて先制、背中を取られて奇襲、戦闘で術技ボタンを押す
# 使い方: -- --enctest
extends Node


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("/home/claude/shots")
	get_viewport().get_texture().get_image().save_png("/home/claude/shots/enc_%s.png" % name)
	print("[enc] shot ", name)


func _press(action: String) -> void:
	var e = InputEventAction.new()
	e.action = action
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().process_frame
	await get_tree().process_frame
	var r = InputEventAction.new()
	r.action = action
	r.pressed = false
	Input.parse_input_event(r)


func _first_enemy(m: Node) -> Dictionary:
	for o in m.objs:
		if o["ch"] == "E" and not o["done"]:
			return o
	return {}


func _ready() -> void:
	var main: Main = get_parent()
	await get_tree().create_timer(0.5).timeout
	Game.debug_setup(1, false)
	Game.flags["floor_started_1"] = true
	for k in DB.Tutorials.ORDER:
		Game.flags["tut_" + k] = true
	main.busy = false
	main.goto("map", {})
	await get_tree().create_timer(1.2).timeout
	var m = main.screen
	# 1) 先制：敵の左に立って右を向き、剣を振る
	var o := _first_enemy(m)
	o["state"] = "idle"
	m.ppos = o["pos"] + Vector2(0, 72)
	m.pdir = 3
	m.invul = 3.0
	o["pos"] = o["pos"]
	o["stun"] = 9.0
	await get_tree().create_timer(0.3).timeout
	m._swing()
	await get_tree().create_timer(0.06).timeout
	await _shot("1_swing")
	await get_tree().create_timer(1.6).timeout
	var b = main.screen
	print("[enc] strike: screen=", b.name, " adv=", b.params.get("adv", ""), " first_strike_t=%.1f" % b.first_strike_t, " e0 hp=%.2f" % b.enemies[0].hp_ratio())
	await _shot("2_strike_battle")
	# 術技ボタン：K / L で別の術技
	await get_tree().create_timer(2.0).timeout
	var p = b.player
	p.tp = p.max_tp
	await _press("arte2")
	await get_tree().create_timer(0.05).timeout
	print("[enc] arte2 -> state=", p.state, " act=", p.act_name, " slots=", p.arte_slots)
	await get_tree().create_timer(1.2).timeout
	await _press("arte1")
	await get_tree().create_timer(0.05).timeout
	print("[enc] arte1 -> state=", p.state, " act=", p.act_name)
	# 2) 奇襲：マップに戻して、追ってきた敵に背中から触れられる
	Game.map["engage"] = ""
	main.busy = false
	main.goto("map", {"after": "door"})
	await get_tree().create_timer(0.4).timeout
	m = main.screen
	m.invul = 0.0
	o = _first_enemy(m)
	for o2 in m.objs:
		if o2 != o and o2["ch"] in "EL":
			o2["stun"] = 99.0
	m.ppos = o["pos"] + Vector2(40, 0)
	m.pdir = 2   # 右を向いている → 敵は左（背中側）
	o["state"] = "chase"
	print("[enc] before ambush: o state=", o["state"], " stun=", o["stun"], " locked=", m.locked, " invul=", m.invul)
	await get_tree().create_timer(1.0).timeout
	b = main.screen
	print("[enc] ambush: screen=", b.name, " adv=", b.get("params").get("adv", "") if b.get("params") else "-", " ambush_t=%.1f" % float(b.get("ambush_t") if b.get("ambush_t") != null else -1.0))
	await get_tree().create_timer(1.0).timeout
	await _shot("3_ambush_battle")
	print("[enc] done")
	get_tree().quit()
