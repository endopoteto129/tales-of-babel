class_name StopBalls extends Control
# ボスのHPバーの下に並ぶ球。残っている数だけ看破するとダウンする
const GAP := 26.0
const R := 7.5
var total := 0
var left := 0
var _pop := {}   # 消えた(または戻った)球 -> 経過秒

func put(n: int, of: int) -> void:
	if of != total: total = of; left = n; _pop.clear(); queue_redraw(); return
	if n == left: return
	for i in range(mini(n, left), maxi(n, left)): _pop[i] = 0.0
	left = n; queue_redraw()

func _process(delta: float) -> void:
	if _pop.is_empty(): return
	for i in _pop.keys():
		_pop[i] += delta
		if _pop[i] > 0.45: _pop.erase(i)
	queue_redraw()

func _draw() -> void:
	for i in total:
		var c := Vector2((i - (total - 1) * 0.5) * GAP, 0)
		draw_circle(c, R + 2.0, Color(0.05, 0.07, 0.19, 0.9))
		draw_arc(c, R + 1.0, 0, TAU, 28, Color(0.93, 0.80, 0.52, 0.85), 1.6, true)
		var k: float = clampf(_pop.get(i, 1.0) / 0.45, 0.0, 1.0)
		if i < left:
			draw_circle(c, (R - 1.5) * (k if _pop.has(i) else 1.0), Color(1.0, 0.82, 0.36))
			draw_circle(c + Vector2(-1.8, -2.0), 1.9, Color(1, 1, 0.92, 0.9 * k))
		elif _pop.has(i):   # 割れて広がる光
			draw_circle(c, R * (1.0 + 0.6 * k), Color(1, 1, 1, 0.9 * (1.0 - k)))
			draw_arc(c, R + 16.0 * k, 0, TAU, 28, Color(1.0, 0.85, 0.45, 1.0 - k), 2.5, true)
