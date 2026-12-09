# ショップ（異形の行商人）
extends Control

var list: VBoxContainer
var gald_label: Label
var detail: VBoxContainer
var shown_gald := 0.0
var talk_label: RichTextLabel
var stock: Array = []
var t := 0.0
var mode := ""   # 町の店："equip"（武器・防具）／"item"（道具）。空なら行商人（全部）


func setup(p: Dictionary) -> void:
	mode = str(p.get("mode", ""))


func _ready() -> void:
	UI.full(self)
	var head = UI.title_band({"equip": "武器・防具屋", "item": "道具屋"}.get(mode, "異形の行商人"), 34)
	head.position = Vector2(14, 18)
	add_child(head)
	gald_label = UI.label("", 22, UI.C_GOLD, true)
	gald_label.position = Vector2(80, 84)
	var gi := UI.icon("gald", 30)
	gi.position = Vector2(44, 84)
	add_child(gi)
	add_child(gald_label)
	var p = UI.panel()
	p.position = Vector2(40, 130)
	p.custom_minimum_size = Vector2(700, 520)
	add_child(p)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 14)
	p.add_child(cols)
	var sc = ScrollContainer.new()
	sc.custom_minimum_size = Vector2(390, 480)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true  # コントローラーでカーソルを動かしたとき、見えない行まで自動で送る
	cols.add_child(sc)
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	# 右：選んでいる品の詳しい説明
	var sep := ColorRect.new()
	sep.color = Color(UI.C_BORDER, 0.35)
	sep.custom_minimum_size = Vector2(1, 0)
	cols.add_child(sep)
	detail = VBoxContainer.new()
	detail.custom_minimum_size = Vector2(240, 0)
	detail.add_theme_constant_override("separation", 10)
	cols.add_child(detail)
	var tp = UI.panel()
	tp.position = Vector2(780, 470)
	tp.custom_minimum_size = Vector2(460, 180)
	add_child(tp)
	talk_label = UI.rich("", 19)
	talk_label.custom_minimum_size = Vector2(440, 160)
	tp.add_child(talk_label)
	shown_gald = Game.gald
	gald_label.text = "所持金  %d ガルド" % Game.gald
	_make_stock()
	if mode == "equip":
		stock = stock.filter(func(x) -> bool: return str(x).begins_with("equip:"))
	elif mode == "item":
		stock = stock.filter(func(x) -> bool: return not str(x).begins_with("equip:"))
	_refresh()
	if Game.should_tutorial("shop"):
		await Main.inst.show_tutorial("shop")
		_refresh()
	elif stock.any(func(x) -> bool: return str(x).begins_with("equip:")) and Game.should_tutorial("equip"):
		await Main.inst.show_tutorial("equip")
		_refresh()
	_say("towner", DB.Skits.shop_greeting())
	var comment: Array = DB.Skits.shop_comment()
	if comment.size() > 0:
		await get_tree().create_timer(1.6).timeout
		if is_inside_tree():
			_say(comment[0], comment[1])


func _make_stock() -> void:
	# 同じ層の行商人は品ぞろえを覚えておく（何度訪ねても加護の護符が変わらない）
	if Game.map.has("shop_stock") and int(Game.map.get("shop_floor", -1)) == Game.floor_num:
		stock = Game.map["shop_stock"]
		if not stock.any(func(x) -> bool: return str(x).begins_with("equip:")):
			_add_equip_stock()
		return
	_roll_stock()
	Game.map["shop_stock"] = stock
	Game.map["shop_floor"] = Game.floor_num


func _roll_stock() -> void:
	stock = ["apple_gel", "orange_gel", "lemon_gel", "life_bottle"]
	if Game.floor_num >= 2:
		stock.append("mixed_gel")
	for rid in DB.Items.RECIPES.keys():
		if not rid in Game.known_recipes:
			stock.append("recipe:" + rid)
			break
	_add_equip_stock()


# 武器・防具：出撃できる仲間の武器と、防具
func _add_equip_stock() -> void:
	for eid in DB.Equipment.stock_for(Game.floor_num):
		var it: Dictionary = DB.Equipment.get_item(eid)
		if it["char"] == "" or Game.is_joined(it["char"]):
			stock.append("equip:" + eid)


