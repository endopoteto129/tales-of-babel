# 秘奥義の動画（--mysticmovie2）：アンジーとジョンの秘奥義を順に
extends Node


func _ready() -> void:
	var main: Main = get_parent()
	await get_tree().create_timer(0.3).timeout
	Game.debug_setup(7, false)
	Game.flags["ovl_unlocked"] = true
	for k in ["tut_ovl", "tut_mystic", "tut_boss_stop", "tut_battle", "tut_depth_attack", "tut_finisher"]:
		Game.flags[k] = true
	# アンジーを先頭に、ジョンを2人目に
	var order := ["angie", "john", "ren", "sona"]
	var np: Array = []
	for id in order:
		for m in Game.party:
			if m["id"] == id:
				m["active"] = true
				np.append(m)
	for m in Game.party:
		if not (m["id"] in order):
			m["active"] = false
			np.append(m)
	Game.party = np
	main.busy = false
	main.goto("battle", {"enemies": DB.floor_data(6)["boss"], "kind": "boss"})
	await get_tree().create_timer(2.2).timeout
	var b = main.screen
	for who in ["angie", "john"]:
		for f in b.party:
			if f.cid == who and f != b.player:
				b.switch_to(f, false)
		await get_tree().create_timer(1.2).timeout
		b.ovl_gauge = 100.0
		b._press_overlimit()
		await get_tree().create_timer(1.5).timeout
		b.myst = 100.0
		b._press_overlimit()
		await get_tree().create_timer(5.0).timeout
	await get_tree().create_timer(1.0).timeout
	get_tree().quit()
