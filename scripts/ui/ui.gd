# UI 共通ヘルパー（テーマ・ラベル・ボタン・パネル）
class_name UI
extends RefCounted

static var _art_cache: Dictionary = {}


static func art(file: String) -> Texture2D:
	if not _art_cache.has(file):
		var path := "res://assets/illustrations/" + file
		_art_cache[file] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _art_cache[file]


const FONT := preload("res://assets/fonts/NotoSansJP-Regular.ttf")
const FONT_BOLD := preload("res://assets/fonts/NotoSansJP-Bold.ttf")
const _FONT_HEAD_SRC := preload("res://assets/fonts/ShipporiMinchoB1-Bold.ttf")
const C_INK := Color(0.024, 0.024, 0.055)
const C_GOLD_HI := Color(1.0, 0.93, 0.67)

static var _head: Font
static var _tex: Dictionary = {}


# 見出し用の明朝体（塔の古い碑文のような雰囲気）。入っていない文字はゴシック太字で補う
static func font_head() -> Font:
	if _head == null:
		var f := _FONT_HEAD_SRC.duplicate() as FontFile
		f.fallbacks = [FONT_BOLD]
		_head = f
	return _head


static func tex(file: String) -> Texture2D:
	if not _tex.has(file):
		_tex[file] = load("res://assets/ui/" + file)
	return _tex[file]


# ドットで描いた 9 スライスの枠（assets/ui/*.png、ドット1つ=2px）。m は枠の余白（px）
static func frame(file: String = "panel.png", m: int = 20, pad: Vector4 = Vector4(22, 18, 22, 18)) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex(file)
	sb.texture_margin_left = m
	sb.texture_margin_right = m
	sb.texture_margin_top = m
	sb.texture_margin_bottom = m
	sb.content_margin_left = pad.x
	sb.content_margin_top = pad.y
	sb.content_margin_right = pad.z
	sb.content_margin_bottom = pad.w
	return sb


static func _btn_box(file: String) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex(file)
	sb.texture_margin_left = 16
	sb.texture_margin_right = 16
	sb.texture_margin_top = 8
	sb.texture_margin_bottom = 8
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 7
	sb.content_margin_bottom = 7
	return sb

const C_PANEL := Color(0.07, 0.08, 0.14, 0.92)
const C_BORDER := Color(0.85, 0.7, 0.4)
const C_TEXT := Color(0.96, 0.94, 0.9)
const C_DIM := Color(0.65, 0.65, 0.7)
const C_GOLD := Color(1.0, 0.85, 0.4)
const C_RED := Color(1.0, 0.4, 0.35)
const C_GREEN := Color(0.5, 1.0, 0.6)
const C_BLUE := Color(0.5, 0.75, 1.0)

static var _theme: Theme


