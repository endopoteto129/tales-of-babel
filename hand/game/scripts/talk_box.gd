# 会話の帯：画面下に名前と台詞。□/J/決定で送る。auto=true なら自動で送る
class_name TalkBox
extends CanvasLayer

var auto := false
var _lines: Array = []
var _i := 0
var _cb: Callable
var on_line := Callable()   # 台詞が変わるたびに (名前, 台詞) で呼ぶ。カメラと口の動き用
signal finished
var _root: Control
var _name_l: Label
var _text_l: Label
var _wait := 0.0

func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new(); _root.set_anchors_preset(Control.PRESET_FULL_RECT); _root.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_root)
	var band := TextureRect.new(); band.texture = UiKit.fade_band(Color(0.03, 0.04, 0.12, 0.85))
	band.position = Vector2(0, 560); band.size = Vector2(1280, 160); band.stretch_mode = TextureRect.STRETCH_SCALE
	_root.add_child(band)
	_name_l = Label.new(); _name_l.position = Vector2(220, 582); _name_l.add_theme_font_size_override("font_size", 24)
	_name_l.add_theme_color_override("font_color", Color(0.95, 0.78, 0.38)); _root.add_child(_name_l)
	_text_l = Label.new(); _text_l.position = Vector2(220, 620); _text_l.size = Vector2(840, 80); _text_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_l.add_theme_font_size_override("font_size", 28); _text_l.add_theme_color_override("font_color", Color(0.98, 0.96, 0.92)); _root.add_child(_text_l)
	_root.visible = false

func busy() -> bool:
	return not _lines.is_empty()

func talk(lines: Array, cb := Callable()) -> void:
	_lines = lines; _i = 0; _cb = cb
	_root.visible = true
	_show()

# 言い終わるまで待てる形
func say(lines: Array) -> void:
	talk(lines)
	await finished

func _show() -> void:
	var l: Array = _lines[_i]
	if on_line.is_valid(): on_line.call(l[0], l[1])
	_name_l.text = l[0]; _text_l.text = l[1]; Se.play("text", -14.0)
	_name_l.visible = l[0] != ""
	_text_l.visible_ratio = 0.0
	_wait = 0.0
	var tw := create_tween(); tw.tween_property(_text_l, "visible_ratio", 1.0, 0.025 * l[1].length())

func _process(delta: float) -> void:
	if _lines.is_empty(): return
	_wait += delta
	var go := Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("ui_accept")
	if auto and _wait > 0.6 + 0.04 * String(_lines[_i][1]).length(): go = true
	if not go or _wait < 0.15: return
	if _text_l.visible_ratio < 1.0:
		_text_l.visible_ratio = 1.0; return
	_i += 1
	if _i >= _lines.size():
		_root.visible = false; _lines = []
		finished.emit()
		if _cb.is_valid(): _cb.call()
	else:
		_show()
