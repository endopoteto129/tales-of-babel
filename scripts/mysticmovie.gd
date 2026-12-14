# 秘奥義の動画用（--mysticmovie、--write-movie と一緒に）：3人連続の秘奥義 → ゾーンの秘奥義
extends Node

func _ready() -> void:
	var main: Main = get_parent()
	await get_tree().create_timer(0.3).timeout
	Game.debug_setup(7, false)
	Game.flags["ovl_unlocked"] = true
	for k in ["tut_ovl", "tut_mystic", "tut_boss_stop", "tut_battle", "tut_depth_attack"]:
		Game.flags[k] = true
	main.busy = false
	main.goto("battle", {"enemies": DB.floor_data(6)["boss"], "kind": "boss"})
	await get_tree().create_timer(2.5).timeout
	var b = main.screen
	var boss: Fighter = b.enemies[0]
	b.ovl_gauge = 100.0
	b._press_overlimit()
	await get_tree().create_timer(1.2).timeout
	b.myst = 300.0
	b._press_overlimit()
	await get_tree().create_timer(10.5).timeout
	boss.hp = boss.max_hp * 0.55
	await get_tree().create_timer(5.0).timeout
	b.player.set_state("guard")
	await get_tree().create_timer(6.0).timeout
	get_tree().quit()
