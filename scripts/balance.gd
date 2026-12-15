# バランス確認：各層をデバッグジャンプと同じ想定状態にして、雑魚・強敵・ボスをAI同士で戦わせる
extends Node


func _ready() -> void:
	_run()


func _run() -> void:
	var main: Main = get_parent()
	Engine.time_scale = 4.0
	var floors: Array = [1, 2, 3, 4, 5, 6, 7]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--floors="):
			floors = Array(a.substr(9).split(",")).map(func(x) -> int: return int(x))
	if "--laws" in OS.get_cmdline_user_args():
		await _law_test(main, floors)
		get_tree().quit()
		return
	if "--bossclock" in OS.get_cmdline_user_args():
		await _boss_clock(main, floors)
		get_tree().quit()
		return
	if "--mystic" in OS.get_cmdline_user_args():
		await _mystic_test(main, floors)
		get_tree().quit()
		return
	for f in floors:
		var fd: Dictionary = DB.floor_data(f)
		var fights: Array = []
		for g in fd["groups"]:
			fights.append([g, "battle", false])
		fights.append([fd["elites"][0], "elite", false])
		fights.append([fd["boss"], "boss", true])
		if "--boss-only" in OS.get_cmdline_user_args():
			fights = [fights[-1]]
		for fi in fights:
			Game.debug_setup(f, fi[2])
			if fi[2]:
				Game._debug_apply_story(DB.Story.FLOORS[f]["boss_pre"])
			if not fi[2]:
				Game._debug_apply_story(DB.Story.FLOORS[f]["intro"])
				for m in Game.party:
					m["level"] = Game.EXPECTED_LV_START[f - 1]
				Game.full_heal_party()
				var vs: Array = DB.FloorLaws.DATA[f]["variants"]
				Game.set_floor_law(vs[randi() % vs.size()]["id"], 1)
			main.busy = false
			main.goto("battle", {"enemies": fi[0], "kind": fi[1]})
			await get_tree().create_timer(1.0).timeout
			var b: Node = main.screen
			if b.get("player"):
				b.player.is_player = false
				b.gauge_probe = true
			var t := 0.0
			var limit = 180.0 if fi[1] == "boss" else 60.0
			while t < limit:
				await get_tree().create_timer(1.0).timeout
				t += 1.0
				if not is_instance_valid(b) or b.get("ended"):
					break
			if is_instance_valid(b) and b.get("party"):
				var alive_e: int = b.enemies.filter(func(e) -> bool: return e.alive()).size()
				var alive_p: int = b.party.filter(func(p) -> bool: return p.alive()).size()
				var hp_sum := 0.0
				for p in b.party:
					hp_sum += p.hp_ratio() if p.alive() else 0.0
				var res = "WIN" if alive_e == 0 else ("LOSE" if alive_p == 0 else "TIMEOUT")
				if alive_e > 0:
					res += "(敵HP%.0f%%)" % (b.enemies.filter(func(e) -> bool: return e.alive())[0].hp_ratio() * 100.0)
				print("[balance] F%d %-6s %-40s %s t=%d party=%d/%d hp=%.2f lv=%d 絆%d回 OVL%d回" % [f, fi[1], str(fi[0]), res, t, alive_p, b.party.size(), hp_sum / b.party.size(), Game.party[0]["level"], b.link_fills, b.ovl_fills])
	print("[balance] done")
	get_tree().quit()


