# キャンプメニュー（ステータス・術技・スキルツリー・称号・アイテム・隊列・システム）
extends Control

const TABS := ["パーティ", "ステータス", "術技", "スキルツリー", "称号", "装備", "アイテム", "隊列", "チュートリアル", "システム"]

var params: Dictionary
var tab := 0
var cidx := 0
var tabs_box: VBoxContainer
var content: Control
var char_bar: HBoxContainer
var slot_sel := -1


var tree_focus := ""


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
		var tb := UI.button(TABS[i], func() -> void:
			tab = idx
			_rebuild(), 17)
		tb.custom_minimum_size = Vector2(186, 37)
		tabs_box.add_child(tb)
	var close_btn = UI.button("", _close, 17)
	close_btn.custom_minimum_size = Vector2(186, 37)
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
	if Main.inst.tutorial_open:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("menu"):
		get_viewport().set_input_as_handled()
		_close()
	elif event.is_action_pressed("tab_prev") or event.is_action_pressed("tab_next"):
		# L1 / R1 で項目を切り替える
		get_viewport().set_input_as_handled()
		var n: int = TABS.size()
		tab = (tab + (n - 1 if event.is_action_pressed("tab_prev") else 1)) % n
		slot_sel = -1
		Sfx.play("select")
		_rebuild()
		_focus_content.call_deferred()
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		# 術技の枠を選んでいる途中なら、その選択だけ取り消す。それ以外はメニューを閉じる
		if tab == 2 and slot_sel >= 0:
			slot_sel = -1
			Sfx.play("cancel")
			_rebuild()
			return
		_close()


# 開いた項目の中身に、カーソルを置く（中身に押せるものがなければ左の項目）
func _focus_content() -> void:
	await get_tree().process_frame
	var f := get_viewport().gui_get_focus_owner()
	if f != null and is_instance_valid(f) and content.is_ancestor_of(f):
		return
	var first := _first_focusable(content)
	if first:
		first.grab_focus()
	else:
		(tabs_box.get_child(tab) as Control).grab_focus()


func _first_focusable(n: Node) -> Control:
	for c in n.get_children():
		if c is Control and (c as Control).focus_mode != Control.FOCUS_NONE and (c as Control).is_visible_in_tree() and not (c is BaseButton and (c as BaseButton).disabled):
			return c
		var r := _first_focusable(c)
		if r:
			return r
	return null