func _price(id: String) -> int:
	if id.begins_with("buff:"):
		return 260 + Game.floor_num * 40
	if id.begins_with("recipe:"):
		return 150
	if id.begins_with("equip:"):
		return DB.Equipment.get_item(id.substr(6))["price"]
	return DB.item(id)["price"]


func _refresh() -> void:
	# 買い物の後もカーソルを同じ位置に残す（コントローラー操作で迷子にならないように）
	var keep := -1
	var f := get_viewport().gui_get_focus_owner()
	if f != null and f.get_parent() == list:
		keep = f.get_index()
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()
	if mode != "equip":
		list.add_child(UI.label("― 道具 ―", 18, UI.C_DIM))
	for id in stock:
		if id.begins_with("buff:") and list.get_child_count() > 0 and not _has_header("― 加護"):
			list.add_child(UI.label("― 加護の護符（この層だけ有効）―", 18, UI.C_DIM))
		if id.begins_with("equip:") and not _has_header("― 武器"):
			list.add_child(UI.label("― 武器・防具 ―", 18, UI.C_DIM))
		var iid: String = id
		var b2 := _row(iid)
		b2.focus_entered.connect(func() -> void: _show_detail(iid))
		b2.mouse_entered.connect(func() -> void: _show_detail(iid))
		list.add_child(b2)
	var out := UI.button("店を出る", _leave, 20)
	out.focus_entered.connect(func() -> void: _show_detail(""))
	list.add_child(out)
	if keep >= 0:
		for i in range(mini(keep, list.get_child_count() - 1), -1, -1):
			var c := list.get_child(i)
			if c is Button and not c.disabled:
				c.grab_focus.call_deferred()
				return
	UI.focus_first(list)


func _info(id: String) -> Dictionary:
	if id.begins_with("buff:"):
		var b: Dictionary = DB.buff(id.substr(5))
		return {"name": b["name"] + "の護符", "desc": b["desc"], "icon": "light", "own": -1, "kind": "加護の護符（この層だけ）"}
	if id.begins_with("recipe:"):
		var r: Dictionary = DB.Items.RECIPES[id.substr(7)]
		return {"name": "レシピ：" + r["name"], "desc": r["desc"], "icon": "food", "own": -1, "kind": "レシピ（焚火で料理できる）"}
	if id.begins_with("equip:"):
		var eq: Dictionary = DB.Equipment.get_item(id.substr(6))
		var kind: String = ("武器（%s専用）" % DB.cname(eq["char"])) if eq["slot"] == "weapon" else "防具（誰でも）"
		return {"name": eq["name"], "desc": eq["desc"], "icon": {"angie": "staff", "sona": "gun", "jin": "katana"}.get(eq["char"], "sword") if eq["slot"] == "weapon" else "gear",
			"own": _equip_owned(eq["id"]), "kind": kind, "equip": eq}
	var it: Dictionary = DB.item(id)
	return {"name": it["name"], "desc": it["desc"], "icon": UI.item_icon_name(id), "own": Game.use_item_count(id), "kind": "道具"}


# 持っている数（装備中も含む）
func _equip_owned(eid: String) -> int:
	var n: int = int(Game.equip_bag.get(eid, 0))
	for pm in Game.party:
		if pm.get("weapon", "") == eid or pm.get("armor", "") == eid:
			n += 1
	return n