static func theme() -> Theme:
	if _theme:
		return _theme
	var t = Theme.new()
	t.default_font = FONT
	t.default_font_size = 20
	t.set_stylebox("normal", "Button", _btn_box("btn.png"))
	t.set_stylebox("hover", "Button", _btn_box("btn_focus.png"))
	t.set_stylebox("focus", "Button", _btn_box("btn_focus.png"))
	t.set_stylebox("pressed", "Button", _btn_box("btn_pressed.png"))
	t.set_stylebox("hover_pressed", "Button", _btn_box("btn_pressed.png"))
	t.set_stylebox("disabled", "Button", _btn_box("btn_disabled.png"))
	t.set_color("font_hover_pressed_color", "Button", C_GOLD_HI)
	t.set_constant("outline_size", "Button", 4)
	t.set_color("font_outline_color", "Button", Color(0, 0, 0, 0.55))
	t.set_color("font_color", "Button", C_TEXT)
	t.set_color("font_hover_color", "Button", C_GOLD_HI)
	t.set_color("font_focus_color", "Button", C_GOLD_HI)
	t.set_color("font_pressed_color", "Button", Color(1, 1, 1))
	t.set_color("font_disabled_color", "Button", Color(0.45, 0.45, 0.5))
	t.set_stylebox("panel", "Panel", frame())
	t.set_stylebox("panel", "PanelContainer", frame())
	t.set_color("font_color", "Label", C_TEXT)
	t.set_color("default_color", "RichTextLabel", C_TEXT)
	t.set_font("normal_font", "RichTextLabel", FONT)
	t.set_font("bold_font", "RichTextLabel", FONT_BOLD)
	t.set_font_size("normal_font_size", "RichTextLabel", 20)
	t.set_font_size("bold_font_size", "RichTextLabel", 20)
	var track := frame("scroll_track.png", 4, Vector4(6, 0, 6, 0))
	var grab := frame("scroll_grab.png", 4, Vector4(6, 0, 6, 0))
	t.set_stylebox("scroll", "VScrollBar", track)
	t.set_stylebox("grabber", "VScrollBar", grab)
	t.set_stylebox("grabber_highlight", "VScrollBar", grab)
	t.set_stylebox("grabber_pressed", "VScrollBar", grab)
	var st := frame("slider_track.png", 4, Vector4(0, 5, 0, 5))
	var sf := frame("slider_fill.png", 4, Vector4(0, 5, 0, 5))
	t.set_stylebox("slider", "HSlider", st)
	t.set_stylebox("grabber_area", "HSlider", sf)
	t.set_stylebox("grabber_area_highlight", "HSlider", sf)
	t.set_icon("grabber", "HSlider", tex("slider_grab.png"))
	t.set_icon("grabber_highlight", "HSlider", tex("slider_grab_hi.png"))
	t.set_stylebox("focus", "HSlider", frame("btn_focus.png", 16, Vector4.ZERO))
	t.set_color("font_color", "TooltipLabel", C_TEXT)
	t.set_stylebox("panel", "TooltipPanel", frame("panel_small.png", 12, Vector4(10, 6, 10, 6)))
	_theme = t
	return t


static func box(bg: Color, border: Color = Color(0, 0, 0, 0), bw: int = 0, radius: int = 8) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s


static func label(text: String, size: int = 20, color: Color = C_TEXT, bold: bool = false) -> Label:
	var l = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if bold:
		l.add_theme_font_override("font", FONT_BOLD)
	return l


static func outlined(l: Label, outline: int = 6, oc: Color = Color(0, 0, 0, 0.85)) -> Label:
	l.add_theme_constant_override("outline_size", outline)
	l.add_theme_color_override("font_outline_color", oc)
	return l


static func button(text: String, cb: Callable, size: int = 20) -> Button:
	var b = Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.pressed.connect(func() -> void:
		Sfx.play("confirm")
		cb.call())
	b.focus_entered.connect(func() -> void: Sfx.play("select"))
	b.mouse_entered.connect(func() -> void:
		if not b.disabled:
			b.grab_focus())
	return b


static func panel(bg: Color = C_PANEL, border: Color = C_BORDER) -> PanelContainer:
	var p = PanelContainer.new()
	if bg == C_PANEL and border == C_BORDER:
		p.add_theme_stylebox_override("panel", frame())
	else:
		p.add_theme_stylebox_override("panel", box(bg, border, 2, 10))
	return p


# 文字だけのメニュー項目（タイトル画面など）。選ばれた行だけ光の帯と菱形が出る
static func menu_item(text: String, cb: Callable, size: int = 24) -> Button:
	var b := button(text, cb, size)
	var empty := StyleBoxEmpty.new()
	empty.content_margin_top = 6
	empty.content_margin_bottom = 6
	b.add_theme_stylebox_override("normal", empty)
	b.add_theme_stylebox_override("disabled", empty)
	var sel := StyleBoxTexture.new()
	sel.texture = tex("menu_sel.png")
	sel.texture_margin_left = 40
	sel.texture_margin_right = 40
	sel.content_margin_top = 6
	sel.content_margin_bottom = 6
	b.add_theme_stylebox_override("focus", sel)
	b.add_theme_stylebox_override("hover", sel)
	b.add_theme_stylebox_override("pressed", sel)
	b.add_theme_stylebox_override("hover_pressed", sel)
	b.add_theme_font_override("font", font_head())
	b.add_theme_constant_override("outline_size", 6)
	b.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.06, 0.85))
	b.add_theme_color_override("font_disabled_color", Color(0.55, 0.55, 0.6, 0.7))
	return b


