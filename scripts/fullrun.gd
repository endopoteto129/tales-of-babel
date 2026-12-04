# 第一層から頂上まで、実際の画面の流れで通す確認： -- --fullrun
# 会話は決定キーで送り、地図では町の門→中盤の地点→ボスの順に移動、戦闘は相手の HP を減らして決着させる
extends Node

var main: Main
var log_lines: Array = []
var seen_flags := {}
var last_screen := ""
var last_room := "?"
var t_floor := 0.0
var errors: Array = []
var ovl_seen := false


func _log(s: String) -> void:
	print("[full] ", s)
	log_lines.append(s)


func _press() -> void:
	var ev := InputEventAction.new()
	ev.action = "ui_accept"
	ev.pressed = true
	Input.parse_input_event(ev)
	await get_tree().process_frame
	var ev2 := InputEventAction.new()
	ev2.action = "ui_accept"
	ev2.pressed = false
	Input.parse_input_event(ev2)


func _ready() -> void:
	main = get_parent()
	await get_tree().create_timer(0.5).timeout
	Engine.time_scale = 2.0
	var start := 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--from="):
			start = int(a.substr(7))
	Game.debug_setup(start, false)
	Game.flags.erase("floor_started_%d" % start)
	Game.init_field()
	for k in DB.Tutorials.ORDER:
		Game.flags["tut_" + k] = true
	for k in Game.flags:
		seen_flags[k] = true
	main.busy = false
	main.goto("map", {"new_floor": true})
	var fl := start
	var total := 0.0
	while total < 1500.0:
		await get_tree().create_timer(0.12).timeout
		total += 0.12 * Engine.time_scale
		t_floor += 0.12 * Engine.time_scale
		for k in Game.flags.keys():
			if not seen_flags.has(k):
				seen_flags[k] = true
				if str(k).begins_with("story_") or str(k).begins_with("duel_") or k == "ovl_unlocked" or k == "link_unlocked":
					_log("F%d flag %s" % [Game.floor_num, k])
		if Game.floor_num != fl:
			_log("---- F%d -> F%d (%.0fs)" % [fl, Game.floor_num, t_floor])
			fl = Game.floor_num
			t_floor = 0.0
		if int(t_floor / 30.0) != int((t_floor - 0.12 * Engine.time_scale) / 30.0):
			var sc = main.screen
			_log("  .. F%d t=%.0f screen=%s room=%s locked=%s overlay=%d gate=%s" % [Game.floor_num, t_floor, main.screen_name, Game.map.get("room", ""), sc.get("locked"), main.overlay.get_child_count(), sc.gate_open() if sc.has_method("gate_open") else "-"])
		if t_floor > 400.0:
			errors.append("F%d timeout" % fl)
			_log("TIMEOUT on F%d screen=%s room=%s" % [fl, main.screen_name, Game.map.get("room", "")])
			break
		var sn: String = main.screen_name
		if sn != last_screen:
			_log("F%d screen %s" % [Game.floor_num, sn])
			last_screen = sn
		if sn == "ending":
			_log("reached ending")
			break
		if sn == "gameover":
			errors.append("gameover on F%d" % fl)
			break
		# 会話・選択肢・チュートリアルは決定キーで進める
		var overlay_busy := false
		for c in main.overlay.get_children():
			if c.get_script() != null and str(c.get_script().resource_path).ends_with("dialogue.gd"):
				overlay_busy = true
		if overlay_busy or main.tutorial_open:
			await _press()
			continue
		var s = main.screen
		if sn == "battle":
			_battle(s)
			continue
		if sn == "map":
			var room := str(Game.map.get("room", ""))
			if room != last_room:
				_log("F%d room '%s'" % [Game.floor_num, room])
				last_room = room
			if s.locked:
				await _press()
				continue
			_walk(s, room)
			continue
		# そのほかの画面（焚火・店・イベント）は決定キー
		await _press()
	_log("errors=%s" % [errors])
	print("[full] done errors=", errors.size())
	get_tree().quit()


func _battle(b) -> void:
	for p in b.party:
		p.invul = 99.0
		if p.alive():
			p.hp = p.max_hp
	if b.ended:
		b.set_meta("end_wait", float(b.get_meta("end_wait", 0.0)) + 0.12)
		if float(b.get_meta("end_wait")) > 2.5 and not b.get_meta("finished", false):
			b.set_meta("finished", true)
			b.finish_victory()
		return
	if not b.started or b.paused or b.frozen:
		return
	b.set_meta("bt", float(b.get_meta("bt", 0.0)) + 0.12)
	if float(b.get_meta("bt")) < 1.0:
		return
	if b.kind == "story":
		for e in b.enemies:
			e.hp = e.max_hp * 0.4
		b._check_end()
		_log("F%d story battle stopped" % Game.floor_num)
		return
	# 第五層のボス：OVLの場面を通す
	if b.kind == "boss" and Game.floor_num == 5 and not Game.flags.get("ovl_unlocked", false):
		for e in b.enemies:
			if e.data.get("boss", false):
				e.hp = e.max_hp * 0.55
		return
	for e in b.enemies:
		if e.alive():
			e.hp = 0.0
			e.die(1)
	b._check_end()
	_log("F%d battle won kind=%s" % [Game.floor_num, b.kind])


func _walk(s, room: String) -> void:
	if room == "town":
		for y in range(s.H):
			for x in range(s.W):
				if s.ch(x, y) == "D" and s.fm["objects"].get("%d,%d" % [x, y], {}).has("exit"):
					s.ppos = s._tile_center(x, y)
					return
		errors.append("F%d town without exit" % Game.floor_num)
		return
	if room != "":
		for y in range(s.H):
			for x in range(s.W):
				if s.ch(x, y) == "D":
					s.ppos = s._tile_center(x, y)
		return
	if not s.gate_open():
		for y in range(s.H):
			var x: int = s.rows[y].find("G")
			if x >= 0:
				s.ppos = s._tile_center(x, y)
				return
		# G の無い層は、閉じた門に触れる
		for y in range(s.H):
			var x2: int = s.rows[y].find("+")
			if x2 >= 0:
				for d in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
					if not s.solid(x2 + d.x, y + d.y):
						s.ppos = s._tile_center(x2 + d.x, y + d.y)
						return
		if not errors.has("F%d no mid trigger" % Game.floor_num):
			errors.append("F%d no mid trigger" % Game.floor_num)
		if not s.boss_obj.is_empty():
			s.ppos = s.boss_obj["pos"] + Vector2(0, 70)
		return
	if not s.boss_obj.is_empty():
		s.ppos = s.boss_obj["pos"] + Vector2(0, 70)
