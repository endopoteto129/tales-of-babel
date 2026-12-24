# タイトル画面（サンプル用の簡易版）
extends Control

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.05, 0.12)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var fb: Font = load("res://assets/fonts/NotoSansJP-Bold.ttf")
	var t := Label.new()
	t.text = "テイルズ オブ バベル"
	t.add_theme_font_override("font", fb)
	t.add_theme_font_size_override("font_size", 72)
	t.add_theme_color_override("font_color", Color(1, 0.92, 0.7))
	t.add_theme_color_override("font_outline_color", Color(0.3, 0.15, 0.1))
	t.add_theme_constant_override("outline_size", 12)
	t.set_anchors_preset(Control.PRESET_CENTER)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.position = Vector2(-400, -160)
	t.custom_minimum_size = Vector2(800, 0)
	add_child(t)
	var s := Label.new()
	s.text = "3D 試作"
	s.add_theme_font_size_override("font_size", 22)
	s.set_anchors_preset(Control.PRESET_CENTER)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.position = Vector2(-500, -50)
	s.custom_minimum_size = Vector2(1000, 0)
	add_child(s)
	# メニュー：十字キー/左スティックで選び、×・○・Enter で決定
	for i in ITEMS.size():
		var l := Label.new()
		l.add_theme_font_override("font", fb)
		l.add_theme_font_size_override("font_size", 30)
		l.add_theme_constant_override("outline_size", 8)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		l.set_anchors_preset(Control.PRESET_CENTER)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector2(-400, 20 + i * 56)
		l.custom_minimum_size = Vector2(800, 0)
		add_child(l)
		labels.append(l)
	var h := Label.new()
	h.text = "PS4コントローラー：□ 攻撃　L1長押し ガード＆ため→□連打で術技チェーン　× 回避\nR1 仲間と交代（交代攻撃）　△ 連携フィニッシュ　右スティック カメラ　R3 ロックオン\n（キーボード：WASD 移動・J 攻撃・Shift ため・Space 回避・C 交代・F 連携・マウス カメラ）"
	h.add_theme_font_size_override("font_size", 18)
	h.add_theme_color_override("font_color", Color(0.85, 0.88, 1.0, 0.85))
	h.set_anchors_preset(Control.PRESET_CENTER)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.position = Vector2(-560, 170)
	h.custom_minimum_size = Vector2(1120, 0)
	add_child(h)
	_refresh()
	Game.bgm("title", -10)

const ITEMS := [
	["物語を始める（第1層 塔の草原）", "res://scenes/field.tscn"],
	["バトル体験版（仲間4人・ため3段・3連戦）", "res://scenes/battle.tscn"],
]
var sel := 0
var labels: Array = []

func _refresh() -> void:
	for i in labels.size():
		labels[i].text = ("▶  " if i == sel else "") + ITEMS[i][0]
		labels[i].add_theme_color_override("font_color", Color(1, 0.9, 0.55) if i == sel else Color(0.7, 0.72, 0.8))

func _input(ev: InputEvent) -> void:
	if ev.is_action_pressed("move_up") or ev.is_action_pressed("move_down"):
		sel = (sel + 1) % ITEMS.size()
		Game.sfx("select", -10)
		_refresh()
	elif ev is InputEventKey and ev.pressed and ev.physical_keycode == KEY_B:
		_go(1)
	elif ev.is_action_pressed("confirm") or ev.is_action_pressed("lock") or (ev is InputEventMouseButton and ev.pressed):
		_go(sel)

func _go(i: int) -> void:
	Game.sfx("confirm")
	Game.encounter = {}
	get_tree().change_scene_to_file(ITEMS[i][1])
