# 仲間コール：敵の大技の頭上に合図（印）が出る。L1 で仲間を並べ、同じ印の仲間を呼ぶと技を止めてくれる。
# 二人技：ギリギリで避けると、仲間の誰か1人がランダムで反撃に入る。△ でその仲間との二人技。
# 見るゲージは体力だけ。AG・ブースト・ブレイクゲージは使わない。
class_name CallMode
extends Node

const BUTTONS := [["john", "attack", "□"], ["angie", "arte", "△"], ["sona", "call_right", "○"]]
const COOL := 7.0          # 呼んだ仲間がもう一度来られるまで（止められたら短くなる）
const COOL_OK := 3.5
const OPEN_T := 1.8        # 仲間が並んでいる時間（実時間）
const PAIR_T := 1.7        # 二人技の受付（実時間）
const BIG_STOPS := 2       # 大きな敵は、この回数止めると倒れて総攻撃

var battle: Node3D
var open := false
var open_t := 0.0
var shut_t := 0.0
var cool := {}             # 仲間ごとの残り時間
var stops := {}            # 敵ごとの止めた回数
var pair: Fighter          # 二人技の相手
var pair_e: Enemy
var pair_t := 0.0
var last_pair := ""
var hinted := 0
# レン1人の物語のバトル：呼べるのはポッツだけ。合図はすべてポッツの印になり、L1 を押すとすぐ来る
var solo: Creature
var solo_home := Vector3.ZERO
var solo_tw: Tween
const POTS_COL := Color(0.25, 0.85, 0.9)
var stats := {"calls": 0, "stops": 0, "wrong": 0, "rushes": 0, "just": 0, "pairs": 0}
var _bot_t := 0.0
var cam_e: Enemy           # カメラを向ける相手（呼んだ直後だけ）
var cam_t := 0.0
var rush_dir := Vector3.ZERO   # 総攻撃の間のカメラの向き（敵→操作キャラ側。4人の並びに合わせて固定）
var cam_side := 1.0

var sign_box: Control
var sign_mark: Mark
var menu: Control
var tiles := {}
var pair_lbl: RichTextLabel
var say_lbl: Label
var say_t := 0.0

# 印：拳＝ジョン、星＝アンジー、照準＝ソナ
class Mark extends Control:
	var who := "john"
	var ink := Color.WHITE
	var hole := UiKit.CRIMSON
	func _draw() -> void:
		var r := size.x * 0.5
		var c := Vector2(r, r)
		match who:
			"john":
				var b := StyleBoxFlat.new()
				b.bg_color = ink
				b.set_corner_radius_all(int(r * 0.3))
				draw_style_box(b, Rect2(c + Vector2(-0.72, -0.6) * r, Vector2(1.44, 1.2) * r))
				for k in 3:
					var x: float = c.x + (-0.36 + k * 0.36) * r
					draw_line(Vector2(x, c.y - 0.6 * r), Vector2(x, c.y + 0.02 * r), hole, r * 0.1)
				draw_line(c + Vector2(-0.72, 0.1) * r, c + Vector2(0.2, 0.1) * r, hole, r * 0.1)
			"angie":
				var pts := PackedVector2Array()
				for k in 10:
					var a := -PI * 0.5 + k * PI / 5.0
					pts.append(c + Vector2(cos(a), sin(a)) * r * (0.86 if k % 2 == 0 else 0.36))
				draw_colored_polygon(pts, ink)
			"pots":   # 一つ目
				draw_arc(c, r * 0.68, 0.0, TAU, 32, ink, r * 0.2, true)
				draw_circle(c, r * 0.34, ink)
			"sona":
				draw_arc(c, r * 0.52, 0.0, TAU, 32, ink, r * 0.17, true)
				for k in 4:
					var d := Vector2.RIGHT.rotated(k * PI * 0.5)
					draw_line(c + d * r * 0.3, c + d * r * 0.9, ink, r * 0.17, true)

