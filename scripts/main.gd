# ルートノード。画面遷移・フェード・通知・会話オーバーレイを管理する。
class_name Main
extends Node

const SCREENS := {
	"title": "res://scripts/screens/title.gd",
	"map": "res://scripts/screens/map.gd",
	"battle": "res://scripts/battle/battle.gd",
	"camp": "res://scripts/screens/camp.gd",
	"shop": "res://scripts/screens/shop.gd",
	"event": "res://scripts/screens/event.gd",
	"menu": "res://scripts/screens/menu.gd",
	"gameover": "res://scripts/screens/gameover.gd",
	"ending": "res://scripts/screens/ending.gd",
	"demo": "res://scripts/screens/demo.gd",
}

static var inst: Main

var screen: Node
var screen_name := ""
var overlay: CanvasLayer
var fade: ColorRect
var toast_box: VBoxContainer
var busy := false


func _ready() -> void:
	inst = self
	get_tree().root.theme = UI.theme()
	# CanvasLayer の下の画面にはウィンドウのテーマが届かないので、既定のテーマそのものに重ねる
	ThemeDB.get_default_theme().merge_with(UI.theme())
	ThemeDB.get_default_theme().default_font = UI.FONT
	overlay = CanvasLayer.new()
	overlay.layer = 50
	add_child(overlay)
	toast_box = VBoxContainer.new()
	toast_box.position = Vector2(1264 - 560, 170)
	toast_box.size = Vector2(560, 0)
	toast_box.add_theme_constant_override("separation", 6)
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(toast_box)
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 1)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full(fade)
	var fade_layer = CanvasLayer.new()
	fade_layer.layer = 100
	add_child(fade_layer)
	fade_layer.add_child(fade)
	Game.notified.connect(_on_notified)
	add_child(load("res://scripts/ui/touch_controls.gd").new())
	var args = OS.get_cmdline_user_args()
	if "--tutshots" in args:
		add_child(load("res://scripts/tutshots.gd").new())
		return
	if "--shots" in args:
		add_child(load("res://scripts/shots.gd").new())
		return
	if "--gallery" in args:
		add_child(load("res://scripts/gallery.gd").new())
		return
	if "--balance" in args:
		add_child(load("res://scripts/balance.gd").new())
		return
	if "--repro" in args:
		add_child(load("res://scripts/repro.gd").new())
		return
	if "--fieldtest" in args:
		add_child(load("res://scripts/fieldtest.gd").new())
		return
	if "--depthtest" in args:
		add_child(load("res://scripts/depthtest.gd").new())
		return
	if "--ovltest" in args:
		add_child(load("res://scripts/ovltest.gd").new())
		return
	if "--enctest" in args:
		add_child(load("res://scripts/enctest.gd").new())
	if "--telegraphshot" in args:
		add_child(load("res://scripts/telegraphshot.gd").new())
		return
	if "--chaindmg" in args:
		add_child(load("res://scripts/chaindmg.gd").new())
		return
	if "--arteshot" in args:
		add_child(load("res://scripts/arteshot.gd").new())
		return
	if "--chargetest" in args:
		add_child(load("res://scripts/chargetest.gd").new())
	if "--demotest" in args:
		add_child(load("res://scripts/demotest.gd").new())
	if "--kitchenshot" in args:
		add_child(load("res://scripts/kitchenshot.gd").new())
	if "--victoryshot" in args:
		add_child(load("res://scripts/victoryshot.gd").new())
	if "--mysticmovie2" in args:
		add_child(load("res://scripts/mysticmovie2.gd").new())
	if "--battlemovie" in args:
		add_child(load("res://scripts/battlemovie.gd").new())
	if "--mysticmovie" in args:
		add_child(load("res://scripts/mysticmovie.gd").new())
	if "--mysticshot" in args:
		add_child(load("res://scripts/mysticshot.gd").new())
	if "--ovlprobe" in args:
		add_child(load("res://scripts/ovlprobe.gd").new())
	if "--combotut" in args:
		add_child(load("res://scripts/combotuttest.gd").new())
		return
	if "--concepttest" in args:
		add_child(load("res://scripts/concepttest.gd").new())
		return
	if "--roomtest" in args:
		add_child(load("res://scripts/roomtest.gd").new())
		return
	if "--swimshot" in args:
		add_child(load("res://scripts/swimshot.gd").new())
		return
	if "--gateshot" in args:
		add_child(load("res://scripts/gateshot.gd").new())
		return
	if "--econ" in args:
		add_child(load("res://scripts/econ.gd").new())
		return
	if "--fullrun" in args:
		add_child(load("res://scripts/fullrun.gd").new())
		return
	if "--dueltest" in args:
		add_child(load("res://scripts/dueltest.gd").new())
		return
	if "--towntest" in args:
		add_child(load("res://scripts/towntest.gd").new())
		return
	if "--touchtest" in args:
		add_child(load("res://scripts/touchtest.gd").new())
		return
	if "--stagetest" in args:
		add_child(load("res://scripts/stagetest.gd").new())
	if "--bgmtest" in args:
		add_child(load("res://scripts/bgmtest.gd").new())
		return
	if "--uishots" in args:
		add_child(load("res://scripts/uishots.gd").new())
		return
	if "--uitest" in args:
		add_child(load("res://scripts/uitest.gd").new())
		return
	if "--autotest" in args:
		var t: Node = load("res://scripts/autotest.gd").new()
		add_child(t)
		return
	goto("title")


