# キャンプメニュー（ステータス・術技・スキルツリー・称号・アイテム・隊列・システム）
extends Control

const TABS := ["パーティ", "ステータス", "術技", "スキルツリー", "称号", "アイテム", "隊列", "チュートリアル", "システム"]

var params: Dictionary
var tab := 0
var cidx := 0
var tabs_box: VBoxContainer
var content: Control
var char_bar: HBoxContainer
var slot_sel := -1


func setup(p: Dictionary) -> void:
	params = p


func _ready() -> void:
	UI.full(self)
	var bgc = ColorRect.new()
	bgc.color = Color(0.05, 0.06, 0.11)
	UI.full(bgc)
	add_child(bgc)
	# 背景：いる層の遠景（ドット絵）を暗く敷く
	var fm: Dictionary = DB.FieldMaps.MAPS.get(Game.floor_num, {})
	var bgp := "res://assets/field_bg/%s.png" % fm.get("theme", "")
	if ResourceLoader.exists(bgp):
		var bt := TextureRect.new()
		bt.texture = load(bgp)
		bt.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		bt.stretch_mode = TextureRect.STRETCH_SCALE
		UI.full(bt)
		bt.modulate = Color(0.42, 0.42, 0.5)
		bt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bt)
	# 左の項目と右の中身を、金の縁の板に載せる
	for rr in [Rect2(10, 70, 218, 446), Rect2(232, 70, 1038, 640), Rect2(10, 522, 218, 188)]:
		var pn := Panel.new()
		pn.add_theme_stylebox_override("panel", UI.frame())
		pn.position = rr.position
		pn.size = rr.size
		pn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(pn)
	var head = UI.title_band("メニュー", 30)
	head.position = Vector2(0, 12)
	head.custom_minimum_size = Vector2(250, 54)
	add_child(head)
	# 左下：いる層・所持金・プレイ時間
	var info := VBoxContainer.new()
	info.position = Vector2(30, 540)
	info.custom_minimum_size = Vector2(180, 0)
	info.add_theme_constant_override("separation", 4)
	add_child(info)
	info.add_child(UI.label("現在地", 14, UI.C_DIM))
	var fname: String = str(DB.floor_data(Game.floor_num).get("name", "")) + " "
	info.add_child(UI.heading(fname.get_slice(" ", 0), 22, UI.C_TEXT))
	info.add_child(UI.label(fname.get_slice(" ", 1), 16, UI.C_TEXT))
	info.add_child(UI.divider(170))
	var gh := HBoxContainer.new()
	gh.add_theme_constant_override("separation", 6)
	gh.add_child(UI.icon("gald", 28))
	var g := UI.label("%d ガルド" % Game.gald, 18, UI.C_GOLD, true)
	gh.add_child(g)
	info.add_child(gh)
	var pt := int(Game.play_time)
	info.add_child(UI.label("プレイ時間 %d:%02d:%02d" % [pt / 3600, pt / 60 % 60, pt % 60], 14, UI.C_DIM))
	tabs_box = VBoxContainer.new()
	tabs_box.position = Vector2(26, 86)
	tabs_box.custom_minimum_size = Vector2(186, 0)
	tabs_box.add_theme_constant_override("separation", 1)
	add_child(tabs_box)
	for i in range(TABS.size()):
		var idx = i
		tabs_box.add_child(UI.button(TABS[i], func() -> void:
			tab = idx
			_rebuild(), 18))
	var close_btn = UI.button("", _close, 18)
	UI.live_text(close_btn, func() -> String: return "閉じる " + Game.btn("pause"))
	tabs_box.add_child(close_btn)
	char_bar = HBoxContainer.new()
	char_bar.position = Vector2(240, 24)
	char_bar.add_theme_constant_override("separation", 8)
	add_child(char_bar)
	content = Control.new()
	content.position = Vector2(240, 80)
	content.size = Vector2(1020, 620)
	add_child(content)
	_rebuild()
	UI.focus_first(tabs_box)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("menu"):
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	Sfx.play("cancel")
	Main.inst.goto(params.get("back", "map"), {})


func _cid() -> String:
	return Game.party[clampi(cidx, 0, Game.party.size() - 1)]["id"]