func setup(b: Node3D) -> CallMode:
	battle = b
	if not InputMap.has_action("call_right"):
		InputMap.add_action("call_right")
		var j := InputEventJoypadButton.new(); j.button_index = JOY_BUTTON_B
		InputMap.action_add_event("call_right", j)
		var k := InputEventKey.new(); k.physical_keycode = KEY_L
		InputMap.action_add_event("call_right", k)
	return self

func _ready() -> void:
	var root: Control = battle.hud.root
	# 敵の頭上の合図
	sign_box = Control.new()
	sign_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := Polygon2D.new()
	bg.polygon = PackedVector2Array([Vector2(-34, -38), Vector2(46, -38), Vector2(34, 32), Vector2(10, 32), Vector2(-2, 48), Vector2(-12, 32), Vector2(-46, 32)])
	bg.color = Color(0.95, 0.16, 0.24)
	var rim := Polygon2D.new()
	rim.polygon = PackedVector2Array([Vector2(-37, -42), Vector2(51, -42), Vector2(37, 36), Vector2(12, 36), Vector2(-2, 55), Vector2(-14, 36), Vector2(-51, 36)])
	rim.color = UiKit.CREAM
	sign_box.add_child(rim)
	sign_box.add_child(bg)
	sign_mark = Mark.new()
	sign_mark.size = Vector2(56, 56)
	sign_mark.position = Vector2(-28, -31)
	sign_mark.hole = bg.color
	sign_box.add_child(sign_mark)
	sign_box.visible = false
	root.add_child(sign_box)
	# L1 で並ぶ仲間
	menu = Control.new()
	menu.anchor_left = 0.5; menu.anchor_right = 0.5; menu.anchor_top = 1.0; menu.anchor_bottom = 1.0
	menu.position = Vector2(0, -190)
	menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(menu)
	for i in 3:
		var cid: String = BUTTONS[i][0]
		var col: Color = battle.D.CHARS[cid].color
		var t := Control.new()
		t.position = Vector2(-258 + i * 176, 0)
		t.pivot_offset = Vector2(80, 50)
		menu.add_child(t)
		var edge := Polygon2D.new()
		edge.polygon = PackedVector2Array([Vector2(17, -6), Vector2(170, -6), Vector2(145, 106), Vector2(-8, 106)])
		edge.color = UiKit.INK
		t.add_child(edge)
		var tex := load("res://assets/ui/portraits/%s.png" % cid) as Texture2D
		var face := UiKit.face_tile(tex, Vector2(162, 100), col)
		UiKit.set_face(face, cid, tex, col)
		t.add_child(face)
		var plate := Polygon2D.new()
		plate.polygon = PackedVector2Array([Vector2(110, -20), Vector2(162, -20), Vector2(152, 28), Vector2(100, 28)])
		plate.color = Color(0.95, 0.16, 0.24)
		t.add_child(plate)
		var m := Mark.new()
		m.who = cid
		m.hole = plate.color
		m.size = Vector2(38, 38)
		m.position = Vector2(112, -15)
		t.add_child(m)
		var btn := TextureRect.new()
		btn.texture = load("res://assets/ui/btn_%s.png" % {"□": "square", "△": "triangle", "○": "circle"}[BUTTONS[i][2]])
		btn.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		btn.size = Vector2(44, 44)
		btn.position = Vector2(-4, 74)
		t.add_child(btn)
		tiles[cid] = {"root": t, "edge": edge, "face": face}
	menu.visible = false
	# 「止めた！」の知らせ（画面の上のほう、中央）
	say_lbl = UiKit.use(battle.hud._lbl("", 40, UiKit.GOLD.lightened(0.2), 10), UiKit.title_font())
	say_lbl.anchor_left = 0.5; say_lbl.anchor_right = 0.5
	say_lbl.position = Vector2(-450, 176)   # 左上の掛け合いの枠より下
	say_lbl.custom_minimum_size = Vector2(900, 0)
	say_lbl.pivot_offset = Vector2(450, 28)
	say_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(say_lbl)
	# 二人技の受付
	pair_lbl = RichTextLabel.new()
	pair_lbl.bbcode_enabled = true
	pair_lbl.fit_content = true
	pair_lbl.scroll_active = false
	pair_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	pair_lbl.custom_minimum_size = Vector2(700, 0)
	pair_lbl.add_theme_font_override("normal_font", UiKit.title_font())
	pair_lbl.add_theme_font_size_override("normal_font_size", 36)
	pair_lbl.add_theme_color_override("font_outline_color", Color(UiKit.INK, 0.95))
	pair_lbl.add_theme_constant_override("outline_size", 9)
	pair_lbl.anchor_left = 0.5; pair_lbl.anchor_right = 0.5; pair_lbl.anchor_top = 1.0; pair_lbl.anchor_bottom = 1.0
	pair_lbl.position = Vector2(-350, -190)
	pair_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pair_lbl.visible = false
	root.add_child(pair_lbl)

