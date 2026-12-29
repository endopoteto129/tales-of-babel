class_name ActRing extends Control
# △(スタイルアクション)がまた使えるまでを示す輪。使えない時に押すと、赤く光って震える
const R := 23.0
var k := 1.0          # 0=使ったばかり 1=使える
var col := Color(1, 0.85, 0.4)
var _deny := 0.0
var _ready_t := 9.0
var _home := Vector2.INF

func deny() -> void: _deny = 0.45

func put(v: float, c: Color) -> void:
	if v >= 1.0 and k < 1.0: _ready_t = 0.0
	k = v; col = c

func _process(delta: float) -> void:
	if _home == Vector2.INF: _home = position
	_deny = maxf(0.0, _deny - delta); _ready_t += delta
	position = _home + Vector2(sin(_deny * 90.0) * 9.0 * (_deny / 0.45), 0)
	modulate.a = move_toward(modulate.a, 1.0 if k < 1.0 or _deny > 0.0 or _ready_t < 0.45 else 0.0, delta * 6.0)   # 使える間は出さない
	visible = modulate.a > 0.01
	queue_redraw()

func _draw() -> void:
	var d := _deny / 0.45; var red := Color(1.0, 0.16, 0.20)
	if d > 0.0:
		for i in 4: draw_arc(Vector2.ZERO, R, 0, TAU, 48, Color(red, 0.20 * d), 12.0 + i * 7.0, true)
	draw_circle(Vector2.ZERO, R + 6.0, Color(0.05, 0.07, 0.19, 0.72))
	draw_arc(Vector2.ZERO, R, 0, TAU, 48, Color(1, 1, 1, 0.16).lerp(Color(red, 0.55), d), 7.0, true)
	var c := col.lightened(0.15).lerp(red, d)
	if k > 0.0: draw_arc(Vector2.ZERO, R, -PI / 2, -PI / 2 + TAU * k, 48, c, 7.0, true)
	if _ready_t < 0.45: draw_arc(Vector2.ZERO, R + 26.0 * _ready_t / 0.45, 0, TAU, 48, Color(1, 0.95, 0.75, 1.0 - _ready_t / 0.45), 3.0, true)
	var t := PackedVector2Array([Vector2(0, -9), Vector2(8.5, 6), Vector2(-8.5, 6), Vector2(0, -9)])   # △
	draw_polyline(t, Color(0.55, 0.95, 0.75).lerp(Color(1, 0.7, 0.7), d) if k >= 1.0 or d > 0.0 else Color(0.62, 0.64, 0.74), 2.4, true)