func _rebuild() -> void:
	# 今開いている項目は、ボタンを金の地にして示す
	for i in range(tabs_box.get_child_count()):
		var tb: Button = tabs_box.get_child(i)
		if i == tab:
			# カーソル（金の地）と見分けられるよう、開いている項目は藍の地に金の文字と下線だけ
			tb.add_theme_stylebox_override("normal", UI.frame("tab_on.png", 8, Vector4(22, 7, 22, 7)))
			tb.add_theme_color_override("font_color", UI.C_GOLD)
		else:
			tb.remove_theme_stylebox_override("normal")
			tb.remove_theme_color_override("font_color")
	for c in content.get_children():
		c.queue_free()
	for c in char_bar.get_children():
		c.queue_free()
	if tab in [1, 2, 3, 4]:
		for i in range(Game.party.size()):
			var m: Dictionary = Game.party[i]
			var idx = i
			var b = UI.button(DB.cname(m["id"]) + (" ●" if m["sp"] > 0 and tab == 3 else ""), func() -> void:
				cidx = idx
				slot_sel = -1
				_rebuild(), 18)
			if i == cidx:
				b.add_theme_color_override("font_color", UI.C_GOLD)
			# 名前の左に顔アイコン
			var face := Portrait.new()
			face.face = true
			face.setup(m["id"], "normal")
			face.custom_minimum_size = Vector2(34, 34)
			face.size = Vector2(34, 34)
			face.position = Vector2(4, 3)
			face.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(face)
			b.alignment = HORIZONTAL_ALIGNMENT_RIGHT
			b.custom_minimum_size = Vector2(b.get_minimum_size().x + 44, 40)
			char_bar.add_child(b)
	match tab:
		0:
			_party()
		1:
			_status()
		2:
			_artes()
		3:
			_tree()
		4:
			_titles()
		5:
			_items()
		6:
			_formation()
		7:
			_tutorials()
		8:
			_system()


# 仲間を並べて見る一覧。札を選ぶとその仲間のステータスへ
func _party() -> void:
	var n: int = Game.party.size()
	var cols: int = 4 if n <= 4 else 3
	var cw: float = (1020.0 - (cols - 1) * 12.0) / cols
	var one_row: bool = n <= cols
	var ch: float = 612.0 if one_row else 300.0
	var ph: float = 400.0 if one_row else 128.0   # 上半身の窓の高さ
	var active: Array = Game.active_party().map(func(m) -> String: return m["id"])
	for i in range(n):
		var m: Dictionary = Game.party[i]
		var cid: String = m["id"]
		var idx := i
		var card := Button.new()
		card.position = Vector2((i % cols) * (cw + 12.0), (i / cols) * (ch + 12.0))
		card.size = Vector2(cw, ch)
		card.add_theme_stylebox_override("normal", UI.frame())
		card.pressed.connect(func() -> void:
			cidx = idx
			tab = 1
			Sfx.play("confirm")
			_rebuild())
		content.add_child(card)
		# 上半身
		var clip := Control.new()
		clip.clip_contents = true
		clip.position = Vector2(10, 10)
		clip.size = Vector2(cw - 20, ph)
		clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(clip)
		var bg := ColorRect.new()
		bg.color = DB.ccolor(cid).darkened(0.55)
		bg.size = clip.size
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip.add_child(bg)
		var por := Portrait.new()
		por.setup(cid, "smile")
		# 立ち絵は余白が広いので、拡大して上半身を窓に収める
		var zw: float = (cw - 20) * (1.7 if one_row else 1.5)
		por.size = Vector2(zw, zw * 1.25)
		por.position = Vector2(-(zw - (cw - 20)) / 2.0, -zw * 1.25 * (0.05 if one_row else 0.04))
		por.mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip.add_child(por)
		var v := VBoxContainer.new()
		v.position = Vector2(16, ph + 18)
		v.custom_minimum_size = Vector2(cw - 32, 0)
		v.add_theme_constant_override("separation", 3)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(v)
		var top := HBoxContainer.new()
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(top)
		var nl := UI.heading(DB.cname(cid), 22, DB.ccolor(cid).lightened(0.45))
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(nl)
		top.add_child(UI.label("Lv%d" % int(m["level"]), 20, UI.C_GOLD_HI, true))
		var tt: String = DB.title(m["title"])["name"] if str(m.get("title", "")) != "" else "称号なし"
		v.add_child(UI.label(tt, 14, UI.C_GOLD))
		for bar in [["HP", float(m["hp"]) / maxf(1.0, Game.max_hp(cid)), Color(0.45, 0.85, 0.45), "%d/%d" % [m["hp"], Game.max_hp(cid)]],
				["TP", float(m["tp"]) / maxf(1.0, Game.max_tp(cid)), Color(0.45, 0.7, 1.0), "%d/%d" % [m["tp"], Game.max_tp(cid)]],
				["EXP", float(m["exp"]) / maxf(1.0, Game.exp_to_next(int(m["level"]))), Color(0.95, 0.8, 0.4), ""]]:
			v.add_child(_mini_bar(bar[0], bar[1], bar[2], bar[3], cw - 32))
		var tags: Array = []
		if cid in active:
			tags.append("戦闘メンバー")
		if int(m["sp"]) > 0:
			tags.append("SP %d あり" % int(m["sp"]))
		v.add_child(UI.label("　".join(tags), 14, UI.C_GREEN if int(m["sp"]) > 0 else UI.C_DIM))


