# 水着の衣装の確認用： -- --swimshot
extends Node


func _ready() -> void:
	var main: Main = get_parent()
	await get_tree().create_timer(0.5).timeout
	Game.debug_setup(5, false)
	for k in DB.Tutorials.ORDER:
		Game.flags["tut_" + k] = true
	Game.flags["floor_started_5"] = true
	Game.flags["costume_swim"] = true
	main.busy = false
	main.goto("map", {})
	await get_tree().create_timer(1.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/home/claude/shots/swim_field.png")
	main.play_dialogue({"lines": [["ren", "……なんで俺まで。", "sweat"], ["nine", "レン、にあってる！", "laugh"]], "mode": "talk", "bg": "none"})
	await get_tree().create_timer(1.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/home/claude/shots/swim_talk.png")
	await get_tree().create_timer(2.0).timeout
	Game.flags["costume_swim"] = false
	for c in main.overlay.get_children():
		c.queue_free()
	main.screen._gift_scene("nine", "g_nine_bird", "竹細工の小鳥")
	await get_tree().create_timer(2.2).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/home/claude/shots/gift_scene.png")
	print("[swim] done")
	get_tree().quit()