# 画面の作り直しでカーソルが消えたら、今の項目のボタンに戻す（コントローラーで迷子にならないように）
func _process(_dt: float) -> void:
	if Main.inst.tutorial_open:
		return
	var f := get_viewport().gui_get_focus_owner()
	if f == null or not is_instance_valid(f) or f.is_queued_for_deletion() or not f.is_visible_in_tree():
		if tabs_box and tab < tabs_box.get_child_count():
			(tabs_box.get_child(tab) as Control).grab_focus()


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
	if tab in [1, 2, 3, 4, 5]:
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
			_tab_tutorial("skilltree")
		4:
			_titles()
			_tab_tutorial("titles")
		5:
			_equip()
			_tab_tutorial("equip")
		6:
			_items()
		7:
			_formation()
		8:
			_tutorials()
		9:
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
	# 左：立ち絵を色の窓に収める
	var win := Panel.new()
	win.add_theme_stylebox_override("panel", UI.frame())
	win.position = Vector2(0, 0)
	win.size = Vector2(340, 610)
	win.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(win)
	var clip := Control.new()
	clip.clip_contents = true
	clip.position = Vector2(10, 10)
	clip.size = Vector2(320, 590)
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	win.add_child(clip)
	var bg := ColorRect.new()
	bg.color = DB.ccolor(cid).darkened(0.6)
	bg.size = clip.size
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(bg)
	# 下から淡く明るくなる光
	var gt := GradientTexture2D.new()
	var gr := Gradient.new()
	gr.set_color(0, Color(DB.ccolor(cid).lightened(0.3), 0.0))
	gr.set_color(1, Color(DB.ccolor(cid).lightened(0.3), 0.28))
	gt.gradient = gr
	gt.fill_from = Vector2(0.5, 0.0)
	gt.fill_to = Vector2(0.5, 1.0)
	var glow := TextureRect.new()
	glow.texture = gt
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.size = clip.size
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(glow)
	var por = Portrait.new()
	por.size = Vector2(440, 550)
	por.position = Vector2(-60, 20)
	por.setup(cid, "")
	por.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(por)
	# 右：名前・称号・数値
	var v = VBoxContainer.new()
	v.position = Vector2(370, 0)
	v.custom_minimum_size = Vector2(630, 0)
	v.add_theme_constant_override("separation", 6)
	content.add_child(v)
	var top := HBoxContainer.new()
	var nm := UI.heading(c["full_name"], 32, DB.ccolor(cid).lightened(0.45))
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(nm)
	var lvl := UI.heading("Lv %d" % m["level"], 28, UI.C_GOLD_HI)
	top.add_child(lvl)
	v.add_child(top)
	var tt: String = DB.title(m["title"])["name"] if m["title"] != "" else "なし"
	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 6)
	th.add_child(UI.icon("light", 22))
	th.add_child(UI.label(tt, 17, UI.C_GOLD))
	v.add_child(th)
	v.add_child(UI.label("", 2))
	for bar in [["HP", float(m["hp"]) / maxf(1.0, Game.max_hp(cid)), Color(0.45, 0.85, 0.45), "%d/%d" % [m["hp"], Game.max_hp(cid)]],
			["TP", float(m["tp"]) / maxf(1.0, Game.max_tp(cid)), Color(0.45, 0.7, 1.0), "%d/%d" % [m["tp"], Game.max_tp(cid)]],
			["EXP", float(m["exp"]) / maxf(1.0, Game.exp_to_next(int(m["level"]))), Color(0.95, 0.8, 0.4), "次まで %d" % (Game.exp_to_next(int(m["level"])) - int(m["exp"]))]]:
		var mb := _mini_bar(bar[0], bar[1], bar[2], "", 630)
		var tl := UI.label(bar[3], 14, UI.C_TEXT)
		tl.position = Vector2(470, -2)
		tl.custom_minimum_size = Vector2(160, 0)
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		mb.add_child(tl)
		mb.get_child(1).size.x = 430
		mb.get_child(2).size.x = 430 * clampf(bar[1], 0.0, 1.0)
		v.add_child(mb)
	v.add_child(UI.label("", 2))
	# 能力：数値と短い棒（全員共通の目盛り）
	var g = GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 30)
	g.add_theme_constant_override("v_separation", 6)
	v.add_child(g)
	var names = {"atk": "攻撃力", "def": "防御力", "matk": "魔攻", "mdef": "魔防", "agi": "素早さ"}
	var scale_max := 10.0
	for k in names:
		scale_max = maxf(scale_max, Game.stat(cid, k))
	scale_max *= 1.15
	for k in ["atk", "matk", "def", "mdef", "agi"]:
		var val := int(Game.stat(cid, k))
		var cell := Control.new()
		cell.custom_minimum_size = Vector2(300, 30)
		var kl := UI.label(names[k], 16, UI.C_DIM)
		kl.position = Vector2(0, 3)
		cell.add_child(kl)
		var vl := UI.label(str(val), 20, UI.C_TEXT, true)
		vl.position = Vector2(70, 0)
		vl.custom_minimum_size = Vector2(44, 0)
		vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		cell.add_child(vl)
		var bb := ColorRect.new()
		bb.color = Color(0, 0, 0, 0.55)
		bb.position = Vector2(126, 13)
		bb.size = Vector2(170, 6)
		cell.add_child(bb)
		var bf := ColorRect.new()
		bf.color = Color(1.0, 0.78, 0.4) if k in ["atk", "matk"] else (Color(0.55, 0.75, 1.0) if k in ["def", "mdef"] else Color(0.6, 0.95, 0.7))
		bf.position = bb.position
		bf.size = Vector2(170 * val / scale_max, 6)
		cell.add_child(bf)
		g.add_child(cell)
	var sp := UI.label("SP  %d" % m["sp"], 18, UI.C_GREEN if m["sp"] > 0 else UI.C_DIM, true)
	sp.custom_minimum_size = Vector2(300, 30)
	g.add_child(sp)
	v.add_child(UI.divider(600))
	var prof = UI.label(c["profile"], 17)
	prof.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prof.custom_minimum_size = Vector2(630, 0)
	v.add_child(prof)
	# 絆：仲間の顔とハート
	var others: Array = Game.party.filter(func(o) -> bool: return o["id"] != cid)
	if not others.is_empty():
		v.add_child(UI.divider(600))
		v.add_child(UI.label("絆", 15, Color(1, 0.75, 0.9)))
		var bh := HBoxContainer.new()
		bh.add_theme_constant_override("separation", 16)
		v.add_child(bh)
		for o in others:
			var oc := HBoxContainer.new()
			oc.add_theme_constant_override("separation", 6)
			var f := Portrait.new()
			f.face = true
			f.setup(o["id"], "smile")
			f.custom_minimum_size = Vector2(36, 36)
			oc.add_child(f)
			var bl := UI.label("♥ %d" % Game.get_bond(cid, o["id"]), 17, Color(1, 0.72, 0.88), true)
			bl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			oc.add_child(bl)
			bh.add_child(oc)