# 1行：アイコン・品名・所持数・値段（右寄せ）
func _row(id: String) -> Button:
	var info := _info(id)
	var b := UI.button("", func() -> void: _buy(id), 18)
	b.custom_minimum_size = Vector2(0, 52)
	b.disabled = Game.gald < _price(id)
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 12
	h.offset_right = -14
	h.add_theme_constant_override("separation", 10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(h)
	h.add_child(UI.icon(info["icon"], 36))
	var dim := 0.45 if b.disabled else 1.0
	var n := UI.label(info["name"], 18, Color(UI.C_TEXT, dim))
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	n.clip_text = true
	n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	h.add_child(n)
	if info["own"] >= 0:
		var o := UI.label("×%d" % info["own"], 15, Color(UI.C_DIM, dim))
		o.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		h.add_child(o)
	var pr := UI.label("%dG" % _price(id), 18, Color(UI.C_RED if b.disabled else UI.C_GOLD, 0.8 if b.disabled else 1.0), true)
	pr.custom_minimum_size = Vector2(64, 0)
	pr.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pr.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(pr)
	for c in h.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


func _show_detail(id: String) -> void:
	for c in detail.get_children():
		detail.remove_child(c)
		c.queue_free()
	if id == "" or not (id in stock):
		detail.add_child(UI.label("品を選ぶと、ここに\n説明が出ます。", 16, UI.C_DIM))
		return
	var info := _info(id)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	var ib := PanelContainer.new()
	ib.add_theme_stylebox_override("panel", UI.box(Color(0.02, 0.02, 0.06, 0.6), Color(UI.C_BORDER, 0.6), 1, 6))
	ib.add_child(UI.icon(info["icon"], 64))
	top.add_child(ib)
	var tv := VBoxContainer.new()
	tv.add_child(UI.label(info["kind"], 13, UI.C_DIM))
	var nm := UI.heading(info["name"], 22)
	nm.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	nm.custom_minimum_size = Vector2(150, 0)
	tv.add_child(nm)
	top.add_child(tv)
	detail.add_child(top)
	detail.add_child(UI.divider(236))
	var d := UI.label(info["desc"], 17)
	d.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	d.custom_minimum_size = Vector2(236, 0)
	detail.add_child(d)
	if info.has("equip"):
		_equip_compare(info["equip"])
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.add_child(sp)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 16)
	g.add_theme_constant_override("v_separation", 4)
	if info["own"] >= 0:
		_kv(g, "所持", "%d 個" % info["own"], UI.C_TEXT)
	_kv(g, "値段", "%d ガルド" % _price(id), UI.C_GOLD)
	var after := Game.gald - _price(id)
	_kv(g, "買った後", ("%d ガルド" % after) if after >= 0 else "お金が足りない", UI.C_TEXT if after >= 0 else UI.C_RED)
	detail.add_child(g)


# 装備できる仲間ごとに、いまの装備と比べて上がる数値
func _equip_compare(eq: Dictionary) -> void:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 12)
	for pm in Game.party:
		var cid: String = pm["id"]
		if not Game.can_equip(cid, eq["id"]):
			continue
		var cur: String = pm.get(eq["slot"], "")
		var cur_st: Dictionary = DB.Equipment.get_item(cur)["stats"] if cur != "" else {}
		var parts: Array = []
		var better := false
		for k in ["atk", "matk", "def", "mdef", "hp"]:
			var dv: int = int(eq["stats"].get(k, 0)) - int(cur_st.get(k, 0))
			if dv != 0:
				parts.append("%s%s%d" % [DB.Equipment.STAT_NAMES[k], "+" if dv > 0 else "", dv])
				better = better or dv > 0
		g.add_child(UI.label(DB.cname(cid), 15, DB.ccolor(cid).lightened(0.3), true))
		var txt: String = "装備中" if cur == eq["id"] else (" ".join(parts) if not parts.is_empty() else "変わらない")
		g.add_child(UI.label(txt, 15, UI.C_GREEN if better and cur != eq["id"] else UI.C_DIM))
	detail.add_child(g)


func _kv(g: GridContainer, k: String, v: String, col: Color) -> void:
	g.add_child(UI.label(k, 15, UI.C_DIM))
	var l := UI.label(v, 17, col, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_child(l)


# 支払った額が所持金の横から浮いて消える
func _pay_fx(price: int) -> void:
	var l := UI.outlined(UI.label("-%dG" % price, 22, UI.C_RED, true), 4)
	l.position = gald_label.position + Vector2(gald_label.get_minimum_size().x + 12, 0)
	add_child(l)
	var tw := l.create_tween().set_parallel()
	tw.tween_property(l, "position:y", l.position.y - 26, 0.7).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.7).set_delay(0.25)
	tw.chain().tween_callback(l.queue_free)
	var gt := gald_label.create_tween()
	gald_label.pivot_offset = gald_label.size * Vector2(0, 0.5)
	gt.tween_property(gald_label, "scale", Vector2(1.12, 1.12), 0.06)
	gt.tween_property(gald_label, "scale", Vector2.ONE, 0.18)


func _has_header(s: String) -> bool:
	for c in list.get_children():
		if c is Label and c.text.begins_with(s):
			return true
	return false


