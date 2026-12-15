# 設定（BGM・効果音の音量、文字の速さ、画面の揺れ）。user://settings.cfg に保存し、起動時に読み込む。
extends Node

const PATH := "user://settings.cfg"
const TEXT_SPEEDS := [["ゆっくり", 25.0], ["ふつう", 45.0], ["はやい", 80.0], ["一瞬", 1000.0]]

var bgm := 7      # 0〜10
var se := 8       # 0〜10
var text_speed := 1
var shake := true
var event_style := 0   # イベントの見せ方 0: ドットの芝居 1: 立ち絵
var vibrate := true     # コントローラーの振動

# 元の音量（10 段階の 8 で今までと同じ大きさになるようにする基準）
const BGM_BASE_DB := -10.0
const SE_BASE_DB := -6.0


func _ready() -> void:
	var cf := ConfigFile.new()
	if cf.load(PATH) == OK:
		bgm = int(cf.get_value("audio", "bgm", bgm))
		se = int(cf.get_value("audio", "se", se))
		text_speed = int(cf.get_value("game", "text_speed", text_speed))
		shake = bool(cf.get_value("game", "shake", shake))
		event_style = int(cf.get_value("game", "event_style", event_style))
		vibrate = bool(cf.get_value("game", "vibrate", vibrate))
	apply()


func save() -> void:
	var cf := ConfigFile.new()
	cf.set_value("audio", "bgm", bgm)
	cf.set_value("audio", "se", se)
	cf.set_value("game", "text_speed", text_speed)
	cf.set_value("game", "shake", shake)
	cf.set_value("game", "event_style", event_style)
	cf.set_value("game", "vibrate", vibrate)
	cf.save(PATH)


func _db(level: int, base: float) -> float:
	if level <= 0:
		return -80.0
	return base + linear_to_db(level / 8.0)


func apply() -> void:
	Bgm.set_volume(_db(bgm, BGM_BASE_DB))
	Sfx.volume_db = _db(se, SE_BASE_DB)


# コントローラーを震わせる（つながっている全部のパッド）。weak＝高い振動、strong＝低い振動
func rumble(weak: float, strong: float, sec: float) -> void:
	if not vibrate:
		return
	for dev in Input.get_connected_joypads():
		Input.start_joy_vibration(dev, clampf(weak, 0.0, 1.0), clampf(strong, 0.0, 1.0), sec)


func text_cps() -> float:
	return float(TEXT_SPEEDS[clamp(text_speed, 0, TEXT_SPEEDS.size() - 1)][1])


# 設定の画面（タイトル・メニュー・戦闘中のメニューから共通で使う）。parent に VBox を足して返す。
func build_panel(parent: Control, on_back: Callable) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.custom_minimum_size = Vector2(560, 0)
	parent.add_child(v)
	v.add_child(UI.heading("設定", 24))
	var first := _slider_row("BGM の音量", bgm, func(x: int) -> void:
		bgm = x
		apply())
	v.add_child(first)
	v.set_meta("first", first.get_child(1))
	v.add_child(_slider_row("効果音の音量", se, func(x: int) -> void:
		se = x
		apply()
		Sfx.play("select")))
	var ts := UI.button("", func() -> void: pass, 20)
	var upd := func() -> void: ts.text = "文字の速さ：%s" % TEXT_SPEEDS[text_speed][0]
	upd.call()
	ts.pressed.connect(func() -> void:
		text_speed = (text_speed + 1) % TEXT_SPEEDS.size()
		upd.call()
		Sfx.play("select"))
	v.add_child(ts)
	var sh := UI.button("", func() -> void: pass, 20)
	var upd2 := func() -> void: sh.text = "画面の揺れ：%s" % ("あり" if shake else "なし")
	upd2.call()
	sh.pressed.connect(func() -> void:
		shake = not shake
		upd2.call()
		Sfx.play("select"))
	v.add_child(sh)
	var es := UI.button("", func() -> void: pass, 20)
	var upd3 := func() -> void: es.text = "イベントの見せ方：%s" % ("ドットの芝居" if event_style == 0 else "立ち絵")
	upd3.call()
	es.pressed.connect(func() -> void:
		event_style = 1 - event_style
		upd3.call()
		Sfx.play("select"))
	v.add_child(es)
	var vb := UI.button("", func() -> void: pass, 20)
	var upd4 := func() -> void: vb.text = "コントローラーの振動：%s" % ("あり" if vibrate else "なし")
	upd4.call()
	vb.pressed.connect(func() -> void:
		vibrate = not vibrate
		upd4.call()
		if vibrate:
			rumble(0.4, 0.6, 0.15)
		Sfx.play("select"))
	v.add_child(vb)
	v.add_child(UI.button("戻る", func() -> void:
		save()
		on_back.call(), 20))
	return v


# 設定画面の最初の項目（BGM の音量）にカーソルを置く
func focus(v: Control) -> void:
	var f: Control = v.get_meta("first", null)
	if f:
		f.grab_focus()


func _slider_row(title: String, value: int, on_change: Callable) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	var l := UI.label(title, 20)
	l.custom_minimum_size = Vector2(170, 0)
	h.add_child(l)
	var s := HSlider.new()
	s.min_value = 0
	s.max_value = 10
	s.step = 1
	s.value = value
	s.custom_minimum_size = Vector2(260, 32)
	s.focus_mode = Control.FOCUS_ALL
	h.add_child(s)
	var n := UI.label(str(value), 20)
	n.custom_minimum_size = Vector2(40, 0)
	h.add_child(n)
	s.value_changed.connect(func(x: float) -> void:
		n.text = str(int(x))
		on_change.call(int(x)))
	return h
