# 街の建物の中の確認用：扉から入って出る流れを試し、各部屋の画面を撮る
# 使い方: -- --roomtest
extends Node

func _shot(name: String) -> void:
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/home/claude/shots/room_%s.png" % name)
	print("[room] shot ", name)


func _ready() -> void:
	var main: Main = get_parent()
	await get_tree().create_timer(0.5).timeout
	Game.debug_setup(2, false)
	Game.flags["floor_started_2"] = true
	for k in DB.Tutorials.ORDER:
		Game.flags["tut_" + k] = true
	main.busy = false
	# 宿屋の扉の前に立って、上へ歩いて入る
	Game.map["pos"] = [19 * 64.0 + 32.0, 25 * 64.0 + 20.0]
	main.goto("map", {})
	await get_tree().create_timer(1.5).timeout
	await _shot("0_town_door")
	var m = main.screen
	print("[room] ch(19,23)=", m.ch(19, 23), " room=", m.room, " W=", m.W)
	m.ppos = Vector2(19 * 64.0 + 32.0, 23 * 64.0 + 40.0)
	await get_tree().create_timer(2.0).timeout
	print("[room] after door: room=", Game.map.get("room", ""), " screen room=", main.screen.room)
	await _shot("1_inn_enter")
	for rid in ["shop", "archive", "house", "tavern"]:
		Game.map["room"] = rid
		Game.map["room_pos"] = []
		main.goto("map", {"after": "door"})
		await get_tree().create_timer(1.6).timeout
		await _shot("2_" + rid)
	# 出口から出る
	var s2 = main.screen
	for y in range(s2.H):
		for x in range(s2.W):
			if s2.ch(x, y) == "D":
				s2.ppos = s2._tile_center(x, y)
	await get_tree().create_timer(2.0).timeout
	print("[room] after exit: room=", Game.map.get("room", ""), " pos=", Game.map.get("pos"))
	await _shot("3_back_in_town")
	print("[room] done")
	get_tree().quit()
