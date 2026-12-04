# 能動エンカウントと術技ボタンの確認：マップで剣を当てて先制、背中を取られて奇襲、戦闘で術技ボタンを押す
# 使い方: -- --enctest
extends Node


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("/home/claude/shots")
	get_viewport().get_texture().get_image().save_png("/home/claude/shots/enc_%s.png" % name)
	print("[enc] shot ", name)


func _act(a: String, on: bool) -> void:
	var e = InputEventAction.new()
	e.action = a
	e.pressed = on
	Input.parse_input_event(e)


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
	# ガードため：ガードを押し続けて段階をため、攻撃でスロット1〜段階数を続けて放つ
	await get_tree().create_timer(2.0).timeout
	var p = b.player
	for e in b.enemies:
		e.ai_t = 99.0
	p.tp = p.max_tp
	_act("guard", true)
	await get_tree().create_timer(0.7).timeout
	print("[enc] charge after 0.7s: stage=", p.charge_stage(), " max=", p.charge_max(), " state=", p.state)
	await _shot("2b_charge1")
	await _press("attack")
	_act("guard", false)
	await get_tree().create_timer(0.05).timeout
	print("[enc] stage1 fire -> state=", p.state, " act=", p.act_name, " queue=", p.arte_queue)
	await get_tree().create_timer(1.4).timeout
	p.tp = p.max_tp
	_act("guard", true)
	await get_tree().create_timer(1.4).timeout
	await _shot("2c_charge2")
	print("[enc] charge after 1.4s: stage=", p.charge_stage())
	await _press("attack")
	_act("guard", false)
	var names: Array = []
	for i in range(40):
		await get_tree().create_timer(0.05).timeout
		if p.act_name != "" and (names.is_empty() or names[-1] != p.act_name):
			names.append(p.act_name)
	print("[enc] stage2 chain -> ", names, " slots=", p.arte_slots)
	# ジャストの直後の攻撃は最大段階
	await get_tree().create_timer(0.8).timeout
	p.tp = p.max_tp
	b.just_t = b.time
	await get_tree().process_frame
	await _shot("2d_just_max")
	await _press("attack")
	names = []
	for i in range(40):
		await get_tree().create_timer(0.05).timeout
		if p.act_name != "" and (names.is_empty() or names[-1] != p.act_name):
			names.append(p.act_name)
	print("[enc] just -> ", names)
	# 援護：ジャスト回避で仲間が割り込む／ピンチでかばう（F1は仲間がいないので、F2で試す）
	Game.debug_setup(4, false)
	for k in DB.Tutorials.ORDER:
		Game.flags["tut_" + k] = true
	main.busy = false
	main.goto("battle", {"enemies": ["soldier", "soldier"], "kind": "battle"})
	await get_tree().create_timer(2.2).timeout
	b = main.screen
	p = b.player
	var e: Fighter = b.enemies[0]
	p.dodge_at = b.time
	p.invul = 0.3
	b.on_evade(p, e)
	await get_tree().create_timer(0.15).timeout
	await _shot("4_assist")
	print("[enc] assist after evade: count=", b.assist_count, " helper=", b.last_helper, " e hp=%.2f state=%s" % [e.hp_ratio(), e.state])
	await get_tree().create_timer(1.0).timeout
	p.invul = 0.0
	p.hp = p.max_hp * 0.2
	b.apply_hit(e, p, {"power": 4.0, "knock": 100.0}, 4.0, false)
	await get_tree().create_timer(0.1).timeout
	await _shot("5_cover")
	print("[enc] cover: count=", b.assist_count, " covers_left=", b.covers_left, " ren hp=%.2f" % p.hp_ratio())
	# 仲間スキル：十字キーで仲間が即座に動き、操作もその仲間へ
	await get_tree().create_timer(1.0).timeout
	p.hp = p.max_hp
	p.tp = p.max_tp
	b.player_target = e
	p.x = e.x - 80
	p.facing = 1
	await _press("attack")
	await get_tree().create_timer(0.25).timeout
	print("[enc] before switch: ren state=", p.state, " hit_any=", p.act_hit_any)
	await _press("skill_left")
	await get_tree().create_timer(0.1).timeout
	await _shot("6_switch")
	print("[enc] after switch: player=", b.player.cid, " is_player=", b.player.is_player, " ren is_player=", p.is_player, " skills=", b.skill_uses)
	var p2 = b.player
	p2.tp = p2.max_tp
	await get_tree().create_timer(0.6).timeout
	await _shot("6b_switch_later")
	_act("guard", true)
	await get_tree().create_timer(0.7).timeout
	await _press("attack")
	_act("guard", false)
	await get_tree().create_timer(0.05).timeout
	print("[enc] new player arte1 -> state=", p2.state, " act=", p2.act_name, " cast=", p2.cast_id)
	# 2) 奇襲：マップに戻して、追ってきた敵に背中から触れられる
	Game.debug_setup(1, false)
	Game.flags["floor_started_1"] = true
	for k in DB.Tutorials.ORDER:
		Game.flags["tut_" + k] = true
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
	# 格下の雑魚1体は先制の一撃で倒れる（戦闘に入らない）
	Game.debug_setup(1, false)
	Game.flags["floor_started_1"] = true
	for k in DB.Tutorials.ORDER:
		Game.flags["tut_" + k] = true
	Game.party[0]["level"] = 10
	Game.map["engage"] = ""
	main.busy = false
	main.goto("map", {"after": "door"})
	await get_tree().create_timer(0.6).timeout
	m = main.screen
	var single: Dictionary = {}
	for o3 in m.objs:
		if o3["ch"] == "E" and not o3["done"] and o3["props"].get("g", []).size() == 1:
			single = o3
		elif o3["ch"] in "EL":
			o3["stun"] = 99.0
	if not single.is_empty():
		single["state"] = "idle"
		single["stun"] = 9.0
		m.ppos = single["pos"] + Vector2(0, 60)
		m.pdir = 3
		var g0: int = Game.gald
		m._swing()
		await get_tree().create_timer(0.5).timeout
		print("[enc] one-shot: done=", single["done"], " screen=", main.screen.name, " gald+", Game.gald - g0)
		await _shot("7_oneshot_map")
	print("[enc] done")
	get_tree().quit()
