# タイトル：キービジュアルとメニュー。選ぶとバトル体験版へ
extends Node

var menu: Control
var battle: Node

func _ready() -> void:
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

func _title() -> void:
	menu = Control.new()
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(menu)
	var bg := TextureRect.new()
	bg.texture = load("res://assets/ui/keyart.jpg")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	menu.add_child(bg)
	var shade := ColorRect.new(); shade.color = Color(0.03, 0.04, 0.12, 0.55)
	shade.set_anchors_preset(Control.PRESET_LEFT_WIDE); shade.size.x = 520
	menu.add_child(shade)
	var t := Label.new(); t.text = "テイルズオブハンド"
	t.add_theme_font_override("font", UiKit.title_font()); t.add_theme_font_size_override("font_size", 58)
	t.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.14)); t.add_theme_constant_override("outline_size", 12)
	t.position = Vector2(48, 90); menu.add_child(t)
	var s := Label.new(); s.text = "バトル体験版"; s.add_theme_font_size_override("font_size", 26)
	s.add_theme_color_override("font_color", Color(0.94, 0.78, 0.37)); s.position = Vector2(52, 172); menu.add_child(s)
	var box := VBoxContainer.new(); box.position = Vector2(52, 236); box.add_theme_constant_override("separation", 8)
	menu.add_child(box)
	var items := [["はじめから(全6戦)", 1], ["ボス戦から", 6], ["スタイルの練習(バリアの兵士)", 2], ["1章 試作：差し出した手", 0], ["2章 試作：霧の港町", -2]]
	var sv := _saved()
	if sv != "": items.append(["1章 つづきから：" + POINTS[sv][0], -1])
	box.add_theme_constant_override("separation", 5)
	for it in items:
		var b := Button.new(); b.text = it[0]; b.custom_minimum_size = Vector2(380, 42 if sv == "" else 35)
		b.add_theme_font_size_override("font_size", 22)
		if it[1] == -2: b.pressed.connect(_harbor)
		elif it[1] == -1: b.pressed.connect(_resume.bind(sv))
		elif it[1] == 0: b.pressed.connect(_village)
		else: b.pressed.connect(_start.bind(it[1]))
		b.focus_entered.connect(func() -> void: Se.play("select", -10.0)); b.pressed.connect(func() -> void: Se.play("confirm", -7.0))
		box.add_child(b)
	var help := Label.new()
	help.text = "PS4コントローラー推奨\n□攻撃 △看破アクション ×回避(ジャスト回避の後に□で反撃)\n十字キー：仲間の力を借りる(押すとすぐ切り替え)\n　↑ライガ 剣　→リリカ 魔法　↓ブラム 盾　←シエラ 銃\nR3ロックオン(右スティックで切替)　L3+R3：OVL\nキーボード：WASD移動 J攻撃 I看破 K回避\n1〜4 仲間　Tabロックオン　F OVL　矢印/右ドラッグでカメラ"
	help.add_theme_font_size_override("font_size", 14)
	help.add_theme_color_override("font_color", Color(0.9, 0.88, 0.82))
	help.position = Vector2(52, 518)
	menu.add_child(help)
	(box.get_child(0) as Button).grab_focus()
	var cr := Label.new(); cr.text = "音楽: HorrorPen, Matthew Pablo, Alexandr Zhelanov (CC BY 3.0), Kistol, cynicmusic / OpenGameArt.org"
	cr.add_theme_font_size_override("font_size", 12); cr.modulate.a = 0.85
	cr.position = Vector2(640, 694); menu.add_child(cr)
	cr.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.14)); cr.add_theme_constant_override("outline_size", 5)
	Bgm.play("title")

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
	var c := ConfigFile.new(); c.set_value("ch1", "at", p); c.save(SAVE)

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
	if village and e.is_action_pressed("pause") and not village._scene and not village._busy:   # 村と森からもタイトルへ戻れる
		village.queue_free(); village = null
		_title(); return
	if battle and e.is_action_pressed("pause") and battle.hud and battle.wave >= 0:
		get_tree().paused = false
		Engine.time_scale = 1.0
		battle.queue_free(); battle = null
		_title()
