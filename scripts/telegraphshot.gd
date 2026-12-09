# 敵の攻撃予告の確認（12-09）
# 使い方: -- --telegraphshot
extends Node


func _ready() -> void:
	var main: Main = get_parent()
	await get_tree().create_timer(0.5).timeout
	for fl in [1, 5]:
		Game.debug_setup(fl, false)
		for k in DB.Tutorials.DATA:
			Game.flags["tut_" + k] = true
		main.busy = false
		main.goto("battle", {"enemies": ["golem", "wolf"], "kind": "battle"})
		await get_tree().create_timer(2.5).timeout
		var b = main.screen
		for p in b.party:
			p.ai_t = 999.0
		var g = b.enemies[0]
		g.x = b.player.x + 220
		g.facing = -1
		g._enemy_attack(0)
		b.spawn_aoe(b.enemies[1], {"aoe": {"w": 220, "h": 140, "delay": 1.6, "hits": 1, "interval": 0.1, "shape": "pillar"}, "power": 1.0}, b.player.x - 160, 1.0, b.player.z)
		await get_tree().create_timer(0.55).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/home/claude/shots/tele_f%d.png" % fl)
	print("[tele] done")
	get_tree().quit()
