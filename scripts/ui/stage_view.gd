# イベント会話の「ドットの芝居」。いる層の一枚絵を背景に、キャラの歩行ドット絵を立たせて、
# 話す人は向きを変えて跳ね、表情に合わせて仕草（驚いて跳ぶ・怒って震える・うつむく・汗…）をする。
# dialogue.gd が持ち、立ち絵の代わりに使う（スキットと焚火会話は今までどおり立ち絵）。
class_name StageView
extends Control

const K := 3.0              # 背景もキャラも 3px ドットで描く
const GROUND_Y := 452.0     # キャラの足元の高さ（画面）
const WALK_SPEED := 300.0
# 立ち位置（中央からの横のずれ, 奥行き）。人数が増えると外側へ並ぶ
const SLOTS := [Vector2(-70, 0), Vector2(90, 6), Vector2(-220, 10), Vector2(240, 2), Vector2(-360, 16), Vector2(380, 12), Vector2(0, -30)]
# 焚火の場面は火を囲んで座る（火の位置からのずれ）
const CAMP_SLOTS := [Vector2(-190, -6), Vector2(190, -4), Vector2(-120, 46), Vector2(124, 48), Vector2(-90, -52), Vector2(96, -50), Vector2(0, 64)]
# 歩行ドット絵（field/chara_<id>.png）の無いキャラの代わりの絵
const ALT_SPRITES := {"shasta": "field/boss_shasta.png", "nene": "field/boss_nene.png", "val": "field/boss_val.png",
	"zone": "field/boss_zone.png", "soldier": "field/sym_soldier.png", "towner": "field/npc_towner.png"}

var bg := "rec"
var paint: Texture2D
var src_center := Vector2.ZERO
var actors: Dictionary = {}   # cid -> Dictionary
var speaker := ""
var t := 0.0
var fire: Texture2D
var spot: Texture2D  # スポットライト（放射状のグラデーション）
var sky: Texture2D   # 一枚絵の外（空）に見せる遠景


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	UI.full(self)
	var fl: int = Game.floor_num
	var p := "res://assets/field_paint/f%d.png" % fl
	if ResourceLoader.exists(p):
		paint = load(p)
	fire = PixelArt.tex("field/obj_campfire.png")
	var fm: Dictionary = DB.FieldMaps.MAPS.get(fl, {})
	var sp := "res://assets/field_bg/%s.png" % fm.get("theme", "")
	if ResourceLoader.exists(sp):
		sky = load(sp)
	# 背景の中心：いまマップで立っている場所（その層にいるとき）。なければ絵の中央
	var c := Vector2.ZERO
	if paint:
		c = paint.get_size() / 2.0
		var pos: Array = Game.map.get("pos", [])
		if int(Game.map.get("floor", -1)) == fl and pos.size() == 2:
			c = Vector2(float(pos[0]), float(pos[1])) / 2.0   # マップは 1 マス 64、絵は 1 マス 32
	src_center = c


static func can_act(cid: String) -> bool:
	return PixelArt.has("field/chara_%s.png" % cid) or ALT_SPRITES.has(cid) or cid == "pots"


func _slot_x(i: int) -> Vector2:
	var s: Vector2 = (CAMP_SLOTS if bg == "camp" else SLOTS)[i % SLOTS.size()]
	return Vector2(640.0 + s.x, GROUND_Y + s.y)


# 話者が初めて出てきたら、画面の端から歩いて入ってくる
func enter(cid: String, instant: bool = false) -> void:
	if actors.has(cid) or not can_act(cid):
		return
	var home := _slot_x(actors.size())
	var from_left := home.x < 640.0
	var start := Vector2(-80.0 if from_left else 1360.0, home.y)
	actors[cid] = {"pos": home if instant else start, "home": home, "dir": 2 if from_left else 1, "walk": 0.0,
		"moving": not instant, "hop": 0.0, "hop_v": 0.0, "shake": 0.0, "mark": "", "mark_t": 0.0, "leaving": false, "lean": 0.0}


func leave(cid: String) -> void:
	if not actors.has(cid):
		return
	var a: Dictionary = actors[cid]
	a["leaving"] = true
	a["home"] = Vector2(-120.0 if a["pos"].x < 640.0 else 1400.0, a["pos"].y)
	a["mark"] = ""


func clear() -> void:
	actors.clear()