# 各層の理を1つずつ宿してボスと戦わせ、理が働いた回数と結果を表示する
func _law_test(main: Main, floors: Array) -> void:
	for f in floors:
		var vlist: Array = DB.FloorLaws.DATA[f]["variants"]
		if "--nolaw" in OS.get_cmdline_user_args():
			vlist = [{"id": "none"}, {"id": "none"}, {"id": "none"}]
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--only="):
				vlist = vlist.filter(func(x) -> bool: return x["id"] == a.substr(7))
		for v in vlist:
			Game.debug_law = v["id"]
			Game.debug_setup(f, true)
			Game._debug_apply_story(DB.Story.FLOORS[f]["boss_pre"])
			main.busy = false
			main.goto("battle", {"enemies": DB.floor_data(f)["boss"], "kind": "boss"})
			await get_tree().create_timer(1.0).timeout
			var b: Node = main.screen
			b.player.is_player = false
			var t := 0.0
			while t < 150.0:
				await get_tree().create_timer(1.0).timeout
				t += 1.0
				if not is_instance_valid(b) or b.get("ended"):
					break
				if "--trace" in OS.get_cmdline_user_args() and int(t) % 4 == 0:
					var hs: Array = b.party.map(func(p) -> String: return "%s%.0f%s" % [p.cid, p.hp_ratio() * 100, "" if p.alive() else "x"])
					print("[trace] t=%d boss=%.0f%% phase=%d %s" % [t, b.enemies[0].hp_ratio() * 100, b.enemies[0].phase, " ".join(hs)])
				if t == 12.0 and "--lawshots" in OS.get_cmdline_user_args():
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png("/home/claude/shots/law_%s.png" % v["id"])
			if is_instance_valid(b) and b.get("party"):
				var alive_e: int = b.enemies.filter(func(e) -> bool: return e.alive()).size()
				var alive_p: int = b.party.filter(func(p) -> bool: return p.alive()).size()
				var res = "WIN" if alive_e == 0 else ("LOSE" if alive_p == 0 else "TIMEOUT")
				print("[law] F%d %-10s lv%d %s t=%d party=%d/%d fired=%d" % [f, v["id"], b.law.lv if b.law.active else 0, res, t, alive_p, b.party.size(), b.law.fired])
	Game.debug_law = ""


# 各層のボスに秘奥義（単独・2人・3人）を撃ち、削れたHPの割合を表示する
func _mystic_test(main: Main, floors: Array) -> void:
	for f in floors:
		for level in [1, 2, 3]:
			Game.debug_setup(f, true)
			main.busy = false
			main.goto("battle", {"enemies": [DB.floor_data(f)["boss"][0]], "kind": "boss"})
			await get_tree().create_timer(1.5).timeout
			var b: Node = main.screen
			var boss: Fighter = b.enemies[0]
			for p in b.party:
				if p == b.player:
					continue
				p.atk *= 0.0001  # 仲間の通常攻撃を除外して秘奥義の分だけ測る
				p.matk *= 0.0001
			var before: float = boss.hp
			b.start_ovl()
			b.myst = level * 100.0
			b.fire_mystic()
			await get_tree().create_timer(12.0).timeout
			print("[mystic] F%d level=%d boss=%s dealt=%.1f%% of max hp" % [f, level, boss.cid, (before - boss.hp) / boss.max_hp * 100.0])


# ボスの硬さの確認（12-15）：同じ乱数の種で何戦も回し、勝率と決着までの時間を出す。
# 操作キャラはAIのまま、3秒ごとにフルチャージの術技コンボを撃つ（ジャストを取れる人の想定）
func _boss_clock(main: Main, floors: Array) -> void:
	var runs := 4
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--runs="):
			runs = int(a.substr(7))
	for f in floors:
		var times: Array = []
		var wins := 0
		var hp_left: Array = []
		for r in range(runs):
			seed(1000 + r)
			Game.debug_setup(f, true)
			Game._debug_apply_story(DB.Story.FLOORS[f]["boss_pre"])
			main.busy = false
			main.goto("battle", {"enemies": DB.floor_data(f)["boss"], "kind": "boss"})
			await get_tree().create_timer(1.0).timeout
			var b: Node = main.screen
			b.player.is_player = false
			b.gauge_probe = true
			var t := 0.0
			var limit := 300.0
			var next_fire := 3.0
			while t < limit:
				await get_tree().create_timer(0.5).timeout
				t += 0.5
				if not is_instance_valid(b) or b.ended:
					break
				if t >= next_fire and b.player.alive() and b.player.state in ["idle", "move"] and not b.frozen:
					next_fire = t + 3.0
					b.player.fire_charge(b.player.charge_max())
			var alive_e: int = b.enemies.filter(func(e) -> bool: return e.alive()).size()
			var alive_p: int = b.party.filter(func(p) -> bool: return p.alive()).size()
			if alive_e == 0:
				wins += 1
				times.append(t)
			else:
				var be = b.enemies.filter(func(e) -> bool: return e.alive())[0]
				hp_left.append(be.hp_ratio())
			print("[bossclock] F%d run%d %s t=%d party=%d/%d" % [f, r, "WIN" if alive_e == 0 else ("LOSE" if alive_p == 0 else "TIMEOUT"), t, alive_p, b.party.size()])
		var avg: float = 0.0 if times.is_empty() else times.reduce(func(x, y): return x + y, 0.0) / times.size()
		print("[bossclock] F%d wins=%d/%d avg_win_t=%.0fs left=%s" % [f, wins, runs, avg, str(hp_left)])