func _artes() -> void:
	var cid = _cid()
	var m = Game.member(cid)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	head.add_child(UI.heading("術技セット", 24))
	var hint := "上の枠を選んでから、下の術技を選ぶ" if slot_sel < 0 else "セットする術技を選んでください"
	if cid != "ren":
		hint += "　・　仲間はセットした順に優先して使う"
	var hl := UI.label(hint, 15, UI.C_GOLD if slot_sel >= 0 else UI.C_DIM)
	hl.size_flags_vertical = Control.SIZE_SHRINK_END
	head.add_child(hl)
	content.add_child(head)
	# 4つの枠：ボタン名・術技名・TP
	var hb = HBoxContainer.new()
	hb.position = Vector2(0, 46)
	hb.add_theme_constant_override("separation", 10)
	content.add_child(hb)
	var keys := ["ため1段目", "ため2段目", "ため3段目（スキル）", "ため4段目（スキル）"]
	var focus_slot: Button = null
	for i in range(4):
		var aid: String = m["slots"][i]
		var idx = i
		var b := UI.button("", func() -> void:
			slot_sel = -1 if slot_sel == idx else idx
			_rebuild(), 17)
		b.name = "Slot%d" % i
		b.custom_minimum_size = Vector2(242, 74)
		if slot_sel == i:
			b.add_theme_stylebox_override("normal", UI._btn_box("btn_pressed.png"))
			focus_slot = b
		var kl := UI.label(keys[i], 14, UI.C_GOLD, true)
		kl.position = Vector2(14, 8)
		b.add_child(kl)
		var an := UI.label(DB.arte(aid)["name"] if aid != "" else "（なし）", 19, UI.C_TEXT if aid != "" else UI.C_DIM, true)
		an.position = Vector2(14, 34)
		b.add_child(an)
		if aid != "":
			var tl := UI.label("TP %d" % DB.arte(aid)["tp"], 14, UI.C_BLUE)
			tl.position = Vector2(170, 8)
			b.add_child(tl)
		for ch in b.get_children():
			(ch as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(b)
	# 習得済みの一覧と説明
	var sc := ScrollContainer.new()
	sc.position = Vector2(0, 134)
	sc.size = Vector2(560, 476)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	content.add_child(sc)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(lv)
	var dp := PanelContainer.new()
	dp.add_theme_stylebox_override("panel", UI.box(Color(0.03, 0.03, 0.09, 0.75), Color(UI.C_BORDER, 0.5), 1, 6))
	dp.position = Vector2(580, 134)
	dp.custom_minimum_size = Vector2(420, 220)
	content.add_child(dp)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 8)
	dp.add_child(dv)
	var first_list: Button = null
	for aid in m["artes"]:
		var a: Dictionary = DB.arte(aid)
		var id: String = aid
		var at: int = m["slots"].find(id)
		var b2 := _row_button("", "【%s】%s" % [DB.Artes.KIND_NAME[a["kind"]], a["name"]], "TP %d" % a["tp"], UI.C_BLUE, func() -> void:
			if slot_sel < 0:
				Sfx.play("cancel")
				Main.inst.toast("先に上の枠を選んでください", "info")
				return
			for j in range(4):
				if m["slots"][j] == id:
					m["slots"][j] = ""
			m["slots"][slot_sel] = id
			var back := slot_sel
			slot_sel = -1
			_rebuild()
			await get_tree().process_frame
			var sb := content.find_child("Slot%d" % back, true, false)
			if sb:
				sb.grab_focus(), 46)
		if at >= 0:
			var tag := UI.label(keys[at], 13, UI.C_GOLD, true)
			tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var hbox: HBoxContainer = b2.get_child(0)
			hbox.add_child(tag)
			hbox.move_child(tag, 0)
			tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b2.focus_entered.connect(func() -> void: _arte_detail(dv, a, at, keys))
		b2.mouse_entered.connect(func() -> void: _arte_detail(dv, a, at, keys))
		lv.add_child(b2)
		if first_list == null:
			first_list = b2
	if m["artes"].size() > 0:
		_arte_detail(dv, DB.arte(m["artes"][0]), m["slots"].find(m["artes"][0]), keys)
	if focus_slot and first_list:
		first_list.grab_focus.call_deferred()


func _arte_detail(dv: VBoxContainer, a: Dictionary, at: int, keys: Array) -> void:
	_clear(dv)
	dv.add_child(UI.label(DB.Artes.KIND_NAME[a["kind"]] + ("　・　%s にセット中" % keys[at] if at >= 0 else ""), 14, UI.C_GOLD if at >= 0 else UI.C_DIM))
	dv.add_child(UI.heading(a["name"], 26))
	dv.add_child(UI.divider(390))
	var d := UI.label(a["desc"], 17)
	d.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	d.custom_minimum_size = Vector2(390, 0)
	dv.add_child(d)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dv.add_child(sp)
	dv.add_child(UI.label("消費TP  %d" % a["tp"], 18, UI.C_BLUE, true))


