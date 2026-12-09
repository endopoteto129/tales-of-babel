# 体験版（バトル）。タイトルの「体験版」から入る。
# step 0：案内 → 第一戦（初期戦闘のチュートリアル）→ step 1：後半戦の案内 → 第二戦（第七層の仲間・8チャージ・OVL・秘奥義）→ step 2：おわり
# 体験版の間は Game.demo = true で、セーブはしない。
extends Control

var step := 0
var lost := false
var t := 0.0
var stars: Array = []
var box: VBoxContainer


func setup(p: Dictionary) -> void:
	step = int(p.get("step", 0))
	lost = bool(p.get("lost", false))


func _ready() -> void:
	UI.full(self)
	Game.demo = true
	for i in range(120):
		stars.append(Vector3(randf() * 1280, randf() * 720, randf()))
	var head = UI.title_band("体験版 ― バトル", 34, "テイルズ オブ バベル")
	head.position = Vector2(0, 26)
	head.custom_minimum_size = Vector2(620, 62)
	add_child(head)
	var p := UI.panel()
	p.position = Vector2(190, 120)
	p.custom_minimum_size = Vector2(900, 0)
	add_child(p)
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	p.add_child(box)
	_build()


func _build() -> void:
	var title := ""
	var text := ""
	var buttons: Array = []
	if lost:
		title = "全滅……"
		text = "もう一度挑戦しますか？"
		buttons = [["もう一度", func() -> void: _start(step)], ["タイトルへ", _to_title]]
	else:
		match step:
			0:
				title = "バトルの美味しいところを、ふたつの戦いで"
				text = "[b]第一戦　はじめての戦い[/b]\n第一層の草原。ガードでためて、術技をつなぐ「術技コンボ」を練習します。\n\n[b]第二戦　後半戦[/b]\n第七層の力をそなえた仲間たちと、強敵に挑みます。\n8段までつながる術技コンボ、オーバーリミッツ、秘奥義をどうぞ。"
				buttons = [["第一戦からはじめる", func() -> void: _start(1)], ["後半戦から遊ぶ", func() -> void: _start(2)], ["タイトルへ", _to_title]]
			1, 2:
				title = "第一戦クリア！　次は後半戦　第七層の仲間たちと"
				text = ("[b]8チャージ[/b]　%s 長押しで玉が8つまでたまり、%s で8つの術技を続けて放ちます。\n" % [Game.btn("guard"), Game.btn("attack")]) \
					+ ("[b]オーバーリミッツ[/b]　OVLゲージは最初から満タン。%s で発動すると、ためが超高速になり、のけぞらなくなります。\n" % Game.btn("overlimit")) \
					+ ("[b]秘奥義[/b]　OVL中に画面上の秘奥義ゲージをため、もう一度 %s。1段で単独、3段で3人の合体秘奥義。\n" % Game.btn("overlimit")) \
					+ ("[b]共鳴秘技[/b]　絆ゲージも満タン。%s で仲間との合体技。　[b]仲間スキル[/b]　%s で仲間に交代。" % [Game.btn("link"), Game.btn("skill")])
				buttons = [["後半戦をはじめる", func() -> void: _start(2)], ["タイトルへ", _to_title]]
			_:
				title = "体験版はここまで"
				text = "遊んでくれて、ありがとうございました。\n\n本編では、レンと仲間たちが七つの層を昇りながら、少しずつ背中を預け合っていきます。\nスキット、焚火、町の人々との出会いも、ぜひ「はじめから」で。"
				buttons = [["もう一度　後半戦", func() -> void: _start(2)], ["もう一度　第一戦から", func() -> void: _start(1)], ["タイトルへ", _to_title]]
	box.add_child(UI.heading(title, 28))
	var r := UI.rich(text, 20)
	r.custom_minimum_size = Vector2(860, 0)
	box.add_child(r)
	box.add_child(UI.divider(860))
	for b in buttons:
		var bt := UI.button(b[0], b[1], 22)
		bt.custom_minimum_size = Vector2(860, 52)
		box.add_child(bt)
	UI.focus_first(box)


# 第一戦：第一層のはじめての戦い（術技コンボの練習つき）。第二戦：第七層のパーティで、第六層のボスに挑む
func _start(stage: int) -> void:
	Sfx.play("confirm")
	Game.demo = true
	if stage == 1:
		Game.debug_setup(1, false)
		Game.demo = true
		Game.flags["demo_stage"] = 1
		Main.inst.goto("battle", {"enemies": DB.floor_data(1)["groups"][0], "kind": "battle"})
	else:
		Game.debug_setup(7, false)
		Game.demo = true
		Game.flags["demo_stage"] = 2
		for k in DB.Tutorials.DATA:
			Game.flags["tut_" + k] = true
		Game.flags.erase("tut_mystic")
		Game.flags["bond_gauge"] = 300.0
		Game.flags["ovl_gauge"] = 100.0
		Game.full_heal_party()
		Main.inst.goto("battle", {"enemies": DB.floor_data(6)["boss"], "kind": "boss", "scale": DEMO_BOSS_SCALE, "demo": true})


const DEMO_BOSS_SCALE := 0.65


func _to_title() -> void:
	Sfx.play("cancel")
	Game.demo = false
	Main.inst.goto("title", {})


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.03, 0.03, 0.09))
	for s in stars:
		var a: float = 0.3 + 0.5 * (0.5 + 0.5 * sin(t * (0.8 + s.z) + s.x))
		draw_circle(Vector2(s.x, s.y), 0.8 + s.z * 1.4, Color(1, 0.95, 0.85, a))