func goto(name: String, params: Dictionary = {}) -> void:
	if busy:
		return
	busy = true
	var tw = create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.25)
	await tw.finished
	if is_instance_valid(screen):
		screen.queue_free()
		await get_tree().process_frame
	clear_toasts_if_needed()
	Bgm.play(Bgm.for_screen(name, params))
	screen = load(SCREENS[name]).new()
	screen_name = name
	if screen.has_method("setup"):
		screen.setup(params)
	add_child(screen)
	move_child(screen, 0)
	var tw2 = create_tween()
	tw2.tween_property(fade, "color:a", 0.0, 0.3)
	await tw2.finished
	busy = false
	_flush_held_toasts()


func clear_toasts_if_needed() -> void:
	pass


# 会話（ストーリー・スキット・焚火会話）を再生する。終わると on_done を呼ぶ。
func play_dialogue(data: Dictionary, on_done: Callable = Callable()) -> Node:
	# 会話中は画面のボタンにフォーカスを残さない（決定キーが二重に効くのを防ぐ）
	get_viewport().gui_release_focus()
	var d: Node = load("res://scripts/ui/dialogue.gd").new()
	d.setup(data)
	overlay.add_child(d)
	if on_done.is_valid():
		d.finished.connect(on_done)
	return d


func play_story(id: String, on_done: Callable = Callable()) -> void:
	if not DB.Story.DATA.has(id):
		if on_done.is_valid():
			on_done.call()
		return
	Game.flags["story_" + id] = true
	var data: Dictionary = DB.Story.DATA[id].duplicate()
	data["mode"] = "story"
	data["id"] = id
	var mood := Bgm.story_bgm(id)
	if mood != "" and Bgm.has_track(mood):
		Bgm.push(mood)
		on_done = _pop_bgm_then.bind(on_done)
	play_dialogue(data, on_done)


func _pop_bgm_then(on_done: Callable) -> void:
	Bgm.pop()
	if on_done.is_valid():
		on_done.call()


# 12-18：戦闘中の称号などのお知らせは、戦闘の画面を出てからまとめて出す（戦いや結果が隠れるため）
var _held_toasts: Array = []


func _on_notified(text: String, kind: String) -> void:
	if Game.quiet:
		return
	if screen_name == "battle":
		_held_toasts.append([text, kind])
		return
	toast(text, kind)


func _flush_held_toasts() -> void:
	if screen_name == "battle" or _held_toasts.is_empty():
		return
	var held := _held_toasts.duplicate()
	_held_toasts.clear()
	for i in range(held.size()):
		await get_tree().create_timer(0.6 + 0.5 * i).timeout
		toast(held[i][0], held[i][1])


# チュートリアルを表示し、閉じられるまで待つ
var tutorial_open := false