func set_solo(p: Creature) -> void:
	solo = p
	solo_home = p.position

# その合図で呼べる相手
func caller(a: Dictionary) -> String:
	return "pots" if solo else String(a.call)

func _can_come(cid: String) -> bool:
	return solo != null if cid == "pots" else ally(cid) != null

# ポッツが割って入り、光の輪で技をはじく
func _pots_go() -> void:
	var e := signal_enemy()
	if e == null or float(cool.get("pots", 0.0)) > 0.0:
		Game.sfx("select", -8, 0.6)
		return
	stats.calls += 1
	if battle.auto: print("CALL pots -> %s %s t=%.1f" % [e.kind, e.atk_cur.get("id", ""), battle.elapsed])
	cool["pots"] = COOL_OK
	battle.tut_note("call")
	shut_t = 0.35
	battle.hud.strike_name_off()
	e._cancel_attack()
	e.stun = maxf(e.stun, 0.8)
	var d: Vector3 = battle.ctrl.global_position - e.global_position
	d.y = 0
	d = d.normalized() if d.length() > 0.1 else Vector3.BACK
	var from: Vector3 = battle.ctrl.global_position - d.cross(Vector3.UP) * 1.4
	var at: Vector3 = e.global_position + d * (e.radius + 1.0)
	# 止めた瞬間に、操作キャラの後ろからポッツと敵の顔が見えるように向き直る
	cam_e = e
	cam_t = 1.3
	rush_dir = Vector3.ZERO
	cam_side = 1.0
	# 近すぎる時は、操作キャラが一歩さがって、ポッツが間に入る場所をあける
	var gap_len: float = e.radius + 3.0
	if Vector2(e.global_position.x, e.global_position.z).distance_to(Vector2(battle.ctrl.global_position.x, battle.ctrl.global_position.z)) < gap_len:
		var back_to: Vector3 = e.global_position + d * gap_len
		battle.ctrl.global_position = Vector3(back_to.x, battle.ctrl.global_position.y, back_to.z)
	solo.global_position = Vector3(from.x, 0.3, from.z)
	solo.look_at(Vector3(e.global_position.x, 0.3, e.global_position.z), Vector3.UP)
	solo.mood = 1.0
	solo.scale = Vector3.ONE * 1.5
	Fx.streak(solo.global_position + Vector3(0, 1.4, 0), POTS_COL, -d)
	HitFeel.slow_mo(0.25, 0.45)
	Game.sfx("cutin", -8, 1.4)
	battle.chat_cd = 0.0
	battle._play_chat([["pots", ["防御、展開します", "当機におまかせを", "解析ずみ。止めます"][stats.calls % 3]]])
	if solo_tw: solo_tw.kill()
	solo_tw = create_tween().set_ignore_time_scale(true)
	solo_tw.tween_property(solo, "global_position", Vector3(at.x, 0.3, at.z), 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)
	solo_tw.tween_callback(func():
		if not is_instance_valid(e): return
		var p := Vector3(at.x, 1.7, at.z)
		Fx.burst(p, POTS_COL, 3.0, 0.3)
		Fx.ring(p, POTS_COL, 4.5, 0.45, false)
		_stopped(e, POTS_COL))
	solo_tw.tween_interval(0.9)
	solo_tw.tween_callback(func(): Fx.burst(solo.global_position + Vector3(0, 1.4, 0), POTS_COL, 1.0, 0.2))
	solo_tw.tween_property(solo, "global_position", solo_home, 0.5).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
	solo_tw.parallel().tween_property(solo, "scale", Vector3.ONE, 0.5)
	solo_tw.tween_callback(func(): solo.mood = 0.0)

