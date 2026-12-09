# チュートリアルの図を、実際のゲーム画面から撮って assets/tutorials/*.jpg に書き出す
# 使い方: -- --tutshots （書き出した後に --import で取り込み直す）
extends Node

const OUT := "res://assets/tutorials/"
const W := 576
const H := 324


var cur_b = null


func _cap(name: String, r: Rect2i = Rect2i(0, 0, 1280, 720)) -> void:
	if cur_b and is_instance_valid(cur_b) and cur_b.get("chat_bubble") != null:
		_quiet(cur_b)
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	r.position.x = clampi(r.position.x, 0, 1280 - r.size.x)
	r.position.y = clampi(r.position.y, 0, 720 - r.size.y)
	var sub := img.get_region(r)
	sub.resize(W, H, Image.INTERPOLATE_LANCZOS)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	sub.save_jpg(ProjectSettings.globalize_path(OUT + name + ".jpg"), 0.86)
	print("[tut] ", name)


# 人物のまわりを切り抜く（16:9）
func _around(f: Node2D, w: int = 640, dy: float = -90.0) -> Rect2i:
	var h := int(w * 9.0 / 16.0)
	var b = f.battle
	var p: Vector2 = b.world.position + (f.position + Vector2(0, dy)) * b.world.scale
	return Rect2i(int(p.x - w / 2.0), int(p.y - h / 2.0), w, h)


func _act(a: String, on: bool) -> void:
	var e = InputEventAction.new()
	e.action = a
	e.pressed = on
	Input.parse_input_event(e)


func _press(a: String) -> void:
	_act(a, true)
	await get_tree().process_frame
	await get_tree().process_frame
	_act(a, false)


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _battle(main: Main, fl: int, ids: Array, kind: String = "battle", need: String = "", setup := true) -> Node:
	if setup:
		Game.debug_setup(fl, kind == "boss")
	if need != "":
		Game.join(need)
		var act: Array = Game.active_party()
		if not act.any(func(m) -> bool: return m["id"] == need):
			act[-1]["active"] = false
			Game.member(need)["active"] = true
	for k in DB.Tutorials.ORDER:
		Game.flags["tut_" + k] = true
	main.busy = false
	main.goto("battle", {"enemies": ids, "kind": kind})
	await _wait(2.2)
	var b = main.screen
	cur_b = b
	_quiet(b)
	return b


func _freeze(b, allies := true) -> void:
	for e in b.enemies:
		e.ai_t = 99.0
	if allies:
		for m in b.party:
			if m != b.player:
				m.ai_t = 99.0


# 会話の吹き出しを消す（図に写り込まないように）
func _quiet(b) -> void:
	if is_instance_valid(b.chat_bubble):
		b.chat_bubble.queue_free()
	b.chat_t = 99.0


func _clear_overlay(main: Main) -> void:
	for c in main.overlay.get_children():
		if c != main.toast_box:
			c.queue_free()