func _mini_bar(lbl: String, k: float, col: Color, txt: String, w: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, 18)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UI.label(lbl, 13, UI.C_DIM)
	l.position = Vector2(0, -1)
	c.add_child(l)
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.6)
	bg.position = Vector2(36, 6)
	bg.size = Vector2(w - 36 - (70 if txt != "" else 0), 7)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(bg)
	var fg := ColorRect.new()
	fg.color = col
	fg.position = bg.position
	fg.size = Vector2(bg.size.x * clampf(k, 0.0, 1.0), 7)
	fg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(fg)
	if txt != "":
		var t := UI.label(txt, 13, UI.C_TEXT)
		t.position = Vector2(w - 66, -1)
		c.add_child(t)
	return c


func _status() -> void:
	var cid = _cid()
	var m = Game.member(cid)
	var c: Dictionary = DB.chara(cid)
	var por = Portrait.new()
	por.size = Vector2(320, 380)
	por.position = Vector2(0, 40)
	por.setup(cid, "")
	content.add_child(por)
	var v = VBoxContainer.new()
	v.position = Vector2(360, 0)
	v.custom_minimum_size = Vector2(640, 0)
	v.add_theme_constant_override("separation", 6)
	content.add_child(v)
	v.add_child(UI.heading(c["full_name"], 32, DB.ccolor(cid).lightened(0.45)))
	var tt: String = DB.title(m["title"])["name"] if m["title"] != "" else "なし"
	v.add_child(UI.label("称号：" + tt, 18, UI.C_GOLD))
	v.add_child(UI.label("Lv %d　　EXP %d / %d　　SP %d" % [m["level"], m["exp"], Game.exp_to_next(m["level"]), m["sp"]], 20))
	var g = GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 30)
	v.add_child(g)
	var names = {"hp": "最大HP", "tp": "最大TP", "atk": "攻撃力", "def": "防御力", "matk": "魔攻", "mdef": "魔防", "agi": "素早さ"}
	for k in ["hp", "tp", "atk", "def", "matk", "mdef", "agi"]:
		g.add_child(UI.label(names[k], 18, UI.C_DIM))
		g.add_child(UI.label(str(int(Game.stat(cid, k))), 20, UI.C_TEXT, true))
	v.add_child(UI.label("HP %d / %d　　TP %d / %d" % [m["hp"], Game.max_hp(cid), m["tp"], Game.max_tp(cid)], 18))
	v.add_child(UI.divider(600))
	var prof = UI.label(c["profile"], 18)
	prof.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prof.custom_minimum_size = Vector2(640, 0)
	v.add_child(prof)
	v.add_child(UI.divider(600))
	var bonds: Array = []
	for o in Game.party:
		if o["id"] != cid:
			bonds.append("%s %d" % [DB.cname(o["id"]), Game.get_bond(cid, o["id"])])
	if not bonds.is_empty():
		v.add_child(UI.label("絆：" + "　".join(bonds), 17, Color(1, 0.75, 0.9)))


