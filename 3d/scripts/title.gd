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
	s.text = "3D 試作 ― 第1層の草原フィールドと戦闘"
	s.add_theme_font_size_override("font_size", 22)
	s.set_anchors_preset(Control.PRESET_CENTER)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.position = Vector2(-500, -50)
	s.custom_minimum_size = Vector2(1000, 0)
	add_child(s)
	var h := Label.new()
	h.text = "Enter / クリック / Aボタン：草原フィールドから始める　　B キー：バトルサンプル(3連戦)だけ遊ぶ\n\nフィールド：移動 WASD　焚き火で Enter　敵の群れに触れると戦闘\n戦闘：移動 WASD　攻撃 J　術技 K・L・U　回避 Space\n仲間のブースト攻撃 1〜4　キャラ交代 C　ロック切替 Tab　連携フィニッシュ F\nカメラ：クリックでマウス操作（Escで解除）、Q・E でも回せる"
	h.add_theme_font_size_override("font_size", 20)
	h.add_theme_color_override("font_color", Color(0.85, 0.88, 1.0))
	h.set_anchors_preset(Control.PRESET_CENTER)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.position = Vector2(-500, 30)
	h.custom_minimum_size = Vector2(1000, 0)
	add_child(h)
	Game.bgm("title", -10)

func _input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and ev.physical_keycode == KEY_B:
		Game.sfx("confirm")
		get_tree().change_scene_to_file("res://scenes/battle.tscn")
	elif ev.is_action_pressed("confirm") or (ev is InputEventMouseButton and ev.pressed):
		Game.sfx("confirm")
		get_tree().change_scene_to_file("res://scenes/field.tscn")