# 見出しの文字（明朝・金・影つき）
static func heading(text: String, size: int = 28, color: Color = C_GOLD) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font_head())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", max(4, size / 5))
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.06, 0.9))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 3)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	return l


# 画面の見出し：藍の帯に金の線、左に菱形、明朝の題字
static func title_band(text: String, size: int = 30, sub: String = "") -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(520, size + 26)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r := TextureRect.new()
	r.texture = tex("ribbon.png")
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(r)
	var l := heading(text, size)
	l.position = Vector2(26, 4)
	c.add_child(l)
	if sub != "":
		var s := label(sub, 15, C_DIM)
		# 題字の幅は木に入る前だと 0 になるので、字形から直接測る
		var w := font_head().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		s.position = Vector2(26 + w + 18, 4 + size - 16)
		c.add_child(s)
	return c


# アイテムなどの小さなアイコン（assets/ui/icons、24 ドット×2）
static func icon(name: String, px: float = 40.0) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex("icons/%s.png" % name)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(px, px)
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func item_icon_name(id: String) -> String:
	if id.ends_with("_gel"):
		return "gummy"
	if id == "life_bottle":
		return "bottle"
	if DB.Items.RECIPES.has(id):
		return "food"
	return "starmap"


# 金の区切り線
static func divider(width: float = 360.0) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex("divider.png")
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.custom_minimum_size = Vector2(width, 10)
	r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func rich(text: String, size: int = 20) -> RichTextLabel:
	var r = RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.text = text
	r.add_theme_font_size_override("normal_font_size", size)
	r.add_theme_font_size_override("bold_font_size", size)
	return r


static func full(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c


static func bar(parent: Control, rect: Rect2, ratio: float, fg: Color, bg: Color = Color(0, 0, 0, 0.6)) -> void:
	parent.draw_rect(rect, bg)
	parent.draw_rect(Rect2(rect.position, Vector2(rect.size.x * clamp(ratio, 0.0, 1.0), rect.size.y)), fg)


static func focus_first(container: Node) -> void:
	# 作り直した直後の画面では、消える予定の古いボタンが残っている。そこへカーソルを置くと
	# 次のフレームでカーソルが消え、コントローラーで操作できなくなるので飛ばす
	for c in container.get_children():
		if c.is_queued_for_deletion():
			continue
		if c is Button and not c.disabled:
			c.grab_focus.call_deferred()
			return
		if c is Container:
			for cc in c.get_children():
				if cc is Button and not cc.disabled and not cc.is_queued_for_deletion():
					cc.grab_focus.call_deferred()
					return


# 自己交差などで三角形分割できない多角形は描かない（エラー防止）
static func poly(ci: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	if pts.size() < 3:
		return
	if Geometry2D.triangulate_polygon(pts).is_empty():
		var hull := Geometry2D.convex_hull(pts)
		if hull.size() >= 4:
			ci.draw_colored_polygon(hull, col)
		return
	ci.draw_colored_polygon(pts, col)


# 操作ボタンの表示を含む文字列を、入力方法が切り替わるたびに作り直す
static func live_text(node: Control, make: Callable) -> void:
	node.text = make.call()
	var cb = func() -> void:
		if is_instance_valid(node):
			node.text = make.call()
	Game.input_mode_changed.connect(cb)
	node.tree_exiting.connect(func() -> void:
		if Game.input_mode_changed.is_connected(cb):
			Game.input_mode_changed.disconnect(cb))