func show_tutorial(id: String) -> void:
	tutorial_open = true
	var layer = Control.new()
	UI.full(layer)
	overlay.add_child(layer)
	var dim = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	UI.full(dim)
	layer.add_child(dim)
	var p = UI.panel()
	p.custom_minimum_size = Vector2(700, 0)
	layer.add_child(p)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	var hd := HBoxContainer.new()
	hd.add_theme_constant_override("separation", 14)
	hd.add_child(UI.heading(DB.Tutorials.DATA[id]["title"], 28))
	var tl := UI.label("TUTORIAL　・　メニューの「チュートリアル」で読み返せます", 14, UI.C_DIM)
	tl.size_flags_vertical = Control.SIZE_SHRINK_END
	hd.add_child(tl)
	v.add_child(hd)
	var view := TutorialView.make(id, 640.0, true)
	v.add_child(view)
	# 画面の真ん中に置く（中身の高さが決まってから）
	p.position = Vector2(640 - 370, 40)
	p.ready.connect(func() -> void: p.position = Vector2(640.0 - p.size.x / 2.0, maxf(16.0, 360.0 - p.size.y / 2.0)))
	Sfx.play("confirm", 1.2)
	layer.modulate.a = 0.0
	layer.create_tween().tween_property(layer, "modulate:a", 1.0, 0.15)
	get_viewport().gui_release_focus()
	await get_tree().create_timer(0.35).timeout
	p.position = Vector2(640.0 - p.size.x / 2.0, maxf(16.0, 360.0 - p.size.y / 2.0))
	view.focus_next()
	await view.finished
	Sfx.play("cancel")
	layer.queue_free()
	tutorial_open = false


# 選択肢つきの小窓（物知りの問題など）。選んだ番号を返す
func ask(title: String, question: String, choices: Array) -> int:
	tutorial_open = true
	var layer = Control.new()
	UI.full(layer)
	overlay.add_child(layer)
	var dim = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	UI.full(dim)
	layer.add_child(dim)
	var p = UI.panel()
	p.custom_minimum_size = Vector2(720, 0)
	p.position = Vector2(280, 150)
	layer.add_child(p)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(UI.label(title, 16, UI.C_DIM, true))
	var q = UI.rich(question, 22)
	q.custom_minimum_size = Vector2(680, 0)
	v.add_child(q)
	v.add_child(UI.divider(680))
	var picked := [-1]
	for i in range(choices.size()):
		var k: int = i
		var b := UI.button(str(choices[i]), func() -> void: picked[0] = k, 21)
		b.custom_minimum_size = Vector2(680, 50)
		v.add_child(b)
	Sfx.play("select")
	get_viewport().gui_release_focus()
	await get_tree().create_timer(0.2).timeout
	UI.focus_first(v)
	while picked[0] < 0:
		await get_tree().process_frame
	layer.queue_free()
	tutorial_open = false
	return picked[0]


func toast(text: String, kind: String = "info") -> void:
	var col = UI.C_TEXT
	match kind:
		"title":
			col = UI.C_GOLD
			Sfx.play("levelup", 1.2, -4)
		"buff":
			col = UI.C_BLUE
		"join":
			col = UI.C_GREEN
			Sfx.play("levelup")
		"skit":
			col = Color(1.0, 0.75, 0.9)
	# 右端から差し込む札（左に金の菱形）。画面の右上、地図の下に積む
	var p := PanelContainer.new()
	var sb := UI.frame("toast.png", 12, Vector4(30, 9, 20, 9))
	sb.texture_margin_left = 22
	p.add_theme_stylebox_override("panel", sb)
	var l = UI.outlined(UI.label(text, 18, col, kind in ["title", "join"]), 4)
	p.add_child(l)
	p.modulate.a = 0.0
	# バトル中はボスのHPバーと重ならないよう下げる
	toast_box.position.y = 84.0 if screen and screen.has_method("warning_state") else 170.0
	if screen and screen.has_method("warning_state") and screen.get("ended"):
		toast_box.position.y = 14.0  # リザルトの枠と重ならないよう上へ
	p.size_flags_horizontal = Control.SIZE_SHRINK_END
	toast_box.add_child(p)
	var tw = p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.2)
	tw.tween_interval(3.2)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(p.queue_free)
