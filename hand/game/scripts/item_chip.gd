class_name ItemChip extends Control
# レンの札の上に出す、いま選んでいるグミ。○を押している間だけ左右の矢印が出る
var held := false
var _pop := 0.0
var _seen := ""


func bump() -> void: _pop = 1.0

func _process(delta: float) -> void:
	_pop = maxf(0.0, _pop - delta * 5.0)
	var key := "%s%s%s%.2f" % [Items.sel, Items.stock, held, _pop]
	if key != _seen: _seen = key; queue_redraw()

static func gummy(c: CanvasItem, at: Vector2, r: float, id: String, col: Color) -> void:
	var o := Color(0.05, 0.07, 0.19)
	var pts := PackedVector2Array()
	for i in 28:
		var a := TAU * i / 28.0; var q := Vector2(cos(a), sin(a))
		if id == "apple": q *= 1.0 - 0.20 * exp(-pow((a - PI * 1.5) * 3.2, 2.0)) - 0.08 * exp(-pow((a - PI * 0.5) * 3.6, 2.0))
		else: q = Vector2(q.x * 0.86 + 0.34 * pow(q.x, 5.0), q.y * 0.80)
		pts.append(at + q * r)
	c.draw_colored_polygon(pts, col)
	pts.append(pts[0]); c.draw_polyline(pts, o, 2.0, true)
	c.draw_arc(at + Vector2(-0.12, -0.05) * r, r * 0.55, PI * 1.05, PI * 1.45, 8, Color(1, 1, 1, 0.75), 2.0, true)
	if id == "apple":
		c.draw_line(at + Vector2(0, -0.78) * r, at + Vector2(0.16, -1.25) * r, Color(0.35, 0.22, 0.14), 2.0, true)
		c.draw_colored_polygon(PackedVector2Array([at + Vector2(0.14, -1.0) * r, at + Vector2(0.5, -1.35) * r, at + Vector2(0.85, -1.1) * r, at + Vector2(0.5, -0.85) * r]), Color(0.45, 0.75, 0.35))

func _draw() -> void:
	var it: Dictionary = Items.LIST[Items.sel]; var n: int = Items.stock[Items.sel]
	var w := 208.0
	draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w - 8, 34), Vector2(0, 34)]), Color(0.05, 0.07, 0.19, 0.95 if held else 0.78))
	if held: draw_line(Vector2(0, 33), Vector2(w - 8, 33), Color(0.93, 0.80, 0.52), 2.0)
	var fade := Color(1, 1, 1, 1.0 if n > 0 else 0.4)
	_text("○", Vector2(10, 23), 17, Color(1.0, 0.62, 0.62))
	gummy(self, Vector2(42, 18), 10.0 * (1.0 + 0.35 * _pop), it.id, it.col * fade)
	_text(it.name, Vector2(60, 23), 15, fade)
	_text("%d" % n, Vector2(176, 24), 18, Color(1, 0.90, 0.62) * fade)
	if held:
		draw_colored_polygon(PackedVector2Array([Vector2(-14, 17), Vector2(-5, 9), Vector2(-5, 25)]), Color(0.93, 0.80, 0.52))
		draw_colored_polygon(PackedVector2Array([Vector2(w + 12, 17), Vector2(w + 3, 9), Vector2(w + 3, 25)]), Color(0.93, 0.80, 0.52))

func _text(t: String, at: Vector2, sz: int, c: Color) -> void:
	var ft := get_theme_default_font()
	draw_string_outline(ft, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 4, Color(0.05, 0.05, 0.14, c.a))
	draw_string(ft, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)
