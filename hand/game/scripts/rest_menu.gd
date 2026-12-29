# 途中のメニュー（Esc / OPTIONS）。ゲームを止めて、続ける、操作方法、タイトルへ
class_name RestMenu
extends CanvasLayer

signal leave
var note := ""
var _col: VBoxContainer
var _help: Control
var _closing := false

func _ready() -> void:
	layer = 70; process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	var d := ColorRect.new(); d.color = Color(0.04, 0.04, 0.13, 0.72); d.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(d)
	var c := Control.new(); c.anchor_left = 0.5; c.anchor_right = 0.5; c.anchor_top = 0.5; c.anchor_bottom = 0.5; add_child(c)
	TitleScreen._put(c, "ひと休み", Vector2(-300, -170), 600, 38, Color(1.0, 0.95, 0.80), HORIZONTAL_ALIGNMENT_CENTER, true)
	var ln := ColorRect.new(); ln.color = Color(TitleScreen.GOLD, 0.7); ln.position = Vector2(-150, -104); ln.size = Vector2(300, 1); c.add_child(ln)
	_col = VBoxContainer.new(); _col.position = Vector2(-140, -78); _col.size = Vector2(280, 0); _col.add_theme_constant_override("separation", 8); c.add_child(_col)
	for it in [["つづける", close], ["操作方法", _show], ["タイトルへもどる", _leave]]:
		var b := TitleScreen.item(it[0]); _col.add_child(b); b.pressed.connect(it[1])
		b.focus_entered.connect(func() -> void: Se.play("select", -12.0))
	TitleScreen._put(c, note, Vector2(-400, 112), 800, 15, Color(0.80, 0.79, 0.88), HORIZONTAL_ALIGNMENT_CENTER)
	(_col.get_child(0) as Button).grab_focus()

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
	if _help:
		if e.is_action_pressed("ui_cancel") or e.is_action_pressed("ui_accept") or e.is_action_pressed("pause") or (e is InputEventMouseButton and e.pressed):
			get_viewport().set_input_as_handled(); _help.queue_free(); _help = null; _col.visible = true; (_col.get_child(1) as Button).grab_focus()
	elif e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled(); close()