func _tree() -> void:
	var cid = _cid()
	var m = Game.member(cid)
	var nodes: Array = DB.tree(cid)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	head.add_child(UI.heading("%s のスキルツリー" % DB.cname(cid), 24))
	var spl := UI.label("SP", 16, UI.C_DIM, true)
	spl.size_flags_vertical = Control.SIZE_SHRINK_END
	head.add_child(spl)
	var spv := UI.heading(str(m["sp"]), 28, UI.C_GOLD_HI if m["sp"] > 0 else UI.C_DIM)
	head.add_child(spv)
	var got := 0
	for n in nodes:
		if n["id"] in m["nodes"]:
			got += 1
	var prog := UI.label("習得 %d / %d" % [got, nodes.size()], 15, UI.C_DIM)
	prog.size_flags_vertical = Control.SIZE_SHRINK_END
	head.add_child(prog)
	content.add_child(head)
	# 右：選んでいるノードの説明
	var dp := PanelContainer.new()
	dp.add_theme_stylebox_override("panel", UI.box(Color(0.03, 0.03, 0.09, 0.75), Color(UI.C_BORDER, 0.5), 1, 6))
	dp.position = Vector2(684, 60)
	dp.custom_minimum_size = Vector2(290, 230)
	content.add_child(dp)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 8)
	dp.add_child(dv)
	var hint := UI.label("SPはレベルアップと層の踏破で増えます。", 14, UI.C_DIM)
	hint.position = Vector2(690, 372)
	content.add_child(hint)
	var canvas = TreeCanvas.new()
	canvas.position = Vector2(0, 50)
	canvas.size = Vector2(700, 560)
	canvas.nodes = nodes
	canvas.learned = m["nodes"]
	canvas.sp = m["sp"]
	content.add_child(canvas)
	for n in nodes:
		var nd: Dictionary = n
		var learned: bool = nd["id"] in m["nodes"]
		var avail = not learned
		for r in nd["req"]:
			if not r in m["nodes"]:
				avail = false
		var can: bool = avail and m["sp"] >= nd["cost"]
		var b = Button.new()
		b.text = nd["name"] if learned else "%s\nSP %d" % [nd["name"], nd["cost"]]
		b.add_theme_font_size_override("font_size", 15)
		b.position = canvas.pos_of(nd) - Vector2(76, 30) + Vector2(0, 50)
		b.custom_minimum_size = Vector2(152, 60)
		if learned:
			b.add_theme_stylebox_override("normal", UI._btn_box("btn_pressed.png"))
			b.add_theme_color_override("font_color", UI.C_GOLD_HI)
			var star := UI.icon("light", 22)
			star.position = Vector2(4, 4)
			b.add_child(star)
		elif can:
			b.add_theme_color_override("font_color", Color(0.75, 0.92, 1.0))
		elif avail:
			b.add_theme_color_override("font_color", Color(0.7, 0.75, 0.85))
		else:
			b.modulate = Color(0.55, 0.55, 0.65)
		var state: String = "習得済み" if learned else ("習得できます" if can else ("SPが足りません" if avail else "前のノードを先に習得"))
		var scol: Color = UI.C_GOLD if learned else (UI.C_GREEN if can else UI.C_RED if avail else UI.C_DIM)
		b.focus_entered.connect(func() -> void:
			Sfx.play("select")
			canvas.focus_id = nd["id"]
			_tree_detail(dv, nd, state, scol, can))
		b.mouse_entered.connect(b.grab_focus)
		b.pressed.connect(func() -> void:
			if Game.learn_node(cid, nd["id"]):
				Sfx.play("levelup")
				Main.inst.toast("%s：%s を習得！" % [DB.cname(cid), nd["name"]], "info")
				tree_focus = nd["id"]
				_rebuild()
			else:
				Sfx.play("cancel"))
		content.add_child(b)
		if nd["id"] == tree_focus:
			b.grab_focus.call_deferred()
	if dv.get_child_count() == 0 and nodes.size() > 0:
		_tree_detail(dv, nodes[0], "", UI.C_DIM, false)


func _tree_detail(dv: VBoxContainer, nd: Dictionary, state: String, scol: Color, can: bool) -> void:
	for c in dv.get_children():
		dv.remove_child(c)
		c.queue_free()
	dv.add_child(UI.heading(nd["name"], 24))
	dv.add_child(UI.divider(266))
	var d := UI.label(nd["desc"], 17)
	d.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	d.custom_minimum_size = Vector2(266, 0)
	dv.add_child(d)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dv.add_child(sp)
	var row := HBoxContainer.new()
	row.add_child(UI.label("必要SP  %d" % nd["cost"], 17, UI.C_GOLD, true))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	if state != "":
		row.add_child(UI.label(state, 17, scol, true))
	dv.add_child(row)
	if can:
		dv.add_child(UI.label("決定で習得", 14, UI.C_DIM))


class TreeCanvas extends Control:
	var nodes: Array = []
	var learned: Array = []
	var sp := 0
	var focus_id := ""
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func pos_of(n: Dictionary) -> Vector2:
		var p: Vector2 = n["pos"]
		return Vector2(86 + p.x * 168, 40 + p.y * 110)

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
		# 今すぐ習得できるノードは、うしろで青い光が脈打つ
		for n in nodes:
			if n["id"] in learned or n["cost"] > sp:
				continue
			var ok := true
			for r in n["req"]:
				if not r in learned:
					ok = false
			if not ok:
				continue
			var k := 0.5 + 0.5 * sin(t * 3.0)
			var r2 := Rect2(pos_of(n) - Vector2(88, 38), Vector2(176, 76))
			draw_rect(r2.grow(2 + k * 4), Color(0.45, 0.75, 1.0, 0.10 + 0.12 * k))
			draw_rect(r2, Color(0.55, 0.85, 1.0, 0.5 + 0.4 * k), false, 2.0)