func _say(text: String) -> void:
	say_lbl.text = text
	say_t = 1.5
	say_lbl.scale = Vector2.ONE * 1.35

func ally(cid: String) -> Fighter:
	for f in battle.party:
		if f.cid == cid and not f.dead and f != battle.ctrl:
			return f
	return null

func ready(cid: String) -> bool:
	return ally(cid) != null and float(cool.get(cid, 0.0)) <= 0.0

# いま合図を出している敵。操作キャラを狙っている敵、次に当たるのが早い敵の順
func signal_enemy() -> Enemy:
	if _hush():
		return null
	var best: Enemy = null
	var score := 99.0
	for e in battle._alive_enemies():
		if e.state != "windup" or not e.atk_cur.has("call") or not _can_come(caller(e.atk_cur)):
			continue
		var s: float = e.time_to_hit() - (1.0 if e.target == battle.ctrl else 0.0)
		if s < score:
			score = s
			best = e
	return best

# 最初の練習では、攻撃と回避だけに集中させる（合図は2戦目から）
func _hush() -> bool:
	return solo != null and int(Game.encounter.get("tutorial", 0)) == 1

func on_windup(e: Enemy, a: Dictionary) -> void:
	if _hush():
		return
	if a.has("call") and hinted < 3 and _can_come(caller(a)):
		hinted += 1

# 毎フレーム。real は、ゆっくりにしていても変わらない実時間
func step(real: float) -> void:
	for k in cool.keys():
		cool[k] = maxf(0.0, cool[k] - real * clampf(Engine.time_scale, 0.0, 1.0))
	shut_t -= real
	say_t -= real
	cam_t -= real
	if battle.auto:
		_bot(real)
	elif open:
		for b in BUTTONS:
			if Input.is_action_just_pressed(b[1]):
				_pick(b[0])
				break
		if open and (Input.is_action_just_pressed("strike") or Input.is_action_just_pressed("dodge")):
			_close()
	elif Input.is_action_just_pressed("strike"):
		_open()
	elif pair and Input.is_action_just_pressed("arte"):
		_pair_go()
	if open:
		open_t -= real
		if open_t <= 0.0:
			_close()
	if pair:
		pair_t -= real
		if pair_t <= 0.0 or pair.dead or not is_instance_valid(pair_e) or pair_e.dead:
			pair = null
	_draw_ui()

func _open() -> void:
	if solo:
		if shut_t <= 0.0 and not battle.ctrl.dead:
			_pots_go()
		return
	if shut_t > 0.0 or battle.ctrl.dead or battle._alive_enemies().is_empty():
		return
	if BUTTONS.all(func(b): return ally(b[0]) == null):
		return
	open = true
	open_t = OPEN_T
	battle.hud.strike_name_off()
	battle.ctrl.buffer = ""
	# 合図が出ている時は、選ぶ間だけ時間をほとんど止める
	HitFeel.slow_mo(0.12 if signal_enemy() else 0.45, OPEN_T)
	Game.sfx("select", -6, 1.3)