# 台詞ごとに：話す人は聞き手の方を向き、表情に合わせて仕草をする。ほかの人は話す人の方を向く
func act(cid: String, expr: String) -> void:
	speaker = cid
	if not actors.has(cid):
		enter(cid)
	if not actors.has(cid):
		return
	var a: Dictionary = actors[cid]
	var others := Vector2.ZERO
	var n := 0
	for k in actors:
		if k != cid:
			others += actors[k]["home"]
			n += 1
	for k in actors:
		var b: Dictionary = actors[k]
		if b["moving"]:
			continue
		if k == cid:
			if n > 0:
				b["dir"] = 2 if others.x / n > b["home"].x else 1
			else:
				b["dir"] = 0
		else:
			b["dir"] = 2 if a["home"].x > b["home"].x else 1
	for k in actors:
		actors[k]["mark"] = ""
		actors[k]["mark_t"] = 0.0
	match expr:
		"laugh":
			_hop(a, 260.0)
			a["mark"] = "♪"
		"smile":
			_hop(a, 140.0)
		"surprise":
			_hop(a, 380.0)
			a["mark"] = "!"
		"angry":
			a["shake"] = 0.45
			a["mark"] = "anger"
		"sad":
			a["dir"] = 0
			a["mark"] = "…"
		"cry":
			a["dir"] = 0
			a["mark"] = "tear"
		"think":
			a["mark"] = "…"
		"sweat":
			a["mark"] = "sweat"
			_hop(a, 90.0)
		"cold":
			a["dir"] = 1 if a["dir"] == 2 else 2   # そっぽを向く
		"serious":
			a["lean"] = 1.0
		_:
			_hop(a, 100.0)
	if a["mark"] != "":
		a["mark_t"] = 2.2


func _hop(a: Dictionary, v: float) -> void:
	if a["hop"] <= 0.0:
		a["hop_v"] = v


func _process(delta: float) -> void:
	t += delta
	for k in actors.keys():
		var a: Dictionary = actors[k]
		var to: Vector2 = a["home"] - a["pos"]
		if to.length() > 2.0:
			var step: float = min(to.length(), WALK_SPEED * delta)
			a["pos"] += to.normalized() * step
			a["walk"] += delta
			a["moving"] = true
			a["dir"] = 2 if to.x > 0 else 1
		else:
			if a["leaving"]:
				actors.erase(k)
				continue
			if a["moving"]:
				a["moving"] = false
				if bg == "camp":
					var hx: float = a["home"].x
					a["dir"] = 0 if abs(hx - 640.0) < 30.0 and a["home"].y < GROUND_Y else (3 if abs(hx - 640.0) < 30.0 else (2 if hx < 640.0 else 1))
				else:
					a["dir"] = 0 if speaker == "" else a["dir"]
		# 跳ねる
		if a["hop_v"] != 0.0 or a["hop"] > 0.0:
			a["hop"] += a["hop_v"] * delta
			a["hop_v"] -= 1600.0 * delta
			if a["hop"] <= 0.0:
				a["hop"] = 0.0
				a["hop_v"] = 0.0
		a["shake"] = max(0.0, a["shake"] - delta)
		a["mark_t"] = max(0.0, a["mark_t"] - delta)
		a["lean"] = max(0.0, a["lean"] - delta * 0.8)
	queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2(-20, -20), size + Vector2(40, 40))
	# 背景：その層の一枚絵を 3px ドットで（絵の外は遠景の空）
	draw_rect(r, Color(0.04, 0.04, 0.08))
	# 「black」は回想や場所のない場面：背景を描かず、暗闇にスポットライトだけ
	var void_bg := bg == "black"
	if sky and not void_bg:
		draw_texture_rect(sky, r, false)
	if paint and not void_bg:
		var src_size := Vector2(1320.0, 760.0) / K
		var c := src_center - Vector2(0, (GROUND_Y - 360.0) / K)
		var sp := c - src_size / 2.0
		sp.x = clamp(sp.x, 0.0, max(0.0, paint.get_width() - src_size.x))
		sp.y = clamp(sp.y, 0.0, max(0.0, paint.get_height() - src_size.y))
		draw_texture_rect_region(paint, r, Rect2(sp, src_size))
	else:
		draw_rect(r, Color(0.06, 0.06, 0.1))
	# 場面の色（回想の黒・記録・焚火・赤・白）と、キャラのまわりのスポットライト
	var dark: float = {"black": 0.0, "rec": 0.42, "floor": 0.3, "camp": 0.66, "red": 0.5, "none": 0.3, "white": 0.0}.get(bg, 0.4)
	draw_rect(r, Color(0.01, 0.01, 0.04, dark))
	if bg == "red":
		draw_rect(r, Color(0.6, 0.02, 0.05, 0.35))
	var lc := Color(1.0, 0.7, 0.35) if bg == "camp" else Color(0.85, 0.9, 1.0)
	if spot == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 128
		gt.height = 128
		spot = gt
	var sw := Vector2(820, 300)
	draw_texture_rect(spot, Rect2(Vector2(640, GROUND_Y - 14) - sw / 2.0, sw), false, Color(lc, 0.42 if void_bg else 0.22))
	if bg == "camp" and fire:
		var glow := 0.5 + sin(t * 9.0) * 0.06 + sin(t * 17.0) * 0.04
		for i in range(6):
			draw_circle(Vector2(640, GROUND_Y - 20), 300.0 - i * 45.0, Color(1.0, 0.55, 0.2, 0.06 * glow))
	# キャラと焚火（奥から順に）
	var ks: Array = actors.keys()
	if bg == "camp" and fire:
		ks.append("@fire")
	ks.sort_custom(func(a, b) -> bool: return _y_of(a) < _y_of(b))
	var old_scale := FieldArt.walker_scale
	FieldArt.walker_scale = K / 2.0
	for k in ks:
		if k == "@fire":
			PixelArt.draw_strip(self, fire, int(t * 8.0), Vector2(640, GROUND_Y + 6 - fire.get_height() * 5.0 / 2.0), Color.WHITE, 5.0)
		else:
			_draw_actor(k, actors[k])
	FieldArt.walker_scale = old_scale
	if bg == "white":
		draw_rect(r, Color(0.95, 0.95, 0.98, 0.4))