const STAT_NAMES := {"hp": "HP", "tp": "TP", "atk": "攻撃", "def": "防御", "matk": "魔攻", "mdef": "魔防", "agi": "速さ"}
var item_sel := ""


# 左に一覧、右に説明の窓。どの画面も同じ並び
func _list_and_detail(title: String, sub: String, list_w: float = 560.0) -> Array:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	head.add_child(UI.heading(title, 24))
	var sl := UI.label(sub, 15, UI.C_DIM)
	sl.size_flags_vertical = Control.SIZE_SHRINK_END
	head.add_child(sl)
	content.add_child(head)
	var sc := ScrollContainer.new()
	sc.position = Vector2(0, 46)
	sc.size = Vector2(list_w, 560)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	content.add_child(sc)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(lv)
	var dp := PanelContainer.new()
	dp.add_theme_stylebox_override("panel", UI.box(Color(0.03, 0.03, 0.09, 0.75), Color(UI.C_BORDER, 0.5), 1, 6))
	dp.position = Vector2(list_w + 20, 46)
	dp.custom_minimum_size = Vector2(1000 - list_w - 20, 0)
	content.add_child(dp)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 8)
	dp.add_child(dv)
	return [lv, dv]


func _clear(c: Node) -> void:
	for k in c.get_children():
		c.remove_child(k)
		k.queue_free()


# 中身を自分で並べるボタン（アイコン・名前・右寄せの値）
func _row_button(icon: String, name: String, right: String, rcol: Color, cb: Callable, h: float = 50.0) -> Button:
	var b := UI.button("", cb, 18)
	b.custom_minimum_size = Vector2(0, h)
	var hb := HBoxContainer.new()
	hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hb.offset_left = 12
	hb.offset_right = -14
	hb.add_theme_constant_override("separation", 10)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(hb)
	if icon != "":
		hb.add_child(UI.icon(icon, 32))
	var n := UI.label(name, 18)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	n.name = "Name"
	hb.add_child(n)
	if right != "":
		var r := UI.label(right, 16, rcol, true)
		r.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hb.add_child(r)
	for c in hb.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


func _bonus_text(td: Dictionary) -> String:
	var bonus: Array = []
	for k in td["bonus"]:
		bonus.append("%s+%d" % [STAT_NAMES.get(k, k), td["bonus"][k]])
	return "  ".join(bonus)


func _titles() -> void:
	var cid = _cid()
	var m = Game.member(cid)
	var parts := _list_and_detail("称号", "所持 %d　・　セットすると能力が上がります" % m["titles"].size())
	var lv: VBoxContainer = parts[0]
	var dv: VBoxContainer = parts[1]
	var first: Button = null
	for tid in m["titles"]:
		var td: Dictionary = DB.title(tid)
		var id: String = tid
		var on: bool = m["title"] == tid
		var b := _row_button("light" if on else "", td["name"], _bonus_text(td), UI.C_BLUE, func() -> void:
			if m["title"] != id:
				m["title"] = id
				Sfx.play("levelup", 1.3, -6)
				Main.inst.toast("%s：称号「%s」をセット" % [DB.cname(cid), td["name"]], "title")
			_rebuild())
		if on:
			b.add_theme_stylebox_override("normal", UI._btn_box("btn_pressed.png"))
			(b.find_child("Name", true, false) as Label).add_theme_color_override("font_color", UI.C_GOLD_HI)
			first = b
		b.focus_entered.connect(func() -> void: _title_detail(dv, td, on))
		b.mouse_entered.connect(func() -> void: _title_detail(dv, td, on))
		lv.add_child(b)
	if str(m.get("title", "")) != "":
		_title_detail(dv, DB.title(m["title"]), true)
	if first:
		first.grab_focus.call_deferred()


# 装備：武器と防具の2枠。枠を選ぶと、袋の中の付け替えられる品が並ぶ
var equip_slot := ""