func _close() -> void:
	open = false
	shut_t = 0.35
	HitFeel.end_slow()

func _pick(cid: String) -> void:
	var f := ally(cid)
	if f == null or not ready(cid) or f.state == "boost":
		Game.sfx("select", -8, 0.6)
		return
	var e := signal_enemy()
	var right: bool = e != null and e.atk_cur.call == cid
	if e == null:
		e = battle.target if battle.target and is_instance_valid(battle.target) and not battle.target.dead else battle.pick_target(battle.ctrl)
	if e == null:
		return
	_close()
	stats.calls += 1
	if battle.auto: print("CALL %s -> %s %s right=%s t=%.1f" % [cid, e.kind, e.atk_cur.get("id", ""), right, battle.elapsed])
	cool[cid] = COOL_OK if right else COOL
	f.down = 0.0
	f.stun = 0.0
	if right:
		e._cancel_attack()
		e.stun = maxf(e.stun, 0.6)
	elif e.state == "windup":
		stats.wrong += 1
	battle.assist_word = "コール"
	battle._assist_attack(f, e, false, true)
	_look(e, f)
	battle.chat_cd = 0.0
	battle.chat_char("call" if right else "switch", cid)
	if right and cid == "john":
		# 受け止める：操作キャラと敵の間に立つ
		var d: Vector3 = battle.ctrl.global_position - e.global_position
		d.y = 0
		f.global_position = e.global_position + d.normalized() * (e.radius + 1.3)
		# 近すぎる時は、操作キャラが一歩さがって場所をゆずる
		if d.length() < e.radius + 3.2:
			battle.ctrl.global_position = e.global_position + d.normalized() * (e.radius + 3.2)
		f.face_dir(f.flat_dir_to(e.global_position), 1.0)
	if right:
		get_tree().create_timer(0.24).timeout.connect(func(): _stopped(e, f.data.color))

# 呼んだ仲間と敵を画面に入れる。遠距離の仲間は、操作キャラの斜め前に立たせる
func _look(e: Enemy, f: Fighter) -> void:
	# 総攻撃の途中で別の敵に仲間を呼んでも、総攻撃の画を保つ
	var rushing: bool = cam_t > 0.0 and rush_dir != Vector3.ZERO and is_instance_valid(cam_e) and not cam_e.dead
	if not rushing:
		cam_e = e
		cam_t = 1.1
		rush_dir = Vector3.ZERO
	var d: Vector3 = e.global_position - battle.ctrl.global_position
	d.y = 0
	d = d.normalized() if d.length() > 0.1 else battle.ctrl.forward()
	var right := d.cross(Vector3.UP)
	cam_side = 1.0 if randf() < 0.5 else -1.0
	if f.data.role in ["caster", "gunner"]:
		# 操作キャラの斜め前。大きな敵の足元には入れない
		var dist: float = battle.ctrl.global_position.distance_to(e.global_position)
		var gap: float = minf(maxf(dist * 0.35, 0.6), dist - e.radius - 2.4)
		f.global_position = battle.ctrl.global_position + d * gap + right * 1.9 * cam_side
	f.body.visible = true
	f.face_dir(f.flat_dir_to(e.global_position), 1.0)

# 技を止めた直後のすき。この間は与えるダメージが増える
var gap := {}   # 敵ごとの終わりの時刻（battle.elapsed）
func is_open(e: Enemy) -> bool:
	return battle.elapsed < float(gap.get(e.get_instance_id(), -1.0))

