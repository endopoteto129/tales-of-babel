# フィールド最初の2戦で、操作を1つずつ案内する（できたら✓を出して次へ）
extends Node

const STEPS := {
	1: [
		{"key": "hit", "n": 3, "text": "□：通常攻撃　当てると AG（画面下のゲージ）がたまる", "solo": true},
		{"key": "ag", "n": 1, "text": "□ を当て続けて AG を1段ためよう", "solo": true},
		{"key": "arte", "n": 1, "text": "△：術技　AG 1段で1つ出せる", "solo": true},
		{"key": "win", "n": 1, "text": "残りの敵を倒そう"},
	],
	2: [
		{"key": "dodge", "n": 2, "text": "×：回避（大きく動く）"},
		{"key": "just_dodge", "n": 1, "text": "攻撃が当たる直前に ×：ジャスト回避で AG が一気に最大"},
		{"key": "chain", "n": 1, "text": "AG が2段あれば △ 連打：術技がつながる"},
		{"key": "win", "n": 1, "text": "残りの敵を倒そう"},
	],
	# ポッツを呼べる物語のバトル（--storycall）
	11: [
		{"key": "hit", "n": 3, "text": "□：攻撃"},
		{"key": "arte", "n": 1, "text": "□ を続けて押すと、そのまま術技につながる"},
		{"key": "dodge", "n": 1, "text": "×：回避　赤い範囲から離れよう"},
		{"key": "win", "n": 1, "text": "残りの敵を倒そう"},
	],
	12: [
		{"key": "call", "n": 1, "text": "敵の頭上に印が出たら L1：ポッツが技を止める"},
		{"key": "just_dodge", "n": 1, "text": "攻撃が当たる直前に ×：ジャスト回避で反撃が強くなる"},
		{"key": "win", "n": 1, "text": "残りの敵を倒そう"},
	],
	# 第2層、アンジーとソナが加わった最初の戦闘
	3: [
		{"key": "switch", "n": 2, "text": "R1：仲間と交代　入ってくる仲間が交代攻撃を出す"},
		{"key": "boost", "n": 1, "text": "交代攻撃で敵の弱点を突こう（突進・詠唱・飛行・装甲）"},
		{"key": "link", "n": 1, "text": "術技チェーンを撃ち切った直後に R1：連携交代"},
		{"key": "strike", "n": 1, "text": "ブレイクした敵や弱った敵に ▼ が出たら L1：連携フィニッシュ"},
	],
}

var battle: Node
var steps: Array = []
var i := 0
var count := 0
var next_t := -1.0
var step_t := 0.0
var panel: Panel
var head: Label
var body: RichTextLabel
var bar: ProgressBar

func setup(b: Node, which: int) -> Node:
	battle = b
	steps = STEPS.get(which, [])
	return self

func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 6
	add_child(layer)
	panel = Panel.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.06, 0.07, 0.17, 0.78)
	st.border_color = Color(0.8, 0.16, 0.22, 0.95)
	st.border_width_left = 4
	panel.add_theme_stylebox_override("panel", st)
	# 右上：中央上の敵の体力バー、左上のヒット数と重ならない位置
	panel.anchor_left = 1.0; panel.anchor_right = 1.0
	panel.position = Vector2(-520, 84)
	panel.size = Vector2(500, 96)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(panel)
	head = _lbl(17, Color(1.0, 0.85, 0.4))
	head.position = Vector2(18, 6)
	panel.add_child(head)
	body = RichTextLabel.new()   # ボタンは絵で見せる（文字の□は線が細くて読めなかった）
	body.bbcode_enabled = true
	body.scroll_active = false
	body.add_theme_font_override("normal_font", preload("res://assets/fonts/NotoSansJP-Bold.ttf"))
	body.add_theme_font_size_override("normal_font_size", 20)
	body.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.08))
	body.add_theme_constant_override("outline_size", 6)
	body.position = Vector2(18, 32)
	body.size = Vector2(470, 62)
	body.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY   # 長い説明が画面の右に切れていた
	panel.add_child(body)
	_show()

func _lbl(sz: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", preload("res://assets/fonts/NotoSansJP-Bold.ttf"))
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.08))
	l.add_theme_constant_override("outline_size", 6)
	return l

# 文中のボタン名を、左下の一覧と同じ絵に置き換える
func _fmt(t: String) -> String:
	var out := ""
	var k := 0
	while k < t.length():
		if t.substr(k, 2) in ["R1", "L1"]:
			out += battle.hud.btn(t.substr(k, 2)); k += 2
		elif t[k] in ["△", "×", "□"]:
			out += battle.hud.btn(t[k]); k += 1
		else:
			out += t[k]; k += 1
	return out

func _show() -> void:
	if i >= steps.size():
		battle.tut_solo = false
		var tw := create_tween()
		tw.tween_property(panel, "modulate:a", 0.0, 0.5)
		return
	var s: Dictionary = steps[i]
	count = 0
	step_t = 0.0
	var was_solo: bool = battle.tut_solo
	battle.tut_solo = s.get("solo", false)
	var many: bool = battle.party.size() > 1
	if many and i == 0 and battle.tut_solo:
		battle.hud.chat("angie", "まずはレンだけでやってみて。あたしたちは見てるから！")
	elif many and was_solo and not battle.tut_solo:
		battle.hud.chat("angie", "よし、ここからは全員でいくわよ！")
	head.text = "操作ガイド　%d / %d" % [i + 1, steps.size()]
	body.text = _fmt(s.text) + ("（0 / %d）" % int(s.n) if int(s.n) > 1 else "")
	body.add_theme_color_override("default_color", Color.WHITE)
	panel.modulate.a = 1.0
	panel.scale = Vector2(1, 1)
	if s.get("fill", false):
		# ブーストの練習：操作キャラ以外の1人のゲージを満タンにしておく
		for f in battle._alive_party():
			if f != battle.ctrl:
				f.boost = 100.0
				break

func note(key: String) -> void:
	if i >= steps.size() or next_t > 0.0:
		return
	var s: Dictionary = steps[i]
	if key != s.key and key != "win":
		return
	count += 1
	if int(s.n) > 1 and count < int(s.n):
		body.text = "%s（%d / %d）" % [_fmt(s.text), count, int(s.n)]
	if count >= int(s.n) or key == "win":
		print("TUT %d step %d done (%s)" % [steps.size(), i + 1, key])
		body.text = "✓ " + _fmt(s.text)
		body.add_theme_color_override("default_color", Color(1.0, 0.82, 0.42))
		Game.sfx("select", -4, 1.4)
		next_t = 0.9 if key != "win" else 99.0

func _process(delta: float) -> void:
	step_t += delta
	# 自動テスト：ボタン操作でしか進まない手順は、少し待って進めたことにする
	if battle.auto and i < steps.size() and next_t <= 0.0 and steps[i].key in ["arte", "lock", "switch", "dodge", "strike", "ag", "chain", "just_dodge", "boost", "link"] and step_t > 1.5:
		note(steps[i].key)
	if next_t > 0.0:
		next_t -= delta / max(Engine.time_scale, 0.001)
		if next_t <= 0.0:
			next_t = -1.0
			i += 1
			_show()
