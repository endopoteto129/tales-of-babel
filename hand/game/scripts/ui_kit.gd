# 画面の文字と部品の見た目（画風C）。題字は明朝、数字は太い斜体、説明文だけゴシック
class_name UiKit
extends RefCounted

const CREAM := Color(1.0, 0.95, 0.83)
const GOLD := Color(0.96, 0.76, 0.36)
const CRIMSON := Color(0.83, 0.15, 0.21)
const INK := Color(0.055, 0.06, 0.17)

static var _title: Font
static var _num: Font

# 題字（場所の名前、術技名、敵の名前、勝利など）
static func title_font() -> Font:
	if _title == null:
		_title = (load("res://assets/fonts/ShipporiMinchoB1-Bold.ttf") as Font).duplicate()
		_title.fallbacks = [load("res://assets/fonts/NotoSansJP-Bold.ttf")]
	return _title

# 数字（ダメージ、ヒット数、体力）
static func num_font() -> Font:
	if _num == null:
		_num = (load("res://assets/fonts/InterDisplay-BlackItalic.otf") as Font).duplicate()
		_num.fallbacks = [load("res://assets/fonts/NotoSansJP-Bold.ttf")]
	return _num

static func use(l: Label, f: Font, size := 0) -> Label:
	l.add_theme_font_override("font", f)
	if size > 0:
		l.add_theme_font_size_override("font_size", size)
	return l

# 縁取りは細く、下に落ちる影で背景から離す
static func ink(l: Label, outline: int) -> void:
	l.add_theme_color_override("font_outline_color", Color(INK, 0.9))
	l.add_theme_constant_override("outline_size", int(ceil(outline * 0.6)))
	l.add_theme_color_override("font_shadow_color", Color(INK, 0.55))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 2)

# 両端へ消えていく横帯。明るい背景の上でも文字が読めるよう、文字の下に敷く
static func fade_band(col: Color) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	g.colors = PackedColorArray([Color(col, 0.0), col, col, Color(col, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = g; t.width = 128; t.height = 4
	return t

static func shade(l: Label, alpha: float) -> void:
	var sb := StyleBoxTexture.new()
	sb.texture = fade_band(Color(INK, alpha))
	l.add_theme_stylebox_override("normal", sb)

# 顔の絵の中の、目の高さ（札の中心に来る）
const FACE_Y := {"ren": 0.49, "john": 0.37, "sona": 0.44, "angie": 0.45, "nine": 0.42, "pots": 0.45}

# 斜めに切った顔札
static func face_tile(tex: Texture2D, size: Vector2, base: Color, skew := 0.22) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.size = size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/ui_slant.gdshader")
	m.set_shader_parameter("aspect", size.x / size.y)
	m.set_shader_parameter("skew", skew)
	m.set_shader_parameter("base", base)
	t.material = m
	return t

# 札の顔を差し替える
static func set_face(t: TextureRect, cid: String, tex: Texture2D, base: Color, zoom := 1.25) -> void:
	t.texture = tex
	var m := t.material as ShaderMaterial
	m.set_shader_parameter("base", base)
	m.set_shader_parameter("face_y", FACE_Y.get(cid, 0.42))
	m.set_shader_parameter("zoom", zoom)

# 題字の下を走る紅の線（両端がとがる）。左から伸びて現れる
static func rule(width: float, thick := 3.0) -> Polygon2D:
	var p := Polygon2D.new()
	p.polygon = PackedVector2Array([Vector2(0, thick * 0.5), Vector2(thick * 3.0, 0), Vector2(width, thick * 0.5), Vector2(thick * 3.0, thick)])
	p.color = CRIMSON
	return p
