# 開いた門の確認： -- --gateshot（第二〜六層で、門の前を閉じた状態と開いた状態で撮る）
extends Node


func _ready() -> void:
	var main: Main = get_parent()
	await get_tree().create_timer(0.5).timeout
	for fl in [2, 3, 4, 5, 6]:
		for open in [false, true]:
			Game.debug_setup(fl, false)
			for k in DB.Tutorials.ORDER:
				Game.flags["tut_" + k] = true
			Game.flags["floor_started_%d" % fl] = true
			var mid: String = DB.Story.FLOORS[fl]["mid"]
			Game.flags["story_" + mid] = open
			main.busy = false
			main.goto("map", {})
			await get_tree().create_timer(1.0).timeout
			var s = main.screen
			var sum := Vector2.ZERO
			var n := 0
			for y in range(s.H):
				for x in range(s.W):
					if s.ch(x, y) == "+":
						sum += s._tile_center(x, y)
						n += 1
			s.locked = true
			s.ppos = sum / n + Vector2(0, 260)
			s._update_cam(true)
			await get_tree().create_timer(0.4).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("/home/claude/shots/gate_f%d_%s.png" % [fl, "open" if open else "closed"])
	print("[gate] done")
	get_tree().quit()
