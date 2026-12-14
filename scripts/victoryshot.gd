# 勝利の掛け合いの見た目（--victoryshot）
extends Node

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("/home/claude/shots")
	get_viewport().get_texture().get_image().save_png("/home/claude/shots/victory_%s.png" % name)

func _ready() -> void:
	var main: Main = get_parent()
	await get_tree().create_timer(1.0).timeout
	for fl in [5, 7]:
		Game.debug_setup(fl, false)
		main.busy = false
		main.goto("battle", {"enemies": DB.floor_data(fl)["groups"][1], "kind": "normal"})
		await get_tree().create_timer(1.5).timeout
		var b = main.screen
		for e in b.enemies:
			e.hp = 0.0
			e.die(1)
		for i in 4:
			await get_tree().create_timer(1.3).timeout
			await _shot("f%d_%d" % [fl, i])
	get_tree().quit()