func _artes() -> void:
	var cid = _cid()
	var m = Game.member(cid)
	var v = VBoxContainer.new()
	v.custom_minimum_size = Vector2(1000, 0)
	v.add_theme_constant_override("separation", 6)
	content.add_child(v)
	v.add_child(UI.heading("術技セット", 24))
	v.add_child(UI.label("バトル中：それぞれのボタンで出す（%s / %s / %s / %s）" % [Game.key("arte1"), Game.key("arte2"), Game.key("arte3"), Game.key("arte4")], 15, UI.C_DIM))
	if cid != "ren":
		v.add_child(UI.label("※仲間は自動で術技を使う。セットした順に優先され、戦闘中に%sで1番目を指示できる。" % Game.key("allies"), 15, UI.C_DIM))
	var hb = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	v.add_child(hb)
	var slot_names = [Game.key("arte1"), Game.key("arte2"), Game.key("arte3"), Game.key("arte4")]
	for i in range(4):
		var aid: String = m["slots"][i]
		var nm: String = DB.arte(aid)["name"] if aid != "" else "（なし）"
		var idx = i
		var b = UI.button("%s\n%s" % [slot_names[i], nm], func() -> void:
			slot_sel = idx
			_rebuild(), 17)
		b.custom_minimum_size = Vector2(240, 64)
		if slot_sel == i:
			b.add_theme_color_override("font_color", UI.C_GOLD)
		hb.add_child(b)
	v.add_child(UI.label("習得済みの術技" + ("（セットする術技を選んでください）" if slot_sel >= 0 else "（先に上のスロットを選択）"), 17, UI.C_DIM))
	var sc = ScrollContainer.new()
	sc.custom_minimum_size = Vector2(1000, 420)
	v.add_child(sc)
	var lv = VBoxContainer.new()
	sc.add_child(lv)
	for aid in m["artes"]:
		var a: Dictionary = DB.arte(aid)
		var id: String = aid
		var b2 = UI.button("【%s】%s　TP%d　―　%s" % [DB.Artes.KIND_NAME[a["kind"]], a["name"], a["tp"], a["desc"]], func() -> void:
			if slot_sel >= 0:
				for j in range(4):
					if m["slots"][j] == id:
						m["slots"][j] = ""
				m["slots"][slot_sel] = id
				slot_sel = -1
				_rebuild(), 17)
		b2.alignment = HORIZONTAL_ALIGNMENT_LEFT
		lv.add_child(b2)


func _tree() -> void:
	var cid = _cid()
	var m = Game.member(cid)
	var nodes: Array = DB.tree(cid)
	content.add_child(UI.heading("%s のスキルツリー　　SP：%d" % [DB.cname(cid), m["sp"]], 24))
	var desc = UI.rich("ノードを選んで習得（SPはレベルアップと層の踏破で増える）", 17)
	desc.position = Vector2(620, 60)
	desc.custom_minimum_size = Vector2(390, 200)
	content.add_child(desc)
	var canvas = TreeCanvas.new()
	canvas.position = Vector2(0, 50)
	canvas.size = Vector2(600, 560)
	canvas.nodes = nodes
	canvas.learned = m["nodes"]
	content.add_child(canvas)
	for n in nodes:
		var nd: Dictionary = n
		var learned: bool = nd["id"] in m["nodes"]
		var avail = not learned
		for r in nd["req"]:
			if not r in m["nodes"]:
				avail = false
		var b = Button.new()
		b.text = nd["name"] + ("" if learned else "\nSP%d" % nd["cost"])
		b.add_theme_font_size_override("font_size", 15)
		b.position = canvas.pos_of(nd) - Vector2(80, 30) + Vector2(0, 50)
		b.custom_minimum_size = Vector2(160, 60)
		if learned:
			b.add_theme_color_override("font_color", UI.C_GOLD)
			b.add_theme_stylebox_override("normal", UI._btn_box("btn_pressed.png"))
			b.add_theme_color_override("font_color", UI.C_GOLD_HI)
		elif avail:
			b.add_theme_color_override("font_color", Color(0.7, 0.88, 1.0))
		else:
			b.modulate = Color(0.6, 0.6, 0.68)
		b.focus_entered.connect(func() -> void:
			Sfx.play("select")
			desc.text = "[b]%s[/b]\n%s\n\n必要SP：%d\n%s" % [nd["name"], nd["desc"], nd["cost"], "習得済み" if learned else ("習得できる" if avail and m["sp"] >= nd["cost"] else "前提の習得かSPが必要")])
		b.mouse_entered.connect(b.grab_focus)
		b.pressed.connect(func() -> void:
			if Game.learn_node(cid, nd["id"]):
				Sfx.play("levelup")
				Main.inst.toast("%s：%s を習得！" % [DB.cname(cid), nd["name"]], "info")
				_rebuild()
			else:
				Sfx.play("cancel"))
		content.add_child(b)


