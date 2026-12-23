# 秘奥義の連続・ボスのOVLと秘奥義・止める技（--mysticshot）
extends Node

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("/home/claude/shots")
	get_viewport().get_texture().get_image().save_png("/home/claude/shots/myst_%s.png" % name)

func _ready() -> void:
	var main: Main = get_parent()
	await get_tree().create_timer(1.0).timeout
	Game.debug_setup(7, false)
	Game.flags["ovl_unlocked"] = true
	main.busy = false
	main.goto("battle", {"enemies": DB.floor_data(6)["boss"], "kind": "boss"})
	await get_tree().create_timer(2.0).timeout
	var b = main.screen
	var boss: Fighter = b.enemies[0]
	print("[myst] boss=%s hp=%.0f" % [boss.cid, boss.max_hp])
	# 1) 止める技
	var idx := -1
	for i in range(boss.data["attacks"].size()):
		if boss.data["attacks"][i].has("warn"):
			idx = i
	boss.ai_t = 0.0
	boss._enemy_attack(idx)
	await get_tree().create_timer(0.6).timeout
	await _shot("a_stop_warn")
	print("[myst] stop act=%s pending=%s" % [boss.act.get("name", ""), b.stop_pending() != null])
	b.use_skill_slot("left")
	await get_tree().create_timer(0.1).timeout
	print("[myst] after stop: boss_state=%s just=%s player=%s" % [boss.state, b.player.in_just_window(), b.player.cid])
	await _shot("b_stopped")
	await get_tree().create_timer(1.5).timeout
	# 2) 味方の秘奥義（3人）
	b.ovl_gauge = 100.0
	b._press_overlimit()
	await get_tree().create_timer(0.5).timeout
	b.myst = 300.0
	var hp0: float = boss.hp
	b._press_overlimit()
	for i in range(32):
		await get_tree().create_timer(0.3 if i < 8 else 0.5).timeout
		await _shot("c_%02d" % i)
	await get_tree().create_timer(2.5).timeout
	print("[myst] mystic dmg=%.0f (%.1f%%) frozen=%s" % [hp0 - boss.hp, (hp0 - boss.hp) / boss.max_hp * 100.0, b.frozen])
	# 3) ボスのOVLと秘奥義
	boss.hp = boss.max_hp * 0.55
	await get_tree().create_timer(0.5).timeout
	await _shot("d_boss_ovl")
	print("[myst] boss_ovl=%s" % [b.boss_ovl_f == boss])
	var hps: Array = b.party.map(func(p): return p.hp)
	await get_tree().create_timer(2.6).timeout
	await _shot("e_boss_windup")
	b.player.set_state("guard")
	await get_tree().create_timer(1.6).timeout
	for i in range(6):
		await get_tree().create_timer(0.55).timeout
		await _shot("f_%02d" % i)
	await get_tree().create_timer(4.0).timeout
	print("[myst] boss_ovl_after=%s frozen=%s" % [b.boss_ovl_f != null, b.frozen])
	for i in range(b.party.size()):
		print("[myst] %s hp %.0f -> %.0f / %.0f" % [b.party[i].cid, hps[i], b.party[i].hp, b.party[i].max_hp])
	get_tree().quit()
