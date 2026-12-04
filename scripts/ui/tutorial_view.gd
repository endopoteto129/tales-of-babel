# 図つきのチュートリアル。上に実際のゲーム画面の図（何枚かあれば順に切り替えて動かす）、下に短い説明。
# ページは「前へ」「次へ」でめくる。最後のページの「わかった」で finished を出す。
class_name TutorialView
extends VBoxContainer

signal finished

const FRAME_TIME := 0.7

var tid := ""
var pages: Array = []
var page := 0
var img_w := 576.0
var show_ok := true
var _img: TextureRect
var _body: RichTextLabel
var _count: Label
var _prev: Button
var _next: Button
var _frames: Array = []
var _frame := 0
var _ft := 0.0


static func make(id: String, width: float, ok: bool = true, iw: float = 576.0) -> TutorialView:
	var v := TutorialView.new()
	v.tid = id
	v.img_w = minf(iw, width)
	v.show_ok = ok
	v.pages = DB.Tutorials.pages_of(id)
	v.custom_minimum_size = Vector2(width, 0)
	v._build(width)
	return v


func _build(width: float) -> void:
	add_theme_constant_override("separation", 10)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UI.box(Color(0, 0, 0, 0.6), Color(UI.C_BORDER, 0.7), 2, 4))
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(frame)
	_img = TextureRect.new()
	_img.custom_minimum_size = Vector2(img_w, img_w * 9.0 / 16.0)
	_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame.add_child(_img)
	_body = UI.rich("", 19)
	_body.custom_minimum_size = Vector2(width, 96)
	add_child(_body)
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 12)
	add_child(nav)
	_count = UI.label("", 16, UI.C_DIM)
	_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nav.add_child(_count)
	_prev = UI.button("前へ", func() -> void: _go(-1), 19)
	_prev.custom_minimum_size = Vector2(120, 44)
	nav.add_child(_prev)
	_next = UI.button("次へ", func() -> void: _go(1), 19)
	_next.custom_minimum_size = Vector2(150, 44)
	nav.add_child(_next)
	_show()


func focus_next() -> void:
	_next.grab_focus()


func _go(d: int) -> void:
	if d > 0 and page >= pages.size() - 1:
		if show_ok:
			finished.emit()
		return
	page = clampi(page + d, 0, pages.size() - 1)
	Sfx.play("page" if Sfx.has("page") else "select")
	_show()
	if page == 0 and _next.is_visible_in_tree():
		_next.grab_focus()


func _show() -> void:
	var pg: Dictionary = pages[page]
	_frames = []
	for n in pg["imgs"]:
		var path := "res://assets/tutorials/%s.jpg" % n
		if ResourceLoader.exists(path):
			_frames.append(load(path))
	_frame = 0
	_ft = 0.0
	_img.texture = _frames[0] if not _frames.is_empty() else null
	_img.get_parent().visible = not _frames.is_empty()
	_body.text = pg["text"]
	var last: bool = page >= pages.size() - 1
	_count.text = ("%d / %d" % [page + 1, pages.size()]) if pages.size() > 1 else ""
	_prev.visible = pages.size() > 1
	_prev.disabled = page == 0
	_next.text = ("わかった" if show_ok else "") if last else "次へ"
	_next.visible = not (last and not show_ok)
	if not _next.visible and _prev.visible:
		_prev.grab_focus.call_deferred()


func _process(delta: float) -> void:
	if _frames.size() < 2:
		return
	_ft += delta
	# 最後の1枚（技が出た瞬間）は少し長めに見せる
	var hold: float = FRAME_TIME * (2.0 if _frame == _frames.size() - 1 else 1.0)
	if _ft >= hold:
		_ft = 0.0
		_frame = (_frame + 1) % _frames.size()
		_img.texture = _frames[_frame]