class TreeCanvas extends Control:
	var nodes: Array = []
	var learned: Array = []

	func pos_of(n: Dictionary) -> Vector2:
		var p: Vector2 = n["pos"]
		return Vector2(110 + p.x * 190, 40 + p.y * 110)

	# 星図のように：うしろに小さな星を散らし、習得した道は金の光の線でつなぐ
	func _draw() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for i in range(70):
			var p := Vector2(rng.randf() * size.x, rng.randf() * size.y)
			var s: float = 2.0 if rng.randf() < 0.2 else 1.0
			draw_rect(Rect2(p.floor(), Vector2(s, s) * 2.0), Color(0.8, 0.85, 1.0, rng.randf_range(0.15, 0.5)))
		for n in nodes:
			for r in n["req"]:
				for o in nodes:
					if o["id"] == r:
						var lit: bool = r in learned
						if lit:
							draw_line(pos_of(o), pos_of(n), Color(1, 0.8, 0.35, 0.25), 10.0)
							draw_line(pos_of(o), pos_of(n), Color(1, 0.88, 0.5, 0.95), 3.0)
						else:
							draw_dashed_line(pos_of(o), pos_of(n), Color(0.7, 0.75, 1.0, 0.35), 2.0, 8.0)


func _titles() -> void:
	var cid = _cid()
	var m = Game.member(cid)
	var v = VBoxContainer.new()
	v.custom_minimum_size = Vector2(1000, 0)
	content.add_child(v)
	v.add_child(UI.heading("称号　所持 %d" % m["titles"].size(), 24))
	v.add_child(UI.label("セットすると能力が上がります", 15, UI.C_DIM))
	var sc = ScrollContainer.new()
	sc.custom_minimum_size = Vector2(1000, 560)
	v.add_child(sc)
	var lv = VBoxContainer.new()
	lv.add_theme_constant_override("separation", 4)
	sc.add_child(lv)
	for tid in m["titles"]:
		var td: Dictionary = DB.title(tid)
		var bonus: Array = []
		var names = {"hp": "HP", "tp": "TP", "atk": "攻", "def": "防", "matk": "魔攻", "mdef": "魔防", "agi": "速"}
		for k in td["bonus"]:
			bonus.append("%s+%d" % [names[k], td["bonus"][k]])
		var id: String = tid
		var b = UI.button("%s%s　[%s]\n　%s" % ["★ " if m["title"] == tid else "", td["name"], " ".join(bonus), td["desc"]], func() -> void:
			m["title"] = id
			_rebuild(), 17)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		lv.add_child(b)


func _items() -> void:
	var v = VBoxContainer.new()
	v.custom_minimum_size = Vector2(1000, 0)
	v.add_theme_constant_override("separation", 6)
	content.add_child(v)
	v.add_child(UI.heading("アイテム", 24))
	var any = false
	for id in DB.Items.DATA.keys():
		var n = Game.use_item_count(id)
		if n <= 0:
			continue
		any = true
		var it: Dictionary = DB.item(id)
		var iid: String = id
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.add_child(UI.icon(UI.item_icon_name(iid), 40))
		row.add_child(UI.label("%s ×%d" % [it["name"], n], 19, UI.C_TEXT, true))
		row.add_child(UI.label(it["desc"], 16, UI.C_DIM))
		for rc in row.get_children():
			if rc is Label:
				rc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		v.add_child(row)
		if it.has("hp") or it.has("tp"):
			var hb = HBoxContainer.new()
			for m in Game.party:
				var mm: Dictionary = m
				hb.add_child(UI.button("%s(%d/%d)" % [DB.cname(mm["id"]), mm["hp"], Game.max_hp(mm["id"])], func() -> void:
					if Game.use_item_count(iid) <= 0:
						return
					if it.has("hp"):
						mm["hp"] = min(Game.max_hp(mm["id"]), mm["hp"] + int(Game.max_hp(mm["id"]) * it["hp"]))
					if it.has("tp"):
						mm["tp"] = min(Game.max_tp(mm["id"]), mm["tp"] + int(Game.max_tp(mm["id"]) * it["tp"]))
					Game.remove_item(iid)
					Sfx.play("heal")
					_rebuild(), 15))
			v.add_child(hb)
	if not any:
		v.add_child(UI.label("アイテムを持っていない", 18, UI.C_DIM))
	v.add_child(UI.divider(900))
	v.add_child(UI.label("覚えたレシピ：" + "、".join(Game.known_recipes.map(func(r) -> String: return DB.Items.RECIPES[r]["name"])), 17))