func _equip() -> void:
	var cid = _cid()
	var m = Game.member(cid)
	var parts := _list_and_detail("装備", "武器・防具は町の武器屋で買えます。決定で付け替え", 520.0)
	var lv: VBoxContainer = parts[0]
	var dv: VBoxContainer = parts[1]
	var first: Button = null
	for sl in ["weapon", "armor"]:
		var slot: String = sl
		var eid: String = m.get(slot, "")
		var it: Dictionary = DB.Equipment.get_item(eid) if eid != "" else {}
		var label: String = ("武器" if slot == "weapon" else "防具") + "：" + (it["name"] if eid != "" else "（なし）")
		var b := _row_button("sword" if slot == "weapon" else "gear", label, DB.Equipment._stat_text(it["stats"]) if eid != "" else "", UI.C_BLUE, func() -> void:
			equip_slot = "" if equip_slot == slot else slot
			_rebuild(), 56)
		if equip_slot == slot:
			b.add_theme_stylebox_override("normal", UI._btn_box("btn_pressed.png"))
			first = b
		b.focus_entered.connect(func() -> void: _equip_detail(dv, cid, slot, it))
		b.mouse_entered.connect(func() -> void: _equip_detail(dv, cid, slot, it))
		lv.add_child(b)
		if first == null and slot == "weapon":
			first = b
	if equip_slot != "":
		lv.add_child(UI.label("― 付け替える品 ―", 16, UI.C_DIM))
		var any := false
		var first_cand: Button = null
		for k in Game.equip_bag:
			var cand: String = k
			var ci: Dictionary = DB.Equipment.get_item(cand)
			if ci.is_empty() or ci["slot"] != equip_slot or not Game.can_equip(cid, cand):
				continue
			any = true
			var b2 := _row_button("", "%s　×%d" % [ci["name"], Game.equip_bag[cand]], DB.Equipment._stat_text(ci["stats"]), UI.C_GREEN, func() -> void:
				Game.equip(cid, equip_slot, cand)
				Sfx.play("confirm")
				Main.inst.toast("%s：%sを装備" % [DB.cname(cid), ci["name"]], "info")
				_rebuild(), 48)
			b2.focus_entered.connect(func() -> void: _equip_detail(dv, cid, equip_slot, ci))
			b2.mouse_entered.connect(func() -> void: _equip_detail(dv, cid, equip_slot, ci))
			lv.add_child(b2)
			if first_cand == null:
				first_cand = b2
		if str(m.get(equip_slot, "")) != "":
			var b3 := _row_button("", "外す", "", UI.C_DIM, func() -> void:
				Game.equip(cid, equip_slot, "")
				Sfx.play("cancel")
				_rebuild(), 44)
			lv.add_child(b3)
		elif not any:
			lv.add_child(UI.label("付け替えられる品を持っていません。", 15, UI.C_DIM))
		if first_cand:
			first = first_cand
	if first:
		first.grab_focus.call_deferred()


func _equip_detail(dv: VBoxContainer, cid: String, slot: String, it: Dictionary) -> void:
	_clear(dv)
	dv.add_child(UI.label(("武器" if slot == "weapon" else "防具") + ("（%s専用）" % DB.cname(cid) if slot == "weapon" else "（誰でも）"), 14, UI.C_DIM))
	var h := UI.heading(it.get("name", "（なし）"), 26)
	h.custom_minimum_size = Vector2(380, 0)
	dv.add_child(h)
	dv.add_child(UI.divider(380))
	# いまの装備と比べた差
	var cur: String = Game.member(cid).get(slot, "")
	var cur_st: Dictionary = DB.Equipment.get_item(cur)["stats"] if cur != "" else {}
	var st: Dictionary = it.get("stats", {})
	for k in ["atk", "matk", "def", "mdef", "hp", "tp", "agi"]:
		var a: int = int(cur_st.get(k, 0))
		var b: int = int(st.get(k, 0))
		if a == 0 and b == 0:
			continue
		var r := HBoxContainer.new()
		var kl := UI.label(STAT_NAMES.get(k, k), 17, UI.C_DIM)
		kl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(kl)
		r.add_child(UI.label("+%d" % b, 20, UI.C_BLUE, true))
		if it.get("id", "") != cur:
			var dlt := b - a
			r.add_child(UI.label(("  (%+d)" % dlt) if dlt != 0 else "", 16, UI.C_GREEN if dlt > 0 else UI.C_RED))
		dv.add_child(r)


func _title_detail(dv: VBoxContainer, td: Dictionary, on: bool) -> void:
	_clear(dv)
	dv.add_child(UI.label("セット中" if on else "称号", 14, UI.C_GOLD if on else UI.C_DIM))
	var h := UI.heading(td["name"], 26)
	h.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	h.custom_minimum_size = Vector2(380, 0)
	dv.add_child(h)
	dv.add_child(UI.divider(380))
	var d := UI.label(td["desc"], 17)
	d.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	d.custom_minimum_size = Vector2(380, 0)
	dv.add_child(d)
	dv.add_child(UI.label("", 8))
	for k in td["bonus"]:
		var r := HBoxContainer.new()
		var kl := UI.label(STAT_NAMES.get(k, k), 17, UI.C_DIM)
		kl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(kl)
		r.add_child(UI.label("+%d" % td["bonus"][k], 20, UI.C_BLUE, true))
		dv.add_child(r)
	if not on:
		dv.add_child(UI.label("決定でセット", 14, UI.C_DIM))