func _ready() -> void:
	var main: Main = get_parent()
	await _wait(0.5)
	# ---- バトルの基本：攻撃・ガードため・ジャスト
	var b = await _battle(main, 2, ["wolf", "wolf"])
	_freeze(b)
	var p: Fighter = b.player
	p.x = b.enemies[0].x - 110
	p.z = b.enemies[0].z
	await _wait(0.3)
	await _press("attack")
	await _wait(0.12)
	await _cap("battle_attack")
	await _wait(1.0)
	p.tp = p.max_tp
	_act("guard", true)
	await _wait(0.15)
	await _cap("charge_0", _around(p))
	await _wait(0.5)
	await _cap("charge_1", _around(p))
	await _wait(0.6)
	await _cap("charge_2", _around(p))
	await _press("attack")
	_act("guard", false)
	await _wait(0.12)
	await _cap("charge_3", _around(p, 760))
	await _wait(1.6)
	b.just_t = b.time
	await get_tree().process_frame
	await _cap("charge_just", _around(p))
	await _wait(1.0)
	# ---- 仲間スキルと見切り
	b = await _battle(main, 3, ["oni", "oni"], "battle", "jin")
	_freeze(b)
	var oni: Fighter = b.enemies[0]
	var atks: Array = oni.data["attacks"]
	for i in range(atks.size()):
		if atks[i]["name"] == "居合":
			oni._enemy_attack(i)
	await _wait(0.25)
	await _cap("team_counter_hint", _around(oni, 720, -60))
	await _cap("team_badges", Rect2i(0, 400, 1280, 320))
	b.use_skill_slot(b.skill_dir_of("jin"))
	await _wait(0.1)
	await _cap("team_skill")
	await _wait(1.5)
	# 援護（ジャスト回避で仲間が割り込む）
	var e2: Fighter = b.enemies[1]
	b.player.dodge_at = b.time
	b.evade_t = -10.0
	b.on_evade(b.player, e2)
	await _wait(0.35)
	await _cap("team_assist")
	# ---- 共鳴秘技
	b = await _battle(main, 4, ["boss_nene"], "boss")
	_freeze(b)
	b.link = 100.0
	b.try_link()
	await _wait(1.0)
	await _cap("link")
	# ---- ブレイク
	Game.debug_setup(4, false)
	Game.floor_law = {"floor": 4, "id": "ovation", "lv": 2}
	b = await _battle(main, 4, ["golem", "soldier"], "battle", "", false)
	_freeze(b)
	var sol: Fighter = b.enemies[0]
	if sol.armor_max > 0.0:
		sol.armor = 0.0
		sol.break_t = sol.BREAK_TIME
		b.on_break(sol)
	await _wait(0.3)
	await _cap("break", _around(sol, 760, -60))
	# ---- 理の札（右上）
	await _cap("law_hud", Rect2i(640, 0, 640, 360))
	# ---- ボスの大技：跳ぶ（第一層）、ガード（第二層）
	b = await _battle(main, 1, ["boss_beast"], "boss")
	await _warn(b, "跳")
	await _wait(1.0)
	await _cap("boss_jump")
	b = await _battle(main, 2, ["boss_siren"], "boss")
	await _warn(b, "ガード")
	await _wait(1.0)
	await _cap("boss_guard")
	# ---- 床の予告（2.5D）
	if Game.battle_25d:
		var bf: Fighter = b.enemies[0]
		bf.ai_t = 99.0
		await _wait(2.5)
		var at: Dictionary = DB.DepthAttacks.LANE.duplicate(true)
		b.spawn_aoe(bf, at, b.player.x, 1.0, b.player.z)
		await _wait(0.8)
		await _cap("depth")
	# ---- オーバーリミッツと秘奥義・とどめ
	b = await _battle(main, 6, ["soldier", "gunner"])
	_freeze(b)
	b.ovl_gauge = b.OVL_MAX
	await _wait(0.3)
	await _cap("ovl_gauge", Rect2i(800, 450, 480, 270))
	b.start_ovl()
	await _wait(0.7)
	await _cap("ovl")
	b.myst = 300.0
	b.fire_mystic()
	await _wait(1.3)
	await _cap("mystic")
	await _wait(6.0)
	b = await _battle(main, 3, ["boss_oni"], "boss")
	var boss: Fighter = b.enemies[0]
	boss.hp = 5.0
	boss.take_hit(100, 10, 0, 1, 1.0, false)
	await _wait(1.5)
	await _cap("finisher")
	# ---- マップ・焚火・スキット・店
	Game.debug_setup(2, false)
	for k in DB.Tutorials.ORDER:
		Game.flags["tut_" + k] = true
	Game.flags["floor_started_2"] = true
	for fl in DB.Story.FLOORS:
		if DB.Story.FLOORS[fl].has("camp"):
			Game.flags["story_" + DB.Story.FLOORS[fl]["camp"]] = true
	main.busy = false
	main.goto("map", {})
	await _wait(1.2)
	await _cap("map")
	Game.pending_skits = ["s_first_step"]
	main.busy = false
	main.goto("map", {})
	await _wait(1.2)
	await _cap("skit")
	Game.pending_skits = []
	main.busy = false
	main.goto("camp", {})
	await _wait(1.5)
	await _cap("camp")
	Game.gald = 3000
	main.busy = false
	main.goto("shop", {})
	await _wait(2.0)
	await _cap("shop")
	var sh = main.screen
	for sid in sh.stock:
		if str(sid).begins_with("equip:w_"):
			sh._show_detail(sid)
			break
	await _wait(0.2)
	await _cap("shop_equip")
	main.busy = false
	main.goto("event", {})
	await _wait(1.5)
	await _cap("buff")
	# ---- メニュー：スキルツリー・装備・称号・隊列
	Game.debug_setup(5, false)
	for k in DB.Tutorials.ORDER:
		Game.flags["tut_" + k] = true
	Game.party[0]["sp"] = 4
	main.busy = false
	main.goto("menu", {"back": "map"})
	await _wait(0.8)
	for pair in [[3, "menu_tree"], [5, "menu_equip"], [4, "menu_titles"], [7, "formation"], [2, "menu_artes"]]:
		main.screen.tab = pair[0]
		main.screen._rebuild()
		await _wait(0.5)
		await _cap(pair[1])
	print("[tut] done")
	get_tree().quit()


func _warn(b, kind: String) -> void:
	var bf: Fighter = b.enemies[0]
	var atks: Array = bf.data["attacks"]
	for i in range(atks.size()):
		if kind in str(atks[i].get("warn", "")):
			bf._enemy_attack(i)
			return
