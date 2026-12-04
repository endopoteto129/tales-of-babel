# 層ごとの敵の仕掛けの確認：詠唱阻止（F2）、連撃と居合（F3）、号令（F4）、分身（F4ボス）、修理（F6ボス）
# 使い方: -- --concepttest
extends Node


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("/home/claude/shots")
	get_viewport().get_texture().get_image().save_png("/home/claude/shots/con_%s.png" % name)
	print("[con] shot ", name)


func _battle(main: Main, f: int, ids: Array, kind: String, need := "") -> Node:
	Game.debug_setup(f, kind == "boss")
	if need != "":
		# その仲間を必ず連れていく（並びの最後の仲間と入れ替え）
		Game.join(need)
		var act: Array = Game.active_party()
		if not act.any(func(m) -> bool: return m["id"] == need):
			act[-1]["active"] = false
			Game.member(need)["active"] = true
	for k in DB.Tutorials.ORDER:
		Game.flags["tut_" + k] = true
	main.busy = false
	main.goto("battle", {"enemies": ids, "kind": kind})
	await get_tree().create_timer(1.6).timeout
	return main.screen


func _act(a: String, on: bool) -> void:
	var e = InputEventAction.new()
	e.action = a
	e.pressed = on
	Input.parse_input_event(e)


func _force(e: Fighter, name: String) -> void:
	var atks: Array = e.data["attacks"]
	for i in range(atks.size()):
		if atks[i]["name"] == name:
			e._enemy_attack(i)
			return
	print("[con] no attack ", name, " on ", e.cid)


func _ready() -> void:
	var main: Main = get_parent()
	await get_tree().create_timer(0.5).timeout
	# F2: 異形の呪詛を、溜め中に殴って止める
	var b = await _battle(main, 2, ["ikei"], "battle")
	var ik: Fighter = b.enemies[0]
	_force(ik, "呪詛")
	await get_tree().create_timer(0.5).timeout
	await _shot("1_cast")
	var n0 = Game.counters.get("interrupts", 0)
	for i in range(6):
		ik.take_hit(int(ik.max_hp * 0.03), 0, 0, 1, 1.0, false)
	print("[con] interrupted=", Game.counters.get("interrupts", 0) > n0, " state=", ik.state)
	# F3: 鬼の連撃と居合
	b = await _battle(main, 3, ["oni"], "battle")
	var oni: Fighter = b.enemies[0]
	_force(oni, "金棒連打")
	var hits := 0
	var last_t := -1.0
	for i in range(90):
		await get_tree().process_frame
		if oni.state == "act" and oni.act_t < last_t:
			hits += 1
		last_t = oni.act_t if oni.state == "act" else -1.0
	print("[con] oni chain restarts=", hits)
	_force(oni, "居合")
	await get_tree().create_timer(0.15).timeout
	await _shot("2_iai")
	# F4: 銃兵の号令
	b = await _battle(main, 4, ["soldier", "gunner"], "battle")
	_force(b.enemies[1], "号令")
	await get_tree().create_timer(1.2).timeout
	print("[con] rally buffs on soldier=", b.enemies[0].buffs)
	await _shot("3_rally")
	# F4ボス: ネネの分身
	b = await _battle(main, 4, ["boss_nene"], "boss")
	_force(b.enemies[0], "影分身")
	await get_tree().create_timer(1.2).timeout
	print("[con] nene enemies=", b.enemies.size(), " clones alive=", b.enemies.filter(func(e) -> bool: return e.alive() and e.data.get("clone", false)).size())
	await _shot("4_clones")
	# F6ボス: 工兵の修理
	b = await _battle(main, 6, ["boss_zone", "engineer", "gunner"], "boss")
	var z: Fighter = b.enemies[0]
	z.armor = z.armor_max * 0.2
	var before: float = z.armor
	_force(b.enemies[1], "緊急修理")
	for p in b.party:
		p.ai_t = 99.0
	await get_tree().create_timer(2.0).timeout
	print("[con] zone armor %.0f -> %.0f (max %.0f)" % [before, z.armor, z.armor_max])
	await _shot("5_repair")
	# 仲間スキル：十字キー。居合（光る斬撃）の溜め中にジンのスキル → 見切り
	b = await _battle(main, 3, ["oni", "oni"], "battle", "jin")
	print("[con] slots=", b.skill_slots().keys().map(func(k) -> String: return k + ":" + b.skill_slots()[k].cid))
	var oni2: Fighter = b.enemies[0]
	_force(oni2, "居合")
	await get_tree().create_timer(0.2).timeout
	await _shot("6_counter_hint")
	var jd: String = b.skill_dir_of("jin")
	_act("skill_" + jd, true)
	await get_tree().process_frame
	_act("skill_" + jd, false)
	await get_tree().create_timer(0.08).timeout
	await _shot("6b_skill_focus")
	print("[con] counter=", b.counter_count, " player=", b.player.cid, " oni state=", oni2.state, " break=", oni2.break_t)
	await get_tree().create_timer(0.6).timeout
	await _shot("6c_after")
	_act("skill_" + jd, true)
	await get_tree().process_frame
	_act("skill_" + jd, false)
	await get_tree().create_timer(0.2).timeout
	print("[con] cooldown left=%.1f" % b.skill_ready_in("jin"))
	_act("skill_up", true)
	await get_tree().process_frame
	_act("skill_up", false)
	await get_tree().create_timer(0.3).timeout
	print("[con] back to ren=", b.player.cid == "ren")
	# 詠唱（呪詛）はアンジーの封魔陣で止まる
	b = await _battle(main, 2, ["ikei"], "battle", "angie")
	_force(b.enemies[0], "呪詛")
	await get_tree().create_timer(0.3).timeout
	b.use_skill_slot(b.skill_dir_of("angie"))
	await get_tree().create_timer(0.2).timeout
	print("[con] angie counter=", b.counter_count, " ikei state=", b.enemies[0].state)
	# リザルト：助けてくれた仲間とEXPの伸び
	b = await _battle(main, 5, ["book", "book"], "battle")
	b.helps = {}
	b.dealt = {"angie": 300, "sona": 120}
	Game.party[0]["exp"] = Game.exp_to_next(Game.party[0]["level"]) - 5
	for e in b.enemies:
		e.hp = 1.0
		e.take_hit(5, 0, 0, 1, 1.0, false)
	await get_tree().create_timer(3.2).timeout
	await _shot("9_results")
	# メニューの仲間一覧（5人以上で2段）
	Game.debug_setup(7, false)
	main.busy = false
	main.goto("menu", {})
	await get_tree().create_timer(1.0).timeout
	print("[con] party size=", Game.party.size())
	await _shot("10_menu_party")
	print("[con] done")
	get_tree().quit()
