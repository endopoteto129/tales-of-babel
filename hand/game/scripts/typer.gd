# 台詞を一文字ずつ出す。句読点で息をつぎ、「…」はゆっくり。言い終わると小さな三角が出る
class_name Typer
extends RefCounted

var label: Label
var mark: Polygon2D
var _tw: Tween
var _done := Callable()
var dur := 0.0       # 言い終わるまでの秒数
var manual := true   # ボタンで送る会話だけ、三角を出す

func _init(l: Label) -> void:
	label = l
	mark = Polygon2D.new(); mark.polygon = PackedVector2Array([Vector2(-8, -5), Vector2(8, -5), Vector2(0, 6)])
	mark.color = Color(0.95, 0.78, 0.38); mark.position = Vector2(1076, 684); mark.visible = false
	l.get_parent().add_child(mark)

func start(t: String, cps := 45.0, done := Callable()) -> void:
	stop(); _done = done
	label.text = t; label.visible_ratio = 0.0; mark.visible = false
	var n := maxi(t.length(), 1)
	_tw = label.create_tween()
	var from := 0
	dur = n / cps
	for i in n:
		var c := t.substr(i, 1)
		var rest := 0.0
		if c == "、": rest = 0.13
		elif c == "…": rest = 0.16
		elif c in "。！？!?": rest = 0.26
		if rest <= 0.0 and i < n - 1: continue
		_tw.tween_property(label, "visible_ratio", float(i + 1) / n, (i + 1 - from) / cps)
		if i < n - 1 and not (t.substr(i + 1, 1) in "」』！？!?"): 
			_tw.tween_interval(rest); dur += rest
		from = i + 1
	_tw.tween_callback(_end)

func typing() -> bool:
	return _tw != null and _tw.is_valid()

func stop() -> void:
	if _tw != null: _tw.kill()
	_tw = null

# 途中で押したら、残りを一度に出す
func skip() -> void:
	stop(); label.visible_ratio = 1.0; _end()

func _end() -> void:
	_tw = null; mark.visible = manual; mark.modulate.a = 1.0
	if _done.is_valid(): _done.call()

func blink(t: float) -> void:
	if mark.visible: mark.position.y = 684.0 + 2.5 * sin(t * 5.0)
