# 町の確認用：第三〜六層の町に着いて、見どころ・店・門を順に試し、画面を撮る
# 使い方: -- --towntest
extends Node

var main: Main


func _shot(name: String) -> void:
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/home/claude/shots/town_%s.png" % name)
	print("[town] shot ", name)


func _wait_unlocked(m) -> void:
	var n := 0
	while is_instance_valid(m) and m.locked and n < 600:
		# 会話は進める
		var ev := InputEventAction.new()
		ev.action = "ui_accept"
		ev.pressed = true
		Input.parse_input_event(ev)
		await get_tree().create_timer(0.05).timeout
		var ev2 := InputEventAction.new()
		ev2.action = "ui_accept"
		ev2.pressed = false
		Input.parse_input_event(ev2)
		await get_tree().create_timer(0.05).timeout
		n += 1


func _ready() -> void:
	main = get_parent()
	DirAccess.make_dir_recursive_absolute("/home/claude/shots")
	await get_tree().create_timer(0.5).timeout
	var errs := 0
	for fl in [3, 4, 5, 6]:
		Game.debug_setup(fl, false)
		for k in DB.Tutorials.ORDER:
			Game.flags["tut_" + k] = true
		Game.flags["floor_started_%d" % fl] = true
		Game.init_field()
		if fl == 6:
			for gid in DB.Towns.PRESENTS:
				Game.flags["gift_" + gid] = true
		main.busy = false
		main.goto("map", {})
		await get_tree().create_timer(1.2).timeout
		var m = main.screen
		print("[town] F%d room=%s name=%s W=%d H=%d bgm=%s" % [fl, m.room, m.fm.get("name", ""), m.W, m.H, Bgm.current])
		if m.room != "town":
			errs += 1
			print("[town] ERROR not in town")
		await _shot("%d_arrive" % fl)
		var kinds := {}
		for o in m.objs:
			kinds[o["ch"]] = int(kinds.get(o["ch"], 0)) + 1
		print("[town] objs ", kinds)
		# 見どころ（コンサート）を見る
		for o in m.objs:
			if o["ch"] == "S" and o["props"].get("spot", "") == "concert":
				m.ppos = o["pos"] + Vector2(0, 50)
				m.pdir = 3
				await get_tree().create_timer(0.3).timeout
				if fl == 5:
					await _shot("5_spot")
				m._update_near()
				if m.near.is_empty():
					print("[town] ERROR concert not reachable by interact")
					errs += 1
				else:
					m.interact()
					await get_tree().create_timer(0.8).timeout
					if fl == 3:
						await _shot("%d_concert" % fl)
					await _wait_unlocked(m)
					print("[town] concert flag=", Game.flags.get("concert_%d" % fl, false))
				break
		if fl == 4:
			# 物知りの問題の小窓
			for o in m.objs:
				if o["props"].has("quiz"):
					m.ppos = o["pos"] + Vector2(0, 50)
					m.pdir = 3
					m.near = o
					m.interact()
					await get_tree().create_timer(1.0).timeout
					await _wait_unlocked_until_ask()
					await _shot("4_quiz")
					for i in range(3):
						await _wait_unlocked_until_ask()
						main.screen.get_viewport().gui_get_focus_owner().pressed.emit()
						await get_tree().create_timer(0.3).timeout
					await _wait_unlocked(m)
					print("[town] quiz done gald=", Game.gald, " open=", main.tutorial_open)
					break
			main.goto("map", {})
			await get_tree().create_timer(1.0).timeout
			m = main.screen
		# 宿屋と武器・防具屋に入って出る
		for rid in ["inn", "armory"]:
			var bd := Vector2i(-1, -1)
			for y in range(m.H):
				for x in range(m.W):
					if m.ch(x, y) == "D" and str(m.fm["objects"].get("%d,%d" % [x, y], {}).get("door", "")) == rid:
						bd = Vector2i(x, y)
			m.ppos = m._tile_center(bd.x, bd.y)
			await get_tree().create_timer(1.4).timeout
			m = main.screen
			var keeper := {}
			for o in m.objs:
				if o["ch"] in "NM":
					keeper = o
			print("[town] F%d in %s: room=%s name=%s paint=%s blocked=%s keeper=%s" % [fl, rid, m.room, m.fm.get("name", ""), m.field_paint != null, m.blocked(m.ppos), keeper.get("props", {}).get("label", "")])
			if m.room != rid or m.field_paint == null or m.blocked(m.ppos) or keeper.is_empty():
				errs += 1
				print("[town] ERROR room ", rid)
			if fl == 3 or fl == 6:
				await _shot("%d_%s" % [fl, rid])
			for y in range(m.H):
				for x in range(m.W):
					if m.ch(x, y) == "D":
						bd = Vector2i(x, y)
			m.ppos = m._tile_center(bd.x, bd.y)
			await get_tree().create_timer(1.4).timeout
			m = main.screen
			if m.room != "town" or m.blocked(m.ppos):
				errs += 1
				print("[town] ERROR back from ", rid, " room=", m.room)
		# 門から外へ、扉から町へ戻る
		var gate := Vector2i(-1, -1)
		for y in range(m.H):
			for x in range(m.W):
				if m.ch(x, y) == "D" and m.fm["objects"].get("%d,%d" % [x, y], {}).has("exit"):
					gate = Vector2i(x, y)
		m.ppos = m._tile_center(gate.x, gate.y)
		await get_tree().create_timer(1.6).timeout
		m = main.screen
		print("[town] after gate: room=", Game.map.get("room", ""), " ppos=", m.ppos)
		if m.room != "":
			errs += 1
			print("[town] ERROR gate did not exit")
		await _shot("%d_field" % fl)
		var door := Vector2i(-1, -1)
		for y in range(m.H):
			for x in range(m.W):
				if m.ch(x, y) == "D" and str(m.fm["objects"].get("%d,%d" % [x, y], {}).get("door", "")) == "town":
					door = Vector2i(x, y)
		m.ppos = m._tile_center(door.x, door.y)
		await get_tree().create_timer(1.6).timeout
		m = main.screen
		print("[town] back: room=", m.room, " ppos=", m.ppos, " tile=", m.tile_at(m.ppos), " ch=", m.ch(m.tile_at(m.ppos).x, m.tile_at(m.ppos).y))
		if m.room != "town" or m.blocked(m.ppos):
			errs += 1
			print("[town] ERROR return to town")
		await _shot("%d_back" % fl)
	main.goto("camp", {})
	await get_tree().create_timer(2.5).timeout
	await _shot("camp_gifts")
	print("[town] done errors=", errs)
	get_tree().quit()


func _wait_unlocked_until_ask() -> void:
	var n := 0
	while not main.tutorial_open and n < 100:
		var ev := InputEventAction.new()
		ev.action = "ui_accept"
		ev.pressed = true
		Input.parse_input_event(ev)
		await get_tree().create_timer(0.05).timeout
		var ev2 := InputEventAction.new()
		ev2.action = "ui_accept"
		ev2.pressed = false
		Input.parse_input_event(ev2)
		await get_tree().create_timer(0.05).timeout
		n += 1
	await get_tree().create_timer(0.4).timeout