func _y_of(k: String) -> float:
	return GROUND_Y + 4.0 if k == "@fire" else float(actors[k]["pos"].y)


func _draw_actor(cid: String, a: Dictionary) -> void:
	var feet: Vector2 = a["pos"] + Vector2(sin(t * 60.0) * 4.0 * a["shake"] / 0.45, -a["hop"])
	if a["lean"] > 0.0:
		feet.x += (8.0 if a["dir"] == 2 else -8.0) * min(1.0, a["lean"])
	feet = (feet / K).floor() * K
	var head_y := feet.y - 150.0
	if cid == "pots":
		var pt: Texture2D = PixelArt.tex("battle/pots.png")
		var hover := feet + Vector2(0, -96 + sin(t * 3.0) * 6.0)
		FieldArt._shadow(self, a["pos"], 18, 6, 0.35)
		if pt:
			PixelArt.draw_strip(self, pt, int(t * 6.0), hover, Color.WHITE, K, a["dir"] == 1)
		head_y = hover.y - 50.0
	elif PixelArt.has("field/chara_%s.png" % cid):
		FieldArt.draw_walker(self, "chara_" + cid, cid, feet, a["dir"], a["walk"], a["moving"])
	elif ALT_SPRITES.has(cid):
		var tex: Texture2D = PixelArt.tex(ALT_SPRITES[cid])
		if tex:
			var kk: float = K   # マップと同じ比率のまま、ほかのキャラと同じ 3px ドットで
			FieldArt._shadow(self, a["pos"], 26, 8, 0.4)
			PixelArt.draw_strip(self, tex, int(t * 3.0), feet + Vector2(0, -tex.get_height() * kk / 2.0 + 4), Color.WHITE, kk, a["dir"] == 2)
			head_y = feet.y - tex.get_height() * kk - 6.0
	# 話している人の足元に小さな印
	if cid == speaker and not a["moving"]:
		_ellipse(a["pos"] + Vector2(0, 2), Vector2(34, 10), Color(1.0, 0.9, 0.5, 0.25 + sin(t * 5.0) * 0.08))
	if a["mark_t"] > 0.0 and a["mark"] != "":
		_draw_mark(a["mark"], Vector2(feet.x + 30, head_y), a["mark_t"])


func _draw_mark(m: String, p: Vector2, life: float) -> void:
	var al: float = clamp(life / 0.4, 0.0, 1.0)
	var pop: float = 1.0 + max(0.0, (life - 1.9)) * 1.5
	match m:
		"anger":
			var c := Color(0.95, 0.15, 0.15, al)
			var s := 9.0 * pop
			for d in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				draw_line(p + d * s * 0.35, p + d * s * 1.1 + Vector2(d.x * 0.0, 0), c, 5.0)
		"sweat":
			var y := p.y + (2.2 - life) * 10.0
			draw_circle(Vector2(p.x + 4, y + 8), 6.0, Color(0.6, 0.85, 1.0, al))
			draw_colored_polygon(PackedVector2Array([Vector2(p.x + 4, y - 6), Vector2(p.x - 2, y + 6), Vector2(p.x + 10, y + 6)]), Color(0.6, 0.85, 1.0, al))
		"tear":
			for i in range(2):
				var yy := p.y + 30.0 + fmod((2.2 - life) * 60.0 + i * 22.0, 44.0)
				draw_rect(Rect2(p.x - 36 + i * 18, yy, 6, 9), Color(0.6, 0.85, 1.0, al * 0.9))
		_:
			# 吹き出し（! ♪ …）
			var txt := m
			var fs := 30
			var w := UI.FONT_BOLD.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 22.0
			var box := Rect2(p + Vector2(-w / 2.0, -40) * pop, Vector2(w, 40) * pop)
			draw_rect(box, Color(1, 1, 1, al))
			draw_rect(box, Color(0.1, 0.1, 0.15, al), false, 3.0)
			var col := Color(0.9, 0.15, 0.1, al) if m == "!" else Color(0.15, 0.15, 0.25, al)
			draw_string(UI.FONT_BOLD, box.position + Vector2(11, 31) * pop, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs * pop), col)


func _ellipse(c: Vector2, rad: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(24):
		var ang := TAU * i / 24.0
		pts.append(c + Vector2(cos(ang) * rad.x, sin(ang) * rad.y))
	draw_colored_polygon(pts, col)