# 技を止めた
func _stopped(e: Enemy, col: Color) -> void:
	stats.stops += 1
	if not is_instance_valid(e) or e.dead:
		return
	HitFeel.slow_mo(0.35, 0.25)
	HitFeel.add_trauma(0.6)
	Fx.ring(e.global_position, col, 6.0, 0.4)
	Game.sfx("shatter", -6, 1.2)
	var big: bool = e.kind in ["golem", "beast"]
	gap[e.get_instance_id()] = battle.elapsed + (3.0 if big else 2.8)
	if not big:
		e.down = maxf(e.down, 2.8)
		_say("止めた！　いまがチャンス")
		return
	var id := e.get_instance_id()
	stops[id] = int(stops.get(id, 0)) + 1
	if stops[id] >= BIG_STOPS:
		stops[id] = 0
		stats.rushes += 1
		e.break_armor(true)
		_gather(e)
	else:
		e.stun = maxf(e.stun, 2.4)
		_say("止めた！　あと1回で" + ("ダウン" if solo else "総攻撃"))

# 総攻撃：全員が敵の正面を囲むように駆けつける。操作キャラの両わきで、カメラに入る位置
var posts := {}   # cid -> 総攻撃の間の持ち場
func _gather(e: Enemy) -> void:
	posts.clear()
	var d: Vector3 = battle.ctrl.global_position - e.global_position
	d.y = 0
	d = d.normalized() if d.length() > 0.1 else Vector3.BACK
	var angs := {"john": -54.0, "sona": 36.0, "angie": -60.0, "ren": 62.0}
	for a in battle._alive_party():
		if a == battle.ctrl:
			continue
		var far: bool = a.data.role in ["caster", "gunner"]
		var p: Vector3 = e.global_position + d.rotated(Vector3.UP, deg_to_rad(angs[a.cid])) * (e.radius + (4.2 if far else 1.9))
		posts[a.cid] = Vector3(p.x, 0, p.z)
		Fx.streak(a.center(), a.data.color, a.flat_dir_to(p))
		a.global_position = Vector3(p.x, 0, p.z)
		a.face_dir(a.flat_dir_to(e.global_position), 1.0)
		if a.state != "boost":
			a.state = "free"
		a.ai_t = 0.0
		a.ag = a.ag_max()
		Fx.burst(a.center(), a.data.color, 1.0, 0.2)
	cam_e = e
	rush_dir = d
	cam_t = 5.0   # 倒れている間は操作キャラの後ろから見る。右スティックを触ったら任せる

# ギリギリで避けた：仲間の誰か1人がランダムで反撃に入る（同じ人は続けて出ない）
func on_just(e: Enemy) -> void:
	stats.just += 1
	var pool: Array = battle._alive_party().filter(func(a): return a != battle.ctrl and a.state != "boost")
	if pool.size() > 1:
		pool = pool.filter(func(a): return a.cid != last_pair)
	if e.dead:
		return
	if pool.is_empty():   # 1人の時は、技を空振りした敵がよろめいて反撃のすきができる
		if solo:
			e._cancel_attack()
			e.stun = maxf(e.stun, 1.6)
			HitFeel.slow_mo(0.4, 0.5)
		return
	pair = pool[randi() % pool.size()]
	last_pair = pair.cid
	pair_e = e
	pair_t = PAIR_T
	pair.down = 0.0
	pair.stun = 0.0
	if open:
		_close()
	e._cancel_attack()
	e.stun = maxf(e.stun, 1.8)
	battle.assist_word = "反撃"
	battle._assist_attack(pair, e, false, true)
	_look(e, pair)
	HitFeel.slow_mo(0.4, 0.8)

func _pair_go() -> void:
	battle.strike_ready = pair_e
	battle.strike_partner = pair
	pair = null
	stats.pairs += 1
	HitFeel.end_slow()
	battle._do_strike(true)