func _buy(id: String) -> void:
	var price = _price(id)
	if Game.gald < price:
		Sfx.play("cancel")
		return
	Game.gald -= price
	Sfx.play("coin")
	_pay_fx(price)
	if id.begins_with("buff:"):
		Game.add_floor_buff(id.substr(5))
		stock.erase(id)
		(Game.map.get("shop_stock", []) as Array).erase(id)
	elif id.begins_with("recipe:"):
		var rid = id.substr(7)
		Game.known_recipes.append(rid)
		Main.inst.toast("レシピ『%s』を覚えた！" % DB.Items.RECIPES[rid]["name"], "info")
		stock.erase(id)
		(Game.map.get("shop_stock", []) as Array).erase(id)
	elif id.begins_with("equip:"):
		var eid: String = id.substr(6)
		Game.equip_bag[eid] = int(Game.equip_bag.get(eid, 0)) + 1
		var who := Game.auto_equip(eid)
		var nm: String = DB.Equipment.get_item(eid)["name"]
		if who != "":
			Main.inst.toast("%sが%sを装備した！" % [DB.cname(who), nm], "info")
		else:
			Main.inst.toast("%sを手に入れた（メニューの装備で付け替え）" % nm, "info")
	else:
		Game.add_item(id)
	Game.count("shop_buys")
	if Game.is_joined("sona") and Game.count("sona_purse_check") == 3:
		_say("sona", "……ねえ、買いすぎじゃない？　財布はわたしが預かるわ。")
		Game.award_title("sona_purse", "sona")
	else:
		_say("towner", ["マイドアリ。", "ヒヒ、イイ買イ物ダ。", "マタ来ナ、上ヘ昇ル人。"][randi() % 3])
	_refresh()


func _say(sp: String, text: String) -> void:
	talk_label.text = "[b][color=#%s]%s[/color][/b]\n%s" % [DB.ccolor(sp).lightened(0.3).to_html(false), DB.cname(sp), text]
	Sfx.play("chat", 0.9, -8)


func _unhandled_input(event: InputEvent) -> void:
	# キャンセル（Bボタン・Esc）で店を出る
	if event.is_action_pressed("ui_cancel") and not Main.inst.busy:
		get_viewport().set_input_as_handled()
		_leave()


func _leave() -> void:
	Main.inst.goto("map", {"after": "shop"})


func _process(delta: float) -> void:
	t += delta
	if gald_label and absf(shown_gald - Game.gald) > 0.5:
		shown_gald = move_toward(shown_gald, Game.gald, maxf(40.0, absf(shown_gald - Game.gald) * 6.0) * delta)
		gald_label.text = "所持金  %d ガルド" % roundi(shown_gald)
	queue_redraw()


@onready var interior: Texture2D = UI.art("shop.png")


func _draw() -> void:
	if interior:
		draw_texture_rect(interior, Rect2(0, 0, 1280, 720), false)
		draw_rect(Rect2(0, 0, 755, 720), Color(0.07, 0.04, 0.10, 0.56))
		return
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.12, 0.08, 0.12))
	for i in range(8):
		draw_circle(Vector2(100 + i * 160, 20), 14 + sin(t * 3 + i) * 2, Color(1.0, 0.7, 0.35, 0.6))
	# 店主（異形）
	var c = Vector2(1010, 330)
	var bob = sin(t * 2.0) * 6.0
	draw_circle(c + Vector2(0, bob), 90, Color(0.4, 0.6, 0.5))
	for i in range(5):
		var a = PI * 0.2 + i * 0.25
		draw_line(c + Vector2(cos(a) * 80, sin(a) * 80 + bob), c + Vector2(cos(a) * 140, sin(a) * 140 + sin(t * 3 + i) * 10 + bob), Color(0.35, 0.55, 0.45), 10)
	draw_circle(c + Vector2(-26, -20 + bob), 18, Color.WHITE)
	draw_circle(c + Vector2(30, -14 + bob), 12, Color.WHITE)
	draw_circle(c + Vector2(-22, -20 + bob), 8, Color(0.1, 0.1, 0.1))
	draw_circle(c + Vector2(33, -14 + bob), 5, Color(0.1, 0.1, 0.1))
	draw_arc(c + Vector2(0, 26 + bob), 30, 0.3, PI - 0.3, 12, Color(0.2, 0.3, 0.25), 4)
	draw_rect(Rect2(820, 420, 380, 30), Color(0.35, 0.22, 0.12))