func _items() -> void:
	var parts := _list_and_detail("アイテム", "選んでから、使う相手を右で選びます", 480.0)
	var lv: VBoxContainer = parts[0]
	var dv: VBoxContainer = parts[1]
	var ids: Array = DB.Items.DATA.keys().filter(func(id) -> bool: return Game.use_item_count(id) > 0)
	if ids.is_empty():
		lv.add_child(UI.label("アイテムを持っていない", 18, UI.C_DIM))
	if not item_sel in ids:
		item_sel = ids[0] if ids.size() > 0 else ""
	var sel_btn: Button = null
	for id in ids:
		var it: Dictionary = DB.item(id)
		var iid: String = id
		var b := _row_button(UI.item_icon_name(iid), it["name"], "×%d" % Game.use_item_count(iid), UI.C_TEXT, func() -> void:
			item_sel = iid
			_item_detail(dv)
			var first := dv.find_child("Use*", true, false)
			if first:
				first.grab_focus())
		b.focus_entered.connect(func() -> void:
			item_sel = iid
			_item_detail(dv))
		lv.add_child(b)
		if iid == item_sel:
			sel_btn = b
	# 覚えたレシピ（焚火で作れる料理）
	if Game.known_recipes.size() > 0:
		lv.add_child(UI.label("", 4))
		lv.add_child(UI.label("― 覚えたレシピ（焚火で料理） ―", 15, UI.C_DIM))
		var g := GridContainer.new()
		g.columns = 2
		g.add_theme_constant_override("h_separation", 18)
		g.add_theme_constant_override("v_separation", 4)
		for r in Game.known_recipes:
			var rh := HBoxContainer.new()
			rh.add_theme_constant_override("separation", 6)
			rh.add_child(UI.icon("food", 26))
			var rl := UI.label(DB.Items.RECIPES[r]["name"], 16)
			rl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			rh.add_child(rl)
			g.add_child(rh)
		lv.add_child(g)
	_item_detail(dv)
	if sel_btn:
		sel_btn.grab_focus.call_deferred()


func _item_detail(dv: VBoxContainer) -> void:
	_clear(dv)
	if item_sel == "":
		return
	var iid := item_sel
	var it: Dictionary = DB.item(iid)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	top.add_child(UI.icon(UI.item_icon_name(iid), 56))
	var tv := VBoxContainer.new()
	tv.add_child(UI.heading(it["name"], 24))
	tv.add_child(UI.label("所持 %d 個" % Game.use_item_count(iid), 15, UI.C_DIM))
	top.add_child(tv)
	dv.add_child(top)
	var d := UI.label(it["desc"], 17)
	d.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	d.custom_minimum_size = Vector2(460, 0)
	dv.add_child(d)
	dv.add_child(UI.divider(460))
	if not (it.has("hp") or it.has("tp")):
		dv.add_child(UI.label("戦闘中に使う道具です", 15, UI.C_DIM))
		return
	dv.add_child(UI.label("使う相手", 15, UI.C_DIM))
	var k := 0
	for m in Game.party:
		var mm: Dictionary = m
		var cid: String = mm["id"]
		var b := Button.new()
		b.name = "Use%d" % k
		k += 1
		b.custom_minimum_size = Vector2(460, 52)
		b.focus_entered.connect(func() -> void: Sfx.play("select"))
		b.mouse_entered.connect(b.grab_focus)
		var full: bool = (not it.has("hp") or mm["hp"] >= Game.max_hp(cid)) and (not it.has("tp") or mm["tp"] >= Game.max_tp(cid))
		b.pressed.connect(func() -> void:
			if Game.use_item_count(iid) <= 0 or full:
				Sfx.play("cancel")
				return
			if it.has("hp"):
				mm["hp"] = min(Game.max_hp(cid), mm["hp"] + int(Game.max_hp(cid) * it["hp"]))
			if it.has("tp"):
				mm["tp"] = min(Game.max_tp(cid), mm["tp"] + int(Game.max_tp(cid) * it["tp"]))
			Game.remove_item(iid)
			Sfx.play("heal")
			var nm := b.name
			_rebuild()
			# 続けて使えるよう、同じ相手にカーソルを戻す
			await get_tree().process_frame
			var again := content.find_child(nm, true, false)
			if again:
				again.grab_focus())
		var face := Portrait.new()
		face.face = true
		face.setup(cid, "normal")
		face.position = Vector2(8, 6)
		face.size = Vector2(40, 40)
		face.custom_minimum_size = Vector2(40, 40)
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(face)
		var nl := UI.label(DB.cname(cid), 17, DB.ccolor(cid).lightened(0.45), true)
		nl.position = Vector2(58, 13)
		nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(nl)
		var bars := VBoxContainer.new()
		bars.position = Vector2(170, 8)
		bars.add_theme_constant_override("separation", 2)
		bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bars.add_child(_mini_bar("HP", float(mm["hp"]) / maxf(1.0, Game.max_hp(cid)), Color(0.45, 0.85, 0.45), "%d/%d" % [mm["hp"], Game.max_hp(cid)], 276))
		bars.add_child(_mini_bar("TP", float(mm["tp"]) / maxf(1.0, Game.max_tp(cid)), Color(0.45, 0.7, 1.0), "%d/%d" % [mm["tp"], Game.max_tp(cid)], 276))
		b.add_child(bars)
		if full:
			b.modulate = Color(0.75, 0.75, 0.8)
		dv.add_child(b)