# テスト：合図を見て 0.35 秒後に正しい仲間を呼び、二人技も押す
func _bot(real: float) -> void:
	# テスト：--justat=秒 で、その時刻にギリギリ回避が決まったことにする
	var at: String = battle._arg("justat")
	if at != "" and battle.elapsed >= float(at) and battle.elapsed - real < float(at):
		var t: Node3D = battle.pick_target(battle.ctrl)
		if t: on_just(t)
	if pair and pair_t < PAIR_T - 0.6:
		_pair_go()
		return
	if battle._arg("nocall") != "":
		return
	var e := signal_enemy()
	if open:
		if open_t < OPEN_T - 0.5:
			if e: _pick(e.atk_cur.call)
			else: _close()
	elif e and (ready(e.atk_cur.call) or (solo and float(cool.get("pots", 0.0)) <= 0.0)) and shut_t <= 0.0:
		_bot_t += real
		if _bot_t > 0.35:
			_bot_t = 0.0
			_open()

func _draw_ui() -> void:
	var cut: bool = battle.paused_for_cut or battle.finished
	var e := signal_enemy()
	var cam: Camera3D = battle.cam
	var vp: Vector2 = battle.hud.root.size
	sign_box.visible = e != null and not cut
	if sign_box.visible:
		var p: Vector3 = e.center() + Vector3(0, e.radius * 0.9 + 0.9, 0)
		var s := cam.unproject_position(p)
		if cam.is_position_behind(p):
			s = Vector2(vp.x - s.x, vp.y)   # うしろの敵は、画面の端に出す
		sign_box.position = Vector2(clampf(s.x, 70.0, vp.x - 70.0), clampf(s.y, 215.0 if s.x < 520.0 else 130.0, vp.y - 260.0))
		sign_box.scale = Vector2.ONE * (1.0 + 0.08 * sin(battle.elapsed * 16.0))
		if sign_mark.who != caller(e.atk_cur):
			sign_mark.who = caller(e.atk_cur)
			sign_mark.queue_redraw()
	say_lbl.modulate.a = 0.0 if cut else clampf(say_t * 4.0, 0.0, 1.0)
	if say_t > 0.0 or sign_box.visible:
		battle.hud.arte_t = 0.0   # 術技名と重ねない
	say_lbl.scale = say_lbl.scale.lerp(Vector2.ONE, 0.25)
	if cut or open or pair:
		battle.hud.hint_t = minf(battle.hud.hint_t, 0.0)   # 案内文を重ねない
	menu.visible = open and not cut
	if menu.visible:
		for cid in tiles:
			var t: Dictionary = tiles[cid]
			var match_on: bool = e != null and e.atk_cur.call == cid and ready(cid)
			t.root.modulate = Color.WHITE if ready(cid) else Color(0.42, 0.42, 0.5)
			t.edge.color = UiKit.GOLD.lerp(Color.WHITE, 0.4 + 0.4 * sin(battle.elapsed * 14.0)) if match_on else UiKit.INK
			t.root.scale = t.root.scale.lerp(Vector2.ONE * (1.12 if match_on else 1.0), 0.3)
	# 呼び方の案内：レン1人のときはいつも、仲間がいるときは最初の3回だけ
	var guide: bool = sign_box.visible and (solo != null or hinted <= 3)
	pair_lbl.visible = (pair != null or guide) and not cut and not open
	pair_lbl.position.y = pair_lbl.get_parent_control().size.y - (190.0 if pair else 104.0)   # 案内は足元より下へ
	if pair_lbl.visible and pair == null:
		pair_lbl.text = "[center][img width=54 height=54]res://assets/ui/btn_l1.png[/img] [color=#ffd870]合図だ！[/color]　%s[/center]" % ("ポッツを呼ぶ" if solo else "同じ印の仲間を呼ぶ")
		pair_lbl.modulate.a = 1.0
	elif pair_lbl.visible:
		pair_lbl.text = "[center][img width=46 height=46]res://assets/ui/btn_triangle.png[/img] [color=#ffd870]二人技[/color]　%s[/center]" % battle.strike_name(battle.ctrl.cid, pair.cid)
		pair_lbl.modulate.a = 0.85 + 0.15 * sin(battle.elapsed * 14.0)