func _formation() -> void:
	var v = VBoxContainer.new()
	v.custom_minimum_size = Vector2(1000, 0)
	v.add_theme_constant_override("separation", 8)
	content.add_child(v)
	v.add_child(UI.heading("隊列", 24))
	v.add_child(UI.label("戦闘に出るのは4人まで。レンは固定です", 15, UI.C_DIM))
	for i in range(Game.party.size()):
		var m: Dictionary = Game.party[i]
		var mm = m
		var active: bool = m.get("active", true)
		var hb = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		v.add_child(hb)
		var nl = UI.label("%d. %s" % [i + 1, DB.cname(m["id"])], 22, DB.ccolor(m["id"]).lightened(0.3), true)
		nl.custom_minimum_size = Vector2(200, 0)
		hb.add_child(nl)
		if m["id"] == "ren":
			hb.add_child(UI.label("リーダー（操作キャラ）", 18, UI.C_DIM))
			continue
		hb.add_child(UI.button("出撃中" if active else "控え", func() -> void:
			if active:
				mm["active"] = false
			else:
				var cnt = 0
				for o in Game.party:
					if o.get("active", true):
						cnt += 1
				if cnt >= 4:
					Main.inst.toast("出撃できるのは4人までです", "info")
					return
				mm["active"] = true
			_rebuild(), 18))
		var idx = i
		if i > 1:
			hb.add_child(UI.button("↑", func() -> void:
				var tmp: Dictionary = Game.party[idx - 1]
				Game.party[idx - 1] = Game.party[idx]
				Game.party[idx] = tmp
				_rebuild(), 18))


var tut_sel := ""


# 一度見たチュートリアルを読み返す
func _tutorials() -> void:
	var hb = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	content.add_child(hb)
	var list = VBoxContainer.new()
	list.custom_minimum_size = Vector2(300, 0)
	list.add_theme_constant_override("separation", 6)
	hb.add_child(list)
	var seen: Array = Game.seen_tutorials()
	if seen.is_empty():
		list.add_child(UI.label("まだ見たチュートリアルはありません", 18, UI.C_DIM))
		return
	if tut_sel == "" or not tut_sel in seen:
		tut_sel = seen[0]
	for id in seen:
		var tid: String = id
		var b = UI.button(DB.Tutorials.DATA[tid]["title"], func() -> void:
			tut_sel = tid
			_rebuild(), 18)
		if tid == tut_sel:
			b.add_theme_color_override("font_color", UI.C_GOLD)
		list.add_child(b)
	var p = UI.panel()
	p.custom_minimum_size = Vector2(680, 0)
	hb.add_child(p)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	v.add_child(UI.heading(DB.Tutorials.DATA[tut_sel]["title"], 24))
	var body = UI.rich(DB.Tutorials.text_of(tut_sel), 18)
	body.custom_minimum_size = Vector2(650, 0)
	v.add_child(body)


func _system() -> void:
	var v = VBoxContainer.new()
	v.custom_minimum_size = Vector2(400, 0)
	v.add_theme_constant_override("separation", 10)
	content.add_child(v)
	v.add_child(UI.heading("システム", 24))
	var mins = int(Game.play_time / 60.0)
	v.add_child(UI.label("プレイ時間 %d:%02d　　戦闘回数 %d" % [mins / 60, mins % 60, Game.counters.get("battles", 0)], 18))
	v.add_child(UI.button("セーブする", func() -> void:
		Game.save_game()
		Main.inst.toast("セーブしました", "info"), 20))
	v.add_child(UI.button("設定", func() -> void:
		for c in content.get_children():
			c.queue_free()
		var sv := Settings.build_panel(content, _rebuild)
		Settings.focus(sv), 20))
	v.add_child(UI.button("タイトルへ戻る", func() -> void: Main.inst.goto("title"), 20))