func _formation() -> void:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	head.add_child(UI.heading("隊列", 24))
	var cnt := Game.party.filter(func(o) -> bool: return o.get("active", true)).size()
	var sl := UI.label("戦闘に出るのは4人まで（いま %d 人）。レンは固定です" % cnt, 15, UI.C_DIM)
	sl.size_flags_vertical = Control.SIZE_SHRINK_END
	head.add_child(sl)
	content.add_child(head)
	var v := VBoxContainer.new()
	v.position = Vector2(0, 50)
	v.custom_minimum_size = Vector2(1000, 0)
	v.add_theme_constant_override("separation", 8)
	content.add_child(v)
	for i in range(Game.party.size()):
		var m: Dictionary = Game.party[i]
		var mm = m
		var cid: String = m["id"]
		var active: bool = m.get("active", true)
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", UI.box(Color(0.03, 0.03, 0.09, 0.7 if active else 0.4), Color(UI.C_BORDER, 0.55 if active else 0.2), 1, 6))
		v.add_child(row)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 14)
		row.add_child(hb)
		var num := UI.heading(str(i + 1), 26, UI.C_GOLD if active else UI.C_DIM)
		num.custom_minimum_size = Vector2(30, 0)
		num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hb.add_child(num)
		var face := Portrait.new()
		face.face = true
		face.setup(cid, "normal")
		face.custom_minimum_size = Vector2(52, 52)
		face.modulate = Color.WHITE if active else Color(0.55, 0.55, 0.6)
		hb.add_child(face)
		var nv := VBoxContainer.new()
		nv.custom_minimum_size = Vector2(220, 0)
		nv.alignment = BoxContainer.ALIGNMENT_CENTER
		nv.add_child(UI.label(DB.cname(cid), 20, DB.ccolor(cid).lightened(0.45) if active else UI.C_DIM, true))
		nv.add_child(UI.label("Lv%d" % int(m["level"]), 14, UI.C_GOLD_HI if active else UI.C_DIM))
		hb.add_child(nv)
		var bars := VBoxContainer.new()
		bars.alignment = BoxContainer.ALIGNMENT_CENTER
		bars.add_child(_mini_bar("HP", float(m["hp"]) / maxf(1.0, Game.max_hp(cid)), Color(0.45, 0.85, 0.45), "%d/%d" % [m["hp"], Game.max_hp(cid)], 300))
		bars.add_child(_mini_bar("TP", float(m["tp"]) / maxf(1.0, Game.max_tp(cid)), Color(0.45, 0.7, 1.0), "%d/%d" % [m["tp"], Game.max_tp(cid)], 300))
		hb.add_child(bars)
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(gap)
		if cid == "ren":
			var lead := UI.label("リーダー（操作キャラ）", 16, UI.C_GOLD)
			lead.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			hb.add_child(lead)
			continue
		var tg := UI.button("出撃中" if active else "控え", func() -> void:
			if active:
				mm["active"] = false
			else:
				var n := 0
				for o in Game.party:
					if o.get("active", true):
						n += 1
				if n >= 4:
					Main.inst.toast("出撃できるのは4人までです", "info")
					return
				mm["active"] = true
			_rebuild(), 17)
		tg.custom_minimum_size = Vector2(110, 44)
		tg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if active:
			tg.add_theme_color_override("font_color", UI.C_GREEN)
		hb.add_child(tg)
		var idx = i
		var up := UI.button("▲ 前へ", func() -> void:
			var tmp: Dictionary = Game.party[idx - 1]
			Game.party[idx - 1] = Game.party[idx]
			Game.party[idx] = tmp
			_rebuild(), 16)
		up.custom_minimum_size = Vector2(100, 44)
		up.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		up.disabled = i <= 1
		hb.add_child(up)


var tut_sel := ""


# その画面を初めて開いたときだけ、図つきの説明を出す
func _tab_tutorial(id: String) -> void:
	if Game.should_tutorial(id):
		await get_tree().process_frame
		await Main.inst.show_tutorial(id)
		_rebuild()


# 一度見たチュートリアルを読み返す
func _tutorials() -> void:
	var hb = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	content.add_child(hb)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(300, 610)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	hb.add_child(sc)
	var list = VBoxContainer.new()
	list.custom_minimum_size = Vector2(286, 0)
	list.add_theme_constant_override("separation", 4)
	sc.add_child(list)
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
			_rebuild(), 16)
		b.custom_minimum_size = Vector2(0, 36)
		if tid == tut_sel:
			b.add_theme_color_override("font_color", UI.C_GOLD)
			b.grab_focus.call_deferred()
		list.add_child(b)
	var p = UI.panel()
	p.custom_minimum_size = Vector2(660, 0)
	hb.add_child(p)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	v.add_child(UI.heading(DB.Tutorials.DATA[tut_sel]["title"], 24))
	v.add_child(TutorialView.make(tut_sel, 620.0, false, 480.0))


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
	var swim: bool = Game.flags.get("costume_swim", false)
	v.add_child(UI.button("衣装：%s" % ("水着" if swim else "いつもの服"), func() -> void:
		Game.flags["costume_swim"] = not Game.flags.get("costume_swim", false)
		Sfx.play("confirm")
		Main.inst.toast("衣装を「%s」にした" % ("水着" if Game.flags["costume_swim"] else "いつもの服"), "info")
		_rebuild(), 20))
	v.add_child(UI.button("タイトルへ戻る", func() -> void: Main.inst.goto("title"), 20))
