# タイトル：キービジュアルとメニュー。選ぶとバトル体験版へ
extends Node

var menu: Control
var battle: Node

func _ready() -> void:
	Vol.setup(); _menu_pad()
	if OS.has_feature("web"): get_window().size_changed.connect(_apply_q)
	for a in OS.get_cmdline_user_args():
		if a == "--village":
			_village(); return
		if a == "--harbor":
			_harbor(); return
		if a == "--forest" or a == "--forest2":
			_forest(1 if a == "--forest2" else 0); return
		if a.begins_with("--wave=") or a == "--autoplay" or a == "--battle":
			_start(1); return
	_title()

# Godotの初めの設定では、決定と戻るにコントローラーのボタンがなく、方向も1台目だけ。
# ×=決定、○=戻る、十字キーと左スティック=選ぶ。何台目でも受け付ける
static func _menu_pad() -> void:
	for p in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B], ["ui_left", JOY_BUTTON_DPAD_LEFT], ["ui_right", JOY_BUTTON_DPAD_RIGHT], ["ui_up", JOY_BUTTON_DPAD_UP], ["ui_down", JOY_BUTTON_DPAD_DOWN]]:
		for e in InputMap.action_get_events(p[0]):
			if e is InputEventJoypadButton or e is InputEventJoypadMotion: InputMap.action_erase_event(p[0], e)
		var b := InputEventJoypadButton.new(); b.button_index = p[1]; b.device = -1; InputMap.action_add_event(p[0], b)
	for p in [["ui_left", JOY_AXIS_LEFT_X, -1.0], ["ui_right", JOY_AXIS_LEFT_X, 1.0], ["ui_up", JOY_AXIS_LEFT_Y, -1.0], ["ui_down", JOY_AXIS_LEFT_Y, 1.0]]:
		var m := InputEventJoypadMotion.new(); m.axis = p[1]; m.axis_value = p[2]; m.device = -1; InputMap.action_add_event(p[0], m)

func _title() -> void:
	var t := TitleScreen.new(); menu = t
	var sv := _saved()
	if sv != "": t.resume_name = POINTS[sv][0]
	var c := ConfigFile.new()
	t.cleared = c.load(SAVE) == OK and bool(c.get_value("ch1", "clear", false))
	t.bare = "--bare" in OS.get_cmdline_user_args()
	add_child(t)
	t.chosen.connect(_chosen.bind(sv))
	Bgm.play("title")

func _chosen(w: String, sv: String) -> void:
	if w == "story": _load_in(_village)
	elif w == "resume": _load_in(_resume.bind(sv))
	else: _load_in(_start.bind(int(w.trim_prefix("wave"))))

# 幕を閉じてから場面を組み立てる。最初の重い数コマは幕の下に隠す
func _load_in(go: Callable) -> void:
	var r := Fx.wipe_in(self, 0.32, 60)
	await get_tree().create_timer(0.36).timeout
	var l := Label.new(); l.text = "読み込み中"; UiKit.use(l, UiKit.title_font(), 24); l.add_theme_color_override("font_color", Color(1.0, 0.95, 0.80))
	l.set_anchors_preset(Control.PRESET_FULL_RECT); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	r.get_parent().add_child(l)
	for i in 2: await get_tree().process_frame
	go.call()
	for i in 5: await get_tree().process_frame
	l.queue_free(); Fx.wipe_out(r)

# ブラウザで重い時は、立体の描く細かさを自動で下げる(文字と札はそのまま)
var _q := 0
var _fr := 0
var _q_t := 0
var _bad := 0
var _last := 0
func _process(_d: float) -> void:
	if not OS.has_feature("web"): return
	var now := Time.get_ticks_msec()
	if now - _last > 1500 or (not village and not battle): _q_t = now; _fr = 0   # 読み込みや裏に回った時は数えない
	_last = now; _fr += 1
	if now - _q_t < 3000: return
	var fps := _fr * 1000.0 / (now - _q_t); _q_t = now; _fr = 0
	_bad = _bad + 1 if fps < 38.0 else 0
	if _bad >= 2 and _q < 3: _q += 1; _bad = 0; print("[quality] %.0f fps -> %d" % [fps, _q]); _apply_q()

