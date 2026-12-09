# 宿の台所と焚火の画面を撮る（--kitchenshot）
extends Node


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("/home/claude/shots")
	get_viewport().get_texture().get_image().save_png("/home/claude/shots/%s.png" % name)


func _ready() -> void:
	var main: Main = get_parent()
	await get_tree().create_timer(0.5).timeout
	Game.debug_setup(3, false)
	for k in DB.Tutorials.DATA:
		Game.flags["tut_" + k] = true
	main.busy = false
	main.goto("camp", {"mode": "kitchen"})
	await get_tree().create_timer(1.5).timeout
	await _shot("kitchen")
	main.busy = false
	Game.flags["story_" + str(DB.Story.FLOORS.get(3, {}).get("camp", "x"))] = true
	main.goto("camp", {})
	await get_tree().create_timer(1.5).timeout
	await _shot("camp")
	get_tree().quit()
