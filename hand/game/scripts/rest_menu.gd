# 途中のメニュー（Esc / OPTIONS）。ゲームを止めて、続ける、操作方法、タイトルへ
class_name RestMenu
extends CanvasLayer

signal leave
const M := preload("res://scripts/main.gd")
var note := ""
var _col: VBoxContainer
var _help: Control
var _closing := false

func _ready() -> void:
	layer = 70; process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	var d := ColorRect.new(); d.color = Color(0.04, 0.04, 0.13, 0.72); d.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(d)
	var c := Control.new(); c.anchor_left = 0.5; c.anchor_right = 0.5; c.anchor_top = 0.5; c.anchor_bottom = 0.5; add_child(c)
	TitleScreen._put(c, "ひと休み", Vector2(-300, -226), 600, 38, Color(1.0, 0.95, 0.80), HORIZONTAL_ALIGNMENT_CENTER, true)
	var ln := ColorRect.new(); ln.color = Color(TitleScreen.GOLD, 0.7); ln.position = Vector2(-150, -160); ln.size = Vector2(300, 1); c.add_child(ln)
	_col = VBoxContainer.new(); _col.position = Vector2(-140, -138); _col.size = Vector2(280, 0); _col.add_theme_constant_override("separation", 8); c.add_child(_col)
	for it in [["つづける", close], ["操作方法", _show], ["bgm", Callable()], ["se", Callable()], ["タイトルへもどる", _leave]]:
		var b := TitleScreen.item(it[0] if it[1].is_valid() else ""); _col.add_child(b)
		if it[1].is_valid(): b.pressed.connect(it[1])
		else: _slider(b, it[0])
		b.focus_entered.connect(func() -> void: Se.play("select", -12.0))
	TitleScreen._put(c, note, Vector2(-400, 150), 800, 15, Color(0.80, 0.79, 0.88), HORIZONTAL_ALIGNMENT_CENTER)
	if OS.has_feature("web") and M.rate > 0.0:   # 重い時の手がかり。小さく1行だけ
		var w := get_window().size; var k := get_viewport().scaling_3d_scale
		TitleScreen._put(c, "%d fps　%s　%d×%d" % [roundi(M.rate), M.gpu(), int(w.x * k), int(w.y * k)], Vector2(-400, 186), 800, 12, Color(0.80, 0.79, 0.88, 0.75), HORIZONTAL_ALIGNMENT_CENTER)
	(_col.get_child(0) as Button).grab_focus()

# 音の大きさの行: 名前と10個の目盛り。左右で変える。目盛りを直接押してもよい
func _slider(b: Button, k: String) -> void:
	var l := Label.new(); l.text = Vol.NAMES[k]; l.position = Vector2(22, 8); l.add_theme_font_size_override("font_size", 20); l.add_theme_color_override("font_color", Color(0.86, 0.85, 0.92)); l.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(l)
	var cells := []
	for i in 10:
		var c := ColorRect.new(); c.size = Vector2(9, 18); c.position = Vector2(112 + i * 14, 14); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(c); cells.append(c)
	var draw := func() -> void:
		for i in 10: cells[i].color = Color(1.0, 0.95, 0.80) if i < Vol.v[k] else Color(1, 1, 1, 0.16)
	draw.call()
	b.gui_input.connect(func(e: InputEvent) -> void:
		var d := 0
		if e is InputEventJoypadMotion and not (Input.is_action_just_pressed("ui_left") or Input.is_action_just_pressed("ui_right")): return   # スティックは倒した1回だけ
		if e.is_action_pressed("ui_left", true): d = -1
		elif e.is_action_pressed("ui_right", true): d = 1
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: d = clampi(int(ceilf((e.position.x - 108.0) / 14.0)), 0, 10) - int(Vol.v[k])
		else: return
		b.accept_event(); Vol.add(k, d); draw.call()
		if k == "se": Se.play("hit_slash", -3.0))

func close() -> void:
	if _closing: return
	_closing = true; Se.play("confirm", -9.0); visible = false
	for i in 3: await get_tree().process_frame   # 閉じたボタンで、そのまま回避や攻撃が出ないように
	get_tree().paused = false; queue_free()

func _leave() -> void:
	if _closing: return
	_closing = true; Se.play("confirm", -7.0)
	get_tree().paused = false; leave.emit(); queue_free()

func _show() -> void:
	_help = TitleScreen.help_page(); add_child(_help); _col.visible = false; Se.play("confirm", -9.0)

func _input(e: InputEvent) -> void:
	if _closing: return
	TitleScreen.refocus(_col, e)
	if _help:
		if e.is_action_pressed("ui_cancel") or e.is_action_pressed("ui_accept") or e.is_action_pressed("pause") or (e is InputEventMouseButton and e.pressed):
			get_viewport().set_input_as_handled(); _help.queue_free(); _help = null; _col.visible = true; (_col.get_child(1) as Button).grab_focus()
	elif e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled(); close()