func _apply_q() -> void:
	# 1: 縁のなめらかさと影の細かさを下げる  2,3: 立体の描く大きさを下げる(少し粗く見えるので最後の手段)
	var v := get_viewport()
	if _q >= 1:
		v.msaa_3d = Viewport.MSAA_DISABLED
		RenderingServer.directional_shadow_atlas_set_size(1024, true)
	if _q >= 2:
		v.scaling_3d_scale = minf(1.0, 1080.0 / maxf(1.0, get_window().size.y)) * (0.77 if _q == 2 else 0.67)

# ---------- 1章のつづき。場面の変わり目で自動で覚える(ブラウザでも残る)
const SAVE := "user://hand_ch1.cfg"
const POINTS := {"forest0": ["森の入口"], "forest1": ["森の奥"], "fort": ["旧い砦"]}
func _saved() -> String:
	var c := ConfigFile.new()
	if c.load(SAVE) != OK: return ""
	var p := String(c.get_value("ch1", "at", ""))
	return p if POINTS.has(p) else ""

func _save(p: String) -> void:
	if "--autoplay" in OS.get_cmdline_user_args(): return
	var c := ConfigFile.new(); c.load(SAVE); c.set_value("ch1", "at", p)
	if p == "": c.set_value("ch1", "clear", true)
	c.save(SAVE)

func _resume(p: String) -> void:
	match p:
		"forest0": _forest(0)
		"forest1": _forest(1)
		"fort": _fort()

func _fort() -> void:
	_save("fort")
	_start(3, true, true, "lilica")

var village: Node
func _village() -> void:
	if menu: menu.queue_free(); menu = null
	village = Node3D.new()
	village.set_script(load("res://scripts/village.gd"))
	add_child(village)
	Bgm.play("ev_daily", -8.0)
	village.to_battle.connect(func() -> void:
		village.queue_free(); village = null
		_start(1, true))

func _harbor() -> void:   # 2章の試作
	if menu: menu.queue_free(); menu = null
	village = Node3D.new(); village.set_script(load("res://scripts/harbor.gd"))
	add_child(village)
	Bgm.play("ev_daily", -13.0)
	village.to_battle.connect(func() -> void:
		village.queue_free(); village = null
		_title())

func _forest(part: int) -> void:
	if menu: menu.queue_free(); menu = null
	_save("forest%d" % part)
	if battle: battle.queue_free(); battle = null
	if village: village.queue_free(); village = null
	village = Node3D.new(); village.set_script(load("res://scripts/forest.gd"))
	village.part = part
	add_child(village)
	Bgm.play("ev_daily", -11.0)
	village.to_battle.connect(func() -> void:
		village.queue_free(); village = null
		if part == 0: _start(3, true, true)
		else: _fort())

func _start(w: int, story := false, resumed := false, enter := "") -> void:
	if menu: menu.queue_free(); menu = null
	battle = Node3D.new()
	battle.set_script(load("res://scripts/battle.gd"))
	battle.set("wave", w - 1)
	battle.set("story", story)
	battle.set("_resumed", resumed); battle.set("enter", enter)
	add_child(battle)
	battle.to_forest.connect(_forest)
	battle.finished.connect(func() -> void:
		if story: _save("")
		battle.queue_free(); battle = null
		_title())

func _unhandled_input(e: InputEvent) -> void:
	if not InputMap.has_action("pause") or not e.is_action_pressed("pause") or get_tree().paused: return
	if village and (village._scene or village._busy) or battle and battle.get_children().any(func(n): return n is RiftScene): return   # 場面の間は、長押しのスキップに使う
	if not village and not battle: return
	get_viewport().set_input_as_handled()
	var m := RestMenu.new()
	var sv := _saved()
	if village or battle.story: m.note = "次は「%s」から続けられます" % POINTS[sv][0] if sv != "" else "まだ途中の記録はありません。もどると最初からになります"
	add_child(m)
	m.leave.connect(func() -> void:
		Engine.time_scale = 1.0
		if village: village.queue_free(); village = null
		if battle: battle.queue_free(); battle = null
		_title())
