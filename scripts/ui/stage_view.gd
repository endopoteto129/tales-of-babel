# イベント会話の「ドットの芝居」（横から見た舞台）。
# 背景は層ごとの横長の景色（戦闘と同じ絵）や焚火の絵。キャラは戦闘と同じドット絵（無いキャラは歩行の絵）で、
# 場面ごとの演出台本（data/stage_direction.gd）に沿って、立ち位置・歩き・向き・ポーズ・感情の印を変える。
# 台本のない台詞でも、話す人は聞き手の方を向き、表情に合わせて小さく反応する。
# dialogue.gd が持ち、立ち絵の代わりに使う（スキットと焚火会話は今までどおり立ち絵）。
class_name StageView
extends Control

const K := 3.0               # キャラのドットの大きさ
const GROUND_Y := 490.0      # 足元の高さ（背景の地面に合わせる。会話の枠より上）
const BG_SHIFT := -110.0     # 戦闘の背景を上へずらして、地面を GROUND_Y に合わせる
const WALK_SPEED := 190.0
const RUN_SPEED := 420.0
# 台本の無いときの立ち位置（左から順に）
const SLOTS := [480.0, 760.0, 340.0, 900.0, 200.0, 1040.0, 620.0]
const CAMP_FIRE := Vector2(425, 486)
const CAMP_SLOTS := [Vector2(250, 492), Vector2(600, 492), Vector2(150, 506), Vector2(700, 506), Vector2(330, 470), Vector2(520, 470), Vector2(800, 488)]
# 戦闘の絵が無いキャラ → 歩行の絵（field/chara_<id>.png）か、その代わり
const WALK_ALT := {"soldier": "field/sym_soldier.png"}
# 戦闘の絵の並び（fighter_art.gd と同じ）
const HERO_ROWS := {"idle": [0, 4], "walk": [1, 6], "run": [1, 6], "jump": [2, 2], "guard": [3, 2], "attack": [4, 4],
	"tech": [7, 6], "cast": [8, 4], "hit": [9, 2], "down": [10, 3], "kneel": [10, 3], "win": [11, 4]}
const ENEMY_ROWS := {"idle": [0, 4], "walk": [1, 4], "run": [1, 4], "guard": [2, 2], "cast": [2, 2], "attack": [3, 4],
	"tech": [3, 4], "hit": [4, 2], "down": [5, 3], "kneel": [5, 3], "win": [0, 4]}
# 戦闘の絵のファイル（cid → battle/ の名前）
const BATTLE_SHEET := {"ren": "ren", "angie": "angie", "sona": "sona", "jin": "jin", "john": "john", "nine": "nine",
	"shasta": "boss_shasta", "nene": "boss_nene", "val": "boss_val", "zone": "boss_zone", "soldier": "soldier"}

var bg := "rec"              # dialogue.gd から（black / white / red / camp / rec / none）
var set_name := ""           # 舞台の背景（grass / town / … / camp / void）
var tint := ""               # 色味（night / sepia / red / sunset / dim / white）
var direction: Dictionary = {}
var cue_i := 0
var actors: Dictionary = {}  # cid -> Dictionary
var props: Array = []        # [["throne", x], …]
var speaker := ""
var t := 0.0
var fade := 0.0
var quake := 0.0
var fxs: Array = []
var _tex: Dictionary = {}
var spot: Texture2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	UI.full(self)
	if set_name == "":
		set_name = default_set()


static func default_set() -> String:
	var fm: Dictionary = DB.FieldMaps.MAPS.get(Game.floor_num, {})
	return str(fm.get("theme", "grass"))


static func can_act(cid: String) -> bool:
	return BATTLE_SHEET.has(cid) or cid == "pots" or PixelArt.has("field/chara_%s.png" % cid) or PixelArt.has("field/npc_%s.png" % cid) or WALK_ALT.has(cid)


func _img(path: String) -> Texture2D:
	if not _tex.has(path):
		_tex[path] = load(path) if ResourceLoader.exists(path) else null
	return _tex[path]


# ------------------------------------------------------------ 台本
func load_direction(story_id: String) -> void:
	direction = DB.StageDirection.DATA.get(story_id, {}).duplicate()
	cue_i = 0
	if direction.is_empty():
		return
	var cues: Array = direction.get("cues", []).duplicate()
	cues.sort_custom(func(x, y) -> bool: return (-1 if typeof(x[0]) == TYPE_STRING else int(x[0])) < (-1 if typeof(y[0]) == TYPE_STRING else int(y[0])))
	direction["cues"] = cues
	set_name = str(direction.get("set", set_name if set_name != "" else default_set()))
	tint = str(direction.get("tint", ""))
	props = direction.get("props", []).duplicate(true)
	for c in direction.get("cast", []):
		var e: Array = c
		_place(str(e[0]), float(e[1]), str(e[2]) if e.size() > 2 else "r", float(e[3]) if e.size() > 3 else 0.0)
	_run_cues_for("@start")


# 会話の各行（命令の行も含む）を処理する直前に、その行番号で呼ぶ。台本の「この行で」の演出を実行する
func on_index(i: int) -> void:
	_run_cues_for(i)


# 台本の cues は [行番号, [命令...]] の並び。-1 は会話の始まり（@start と同じ）
func _run_cues_for(at) -> void:
	var cues: Array = direction.get("cues", [])
	var i := -1 if typeof(at) == TYPE_STRING else int(at)
	while cue_i < cues.size():
		var cue: Array = cues[cue_i]
		var anchor = cue[0]
		var n := -1 if typeof(anchor) == TYPE_STRING else int(anchor)
		if n > i:
			return
		cue_i += 1
		for c in cue[1]:
			_do(c)


func has_direction() -> bool:
	return not direction.is_empty()


func _do(c: Array) -> void:
	var op := str(c[0])
	match op:
		"pos":
			_place(str(c[1]), float(c[2]), str(c[3]) if c.size() > 3 else "", float(c[4]) if c.size() > 4 else 0.0)
		"walk", "run":
			var a := _actor(str(c[1]))
			if a.is_empty():
				return
			a["home"] = Vector2(float(c[2]), a["home"].y)
			a["speed"] = RUN_SPEED if op == "run" else WALK_SPEED
			a["then_face"] = str(c[3]) if c.size() > 3 else ""
			a["face_lock"] = 0
		"enter":
			var cid := str(c[1])
			var side := str(c[3]) if c.size() > 3 else ("l" if float(c[2]) < 640.0 else "r")
			_place(cid, -90.0 if side == "l" else 1370.0, "r" if side == "l" else "l", float(c[5]) if c.size() > 5 else 0.0)
			var a2 := _actor(cid)
			a2["home"] = Vector2(float(c[2]), a2["home"].y)
			a2["speed"] = RUN_SPEED if c.size() > 4 and str(c[4]) == "run" else WALK_SPEED
		"exit":
			var a3 := _actor(str(c[1]))
			if a3.is_empty():
				return
			var side2 := str(c[2]) if c.size() > 2 else ("l" if a3["pos"].x < 640.0 else "r")
			a3["home"] = Vector2(-120.0 if side2 == "l" else 1400.0, a3["home"].y)
			a3["speed"] = RUN_SPEED if c.size() > 3 and str(c[3]) == "run" else WALK_SPEED
			a3["leaving"] = true
		"face":
			var a4 := _actor(str(c[1]))
			if not a4.is_empty():
				_face(a4, str(c[2]))
				# この台詞の間は自動で向きを変えない（"hold" なら次に動くまで）
				a4["face_lock"] = 2 if c.size() > 3 and str(c[3]) == "hold" else 1
		"pose":
			var a5 := _actor(str(c[1]))
			if not a5.is_empty():
				a5["pose"] = str(c[2])
				a5["pose_t"] = float(c[3]) if c.size() > 3 else 0.0
				a5["anim_t"] = 0.0
		"hop":
			var a6 := _actor(str(c[1]))
			if not a6.is_empty():
				_hop(a6, float(c[2]) if c.size() > 2 else 260.0)
		"emote":
			var a7 := _actor(str(c[1]))
			if not a7.is_empty():
				a7["mark"] = str(c[2])
				a7["mark_t"] = 2.2
				a7["mark_fresh"] = true
		"lift":
			var a8 := _actor(str(c[1]))
			if not a8.is_empty():
				a8["lift_to"] = float(c[2])
				a8["lift_v"] = float(c[3]) if c.size() > 3 else 500.0
		"hide":
			actors.erase(str(c[1]))
		"set":
			set_name = str(c[1])
			tint = str(c[2]) if c.size() > 2 else ""
			fade = 1.0
		"clear":
			actors.clear()
			props.clear()
		"fade":
			fade = float(c[1]) if c.size() > 1 else 1.0
		"tint":
			tint = str(c[1]) if c.size() > 1 else ""
		"bgm":
			if Bgm.has_track(str(c[1])):
				Bgm.play(str(c[1]), 1.2)
		"quake":
			quake = float(c[1]) if c.size() > 1 else 0.6
		"prop":
			props.append([str(c[1]), float(c[2])])
		"unprop":
			props = props.filter(func(p) -> bool: return p[0] != str(c[1]))
		"fx":
			fxs.append({"kind": str(c[1]), "p": Vector2(float(c[2]), float(c[3]) if c.size() > 3 else GROUND_Y - 60.0), "t": 0.0})


func _actor(cid: String) -> Dictionary:
	return actors.get(cid, {})


func _place(cid: String, x: float, face: String, depth: float = 0.0) -> void:
	if not can_act(cid):
		return
	var y := GROUND_Y + depth
	if actors.has(cid):
		var a: Dictionary = actors[cid]
		a["pos"] = Vector2(x, y)
		a["home"] = a["pos"]
		a["leaving"] = false
		if face != "":
			_face(a, face)
		return
	actors[cid] = {"pos": Vector2(x, y), "home": Vector2(x, y), "dir": 1 if face != "l" else -1, "walk": 0.0, "moving": false,
		"speed": WALK_SPEED, "hop": 0.0, "hop_v": 0.0, "shake": 0.0, "mark": "", "mark_t": 0.0, "leaving": false,
		"pose": "idle", "pose_t": 0.0, "anim_t": randf() * 2.0, "then_face": "", "lift": 0.0, "lift_to": 0.0,
		"face_lock": 0, "mark_fresh": false}


func _face(a: Dictionary, f: String) -> void:
	match f:
		"l":
			a["dir"] = -1
		"r":
			a["dir"] = 1
		"":
			pass
		_:
			if actors.has(f):
				a["dir"] = 1 if actors[f]["pos"].x > a["pos"].x else -1


# ------------------------------------------------------------ 台本が無いときの入り方（今までの互換）
func enter(cid: String, instant: bool = false) -> void:
	if actors.has(cid) or not can_act(cid):
		return
	var n := actors.size()
	if set_name == "camp":
		var cs: Vector2 = CAMP_SLOTS[n % CAMP_SLOTS.size()]
		_place(cid, cs.x, "r" if cs.x < CAMP_FIRE.x else "l", cs.y - GROUND_Y)
		return
	var hx: float = SLOTS[n % SLOTS.size()]
	if instant:
		_place(cid, hx, "r" if hx < 640.0 else "l")
		return
	_do(["enter", cid, hx, "l" if hx < 640.0 else "r"])


func leave(cid: String) -> void:
	if actors.has(cid):
		_do(["exit", cid])


func clear() -> void:
	actors.clear()
	props.clear()
	fxs.clear()


# 台詞ごとに：話す人は聞き手の方を向き、表情に合わせて仕草をする。ほかの人は話す人の方を向く
func act(cid: String, expr: String) -> void:
	speaker = cid
	if not actors.has(cid):
		enter(cid)
	if not actors.has(cid):
		return
	var a: Dictionary = actors[cid]
	var others := 0.0
	var n := 0
	for k in actors:
		if k != cid and not actors[k]["leaving"]:
			others += actors[k]["pos"].x
			n += 1
	if not a["moving"] and n > 0 and a["then_face"] == "" and a["face_lock"] == 0:
		a["dir"] = 1 if others / n > a["pos"].x else -1
	for k in actors:
		var b: Dictionary = actors[k]
		if k != cid and not b["moving"] and b["then_face"] == "" and b["face_lock"] == 0 and b["pose"] in ["idle", "guard"]:
			b["dir"] = 1 if a["pos"].x > b["pos"].x else -1
		if b["face_lock"] == 1:
			b["face_lock"] = 0
		# 台本がこの台詞で付けたマークは残す
		if b["mark_fresh"]:
			b["mark_fresh"] = false
		else:
			b["mark"] = ""
			b["mark_t"] = 0.0
	# 台本でポーズを固定している間（倒れている等）は、表情の仕草を重ねない
	if a["pose"] in ["down", "kneel", "cast"] and a["pose_t"] <= 0.0:
		return
	match expr:
		"laugh":
			_hop(a, 240.0)
			_pose(a, "win", 1.2)
			a["mark"] = "♪"
		"smile":
			_hop(a, 120.0)
		"surprise":
			_hop(a, 300.0)
			_pose(a, "hit", 0.35)
			a["mark"] = "!"
		"angry":
			a["shake"] = 0.45
			_pose(a, "guard", 0.8)
			a["mark"] = "anger"
		"sad":
			a["mark"] = "…"
		"cry":
			a["mark"] = "tear"
		"think":
			a["mark"] = "?"
		"sweat":
			a["mark"] = "sweat"
			_hop(a, 80.0)
		"cold":
			pass
		"serious":
			pass
		"blank":
			a["anim_t"] = 0.0
		_:
			_hop(a, 70.0)
	if a["mark"] != "":
		a["mark_t"] = 2.2


func _pose(a: Dictionary, p: String, dur: float) -> void:
	if a["pose"] in ["idle", "guard", "win", "hit"]:
		a["pose"] = p
		a["pose_t"] = dur
		a["anim_t"] = 0.0


func _hop(a: Dictionary, v: float) -> void:
	if a["hop"] <= 0.0:
		a["hop_v"] = v


# ------------------------------------------------------------ 動き
func _process(delta: float) -> void:
	t += delta
	quake = max(0.0, quake - delta)
	fade = max(0.0, fade - delta * 1.6)
	for k in actors.keys():
		var a: Dictionary = actors[k]
		a["anim_t"] += delta
		var to: Vector2 = a["home"] - a["pos"]
		if to.length() > 2.0:
			var step: float = min(to.length(), float(a["speed"]) * delta)
			a["pos"] += to.normalized() * step
			a["walk"] += delta
			a["moving"] = true
			if abs(to.x) > 1.0:
				a["dir"] = 1 if to.x > 0 else -1
		else:
			if a["leaving"]:
				actors.erase(k)
				continue
			if a["moving"]:
				a["moving"] = false
				if a["then_face"] != "":
					_face(a, a["then_face"])
					a["then_face"] = ""
		if a["hop_v"] != 0.0 or a["hop"] > 0.0:
			a["hop"] += a["hop_v"] * delta
			a["hop_v"] -= 1600.0 * delta
			if a["hop"] <= 0.0:
				a["hop"] = 0.0
				a["hop_v"] = 0.0
		if a["pose_t"] > 0.0:
			a["pose_t"] -= delta
			if a["pose_t"] <= 0.0:
				a["pose_t"] = 0.0
				a["pose"] = "idle"
		a["lift"] = move_toward(a["lift"], a["lift_to"], delta * float(a.get("lift_v", 500.0)))
		a["shake"] = max(0.0, a["shake"] - delta)
		a["mark_t"] = max(0.0, a["mark_t"] - delta)
	for f in fxs:
		f["t"] += delta
	fxs = fxs.filter(func(f) -> bool: return f["t"] < 1.2)
	queue_redraw()


# ------------------------------------------------------------ 描画
func _draw() -> void:
	var off := Vector2(sin(t * 50.0), cos(t * 43.0)) * 8.0 * quake
	draw_set_transform(off)
	var r := Rect2(Vector2(-30, -30), size + Vector2(60, 60))
	draw_rect(r, Color(0.03, 0.03, 0.06))
	var directed := not direction.is_empty()
	var void_bg := set_name == "void" or (bg == "black" and not directed)
	if not void_bg:
		_draw_set(r)
	# 色味
	var tn := tint
	if bg == "red" and not directed:
		tn = "red"
	match tn:
		"night":
			draw_rect(r, Color(0.04, 0.05, 0.18, 0.45))
		"sepia":
			draw_rect(r, Color(0.35, 0.25, 0.12, 0.35))
			draw_rect(r, Color(0.0, 0.0, 0.0, 0.2))
		"red":
			draw_rect(r, Color(0.45, 0.02, 0.04, 0.42))
			for i in range(14):
				# 舞い上がる火の粉
				var ex := fmod(i * 97.0 + t * 30.0 * (1.0 + i % 3), 1300.0)
				var ey := 700.0 - fmod(t * 90.0 + i * 61.0, 700.0)
				draw_rect(Rect2(Vector2(ex, ey).floor(), Vector2(4, 4)), Color(1.0, 0.6, 0.2, 0.7))
		"sunset":
			draw_rect(r, Color(0.6, 0.3, 0.1, 0.25))
		"dim":
			draw_rect(r, Color(0.0, 0.0, 0.05, 0.4))
		"white":
			draw_rect(r, Color(0.95, 0.95, 1.0, 0.3))
	if void_bg:
		_draw_spot()
	# 小道具
	for p in props:
		_draw_prop(str(p[0]), float(p[1]))
	# キャラ（奥から）
	var ks: Array = actors.keys()
	ks.sort_custom(func(a, b) -> bool: return actors[a]["pos"].y < actors[b]["pos"].y)
	if set_name == "camp" and not void_bg:
		_draw_fire()
	for k in ks:
		_draw_actor(k, actors[k])
	for f in fxs:
		_draw_fx(f)
	draw_set_transform(Vector2.ZERO)
	if fade > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, min(1.0, fade)))


func _draw_set(r: Rect2) -> void:
	if set_name == "camp":
		var cp: Texture2D = UI.art("camp.png")
		if cp:
			draw_texture_rect(cp, Rect2(0, 0, 1280, 720), false)
			draw_rect(r, Color(0.02, 0.02, 0.08, 0.25))
		return
	var path := "res://assets/battle_bg/%s.png" % set_name
	var tex := _img(path)
	if tex == null:
		tex = _img("res://assets/battle_bg/%s.png" % default_set())
	if tex:
		draw_texture_rect(tex, Rect2(0, BG_SHIFT, 1280, 720), false)
		# ずらした分の下の空き（会話の枠の裏）は地面の色で埋める
		draw_texture_rect_region(tex, Rect2(0, 720 + BG_SHIFT, 1280, -BG_SHIFT + 40), Rect2(0, 359, 640, 1))


func _draw_spot() -> void:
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
	var sw := Vector2(900, 320)
	draw_texture_rect(spot, Rect2(Vector2(640, GROUND_Y - 10) - sw / 2.0, sw), false, Color(0.85, 0.9, 1.0, 0.35))


func _draw_fire() -> void:
	var fire: Texture2D = PixelArt.tex("field/obj_campfire.png")
	var glow := 0.5 + sin(t * 9.0) * 0.06 + sin(t * 17.0) * 0.04
	for i in range(6):
		draw_circle(CAMP_FIRE + Vector2(0, -30), 280.0 - i * 42.0, Color(1.0, 0.55, 0.2, 0.05 * glow))
	if fire:
		PixelArt.draw_strip(self, fire, int(t * 8.0), CAMP_FIRE + Vector2(0, -fire.get_height() * 2.5), Color.WHITE, 5.0)


func _draw_prop(kind: String, x: float) -> void:
	match kind:
		"throne":
			# 白い玉座（ドット）
			var b := Vector2(x, GROUND_Y - 6)
			var c1 := Color(0.95, 0.95, 1.0)
			var c2 := Color(0.72, 0.74, 0.86)
			var gold := Color(1.0, 0.85, 0.45)
			draw_rect(Rect2(b + Vector2(-60, -36), Vector2(120, 36)), c2)
			draw_rect(Rect2(b + Vector2(-54, -48), Vector2(108, 14)), c1)
			draw_rect(Rect2(b + Vector2(-48, -168), Vector2(96, 122)), c1)
			draw_rect(Rect2(b + Vector2(-36, -156), Vector2(72, 104)), c2)
			draw_rect(Rect2(b + Vector2(-60, -84), Vector2(14, 48)), c1)
			draw_rect(Rect2(b + Vector2(46, -84), Vector2(14, 48)), c1)
			draw_rect(Rect2(b + Vector2(-6, -186), Vector2(12, 18)), gold)
			draw_rect(Rect2(b + Vector2(-48, -168), Vector2(96, 6)), gold)
			draw_circle(b + Vector2(0, -100), 120.0 + sin(t * 2.0) * 6.0, Color(1, 1, 0.9, 0.08))
		"stone":
			var b2 := Vector2(x, GROUND_Y - 4)
			draw_rect(Rect2(b2 + Vector2(-46, -120), Vector2(92, 120)), Color(0.45, 0.42, 0.4))
			draw_rect(Rect2(b2 + Vector2(-40, -114), Vector2(80, 108)), Color(0.58, 0.55, 0.5))
			for i in range(6):
				draw_rect(Rect2(b2 + Vector2(-30, -100 + i * 16), Vector2(60 - (i % 3) * 10, 4)), Color(0.35, 0.6, 0.9, 0.7))
		"glowbamboo":
			var b3 := Vector2(x, GROUND_Y)
			draw_rect(Rect2(b3 + Vector2(-10, -260), Vector2(20, 260)), Color(0.8, 1.0, 0.6, 0.85 + sin(t * 4.0) * 0.1))
			draw_circle(b3 + Vector2(0, -130), 70.0, Color(0.9, 1.0, 0.6, 0.12))
		"grave":
			var b4 := Vector2(x, GROUND_Y)
			draw_rect(Rect2(b4 + Vector2(-22, -66), Vector2(44, 66)), Color(0.55, 0.55, 0.58))
			draw_rect(Rect2(b4 + Vector2(-16, -60), Vector2(32, 54)), Color(0.68, 0.68, 0.7))
			draw_rect(Rect2(b4 + Vector2(-26, -6), Vector2(52, 8)), Color(0.4, 0.38, 0.36))
		"radio":
			var b5 := Vector2(x, GROUND_Y)
			draw_rect(Rect2(b5 + Vector2(-20, -30), Vector2(40, 30)), Color(0.3, 0.32, 0.36))
			draw_rect(Rect2(b5 + Vector2(-14, -24), Vector2(16, 10)), Color(0.4, 1.0, 0.7, 0.6 + sin(t * 8.0) * 0.3))
			draw_line(b5 + Vector2(10, -30), b5 + Vector2(18, -60), Color(0.6, 0.6, 0.65), 3.0)
		"table":
			var b6 := Vector2(x, GROUND_Y)
			draw_rect(Rect2(b6 + Vector2(-140, -58), Vector2(280, 12)), Color(0.45, 0.3, 0.2))
			draw_rect(Rect2(b6 + Vector2(-130, -46), Vector2(10, 46)), Color(0.35, 0.22, 0.15))
			draw_rect(Rect2(b6 + Vector2(120, -46), Vector2(10, 46)), Color(0.35, 0.22, 0.15))


func _sheet_of(cid: String) -> Texture2D:
	if cid == "ren" and Game.flags.get("red_cape", false):
		var cape := PixelArt.tex("battle/ren_cape.png")
		if cape:
			return cape
	if BATTLE_SHEET.has(cid):
		return PixelArt.tex("battle/%s.png" % BATTLE_SHEET[cid])
	return null


func _draw_actor(cid: String, a: Dictionary) -> void:
	var feet: Vector2 = a["pos"] + Vector2(sin(t * 60.0) * 4.0 * a["shake"] / 0.45, -a["hop"] - a["lift"])
	feet = (feet / K).floor() * K
	var head_y := feet.y - 130.0
	var flip: bool = a["dir"] < 0
	# 影
	FieldArt._shadow(self, a["pos"], 30, 8, 0.38 * (1.0 - min(1.0, a["lift"] / 200.0)))
	var pose: String = a["pose"]
	if a["moving"]:
		pose = "run" if float(a["speed"]) > WALK_SPEED else "walk"
	if cid == "pots":
		var pt: Texture2D = PixelArt.tex("battle/pots.png")
		var hover := feet + Vector2(0, -110 + sin(t * 3.0) * 6.0)
		if pt:
			PixelArt.draw_strip(self, pt, int(t * 6.0), hover, Color.WHITE, 4.0, flip)
		head_y = hover.y - 40.0
	elif cid == "nine":
		var nt: Texture2D = PixelArt.tex("battle/nine.png")
		if nt:
			var row := 1 if pose in ["win"] else 0
			var fr := int(a["anim_t"] * (8.0 if a["moving"] else 6.0)) % 4
			if pose == "blank" or speaker == "nine" and false:
				fr = 0
			PixelArt.draw_cell(self, nt, 8, 2, fr, row, feet + Vector2(0, 6), flip, Color.WHITE, K)
			head_y = feet.y - 96.0
	else:
		var sheet := _sheet_of(cid)
		if sheet:
			var cell: float = sheet.get_width() / 8.0
			var rows: int = max(1, int(round(sheet.get_height() / cell)))
			var hero := rows >= 12
			var table: Dictionary = HERO_ROWS if hero else ENEMY_ROWS
			var rd: Array = table.get(pose, table["idle"])
			var fps := 12.0 if pose == "run" else (9.0 if pose == "walk" else 6.0)
			var fr2 := int(a["anim_t"] * fps) % int(rd[1])
			match pose:
				"down":
					fr2 = 0 if a["anim_t"] < 0.2 else 1
				"kneel":
					# 倒れの行の最初の絵（膝をついてよろめく）
					fr2 = 0
				"hit", "guard":
					fr2 = min(int(a["anim_t"] * 10.0), int(rd[1]) - 1)
				"tech", "attack":
					fr2 = min(int(a["anim_t"] * 12.0), int(rd[1]) - 1)
			PixelArt.draw_cell(self, sheet, 8, rows, fr2, min(int(rd[0]), rows - 1), feet + Vector2(0, 8), flip, Color.WHITE, K)
			head_y = feet.y - cell * K * 0.8
			if pose in ["down"]:
				head_y = feet.y - 50.0
		else:
			# 歩行の絵（左右の向き：行 1 が左、行 2 が右）
			var sname := "chara_" + cid
			if not PixelArt.has("field/%s.png" % sname):
				sname = "npc_" + cid
			var wtex: Texture2D = PixelArt.tex("field/%s.png" % sname)
			if wtex:
				var old := FieldArt.walker_scale
				FieldArt.walker_scale = K / 2.0
				FieldArt.draw_walker(self, sname, cid, feet, 1 if flip else 2, a["walk"], a["moving"])
				FieldArt.walker_scale = old
				head_y = feet.y - 120.0
			elif WALK_ALT.has(cid):
				var tex: Texture2D = PixelArt.tex(WALK_ALT[cid])
				if tex:
					PixelArt.draw_strip(self, tex, int(t * 3.0), feet + Vector2(0, -tex.get_height() * K / 2.0 + 4), Color.WHITE, K, flip)
					head_y = feet.y - tex.get_height() * K - 6.0
	# 話している人の足元に小さな光
	if cid == speaker and not a["moving"]:
		_ellipse(a["pos"] + Vector2(0, 2), Vector2(40, 10), Color(1.0, 0.9, 0.5, 0.22 + sin(t * 5.0) * 0.07))
	if a["mark_t"] > 0.0 and a["mark"] != "":
		_draw_mark(a["mark"], Vector2(feet.x + (26 if not flip else -26), head_y), a["mark_t"])


func _draw_fx(f: Dictionary) -> void:
	var k: float = f["t"] / 1.2
	var p: Vector2 = f["p"]
	match f["kind"]:
		"slash":
			var w: float = 420.0 * min(1.0, k * 4.0)
			draw_line(p + Vector2(-w / 2, 40), p + Vector2(w / 2, -40), Color(1, 1, 1, 1.0 - k), 10.0 * (1.0 - k) + 2.0)
			draw_line(p + Vector2(-w / 2, 40), p + Vector2(w / 2, -40), Color(1.0, 0.4, 0.3, 0.6 * (1.0 - k)), 22.0 * (1.0 - k))
		"burst":
			for i in range(12):
				var ang := TAU * i / 12.0
				var d := 30.0 + 220.0 * k
				draw_rect(Rect2((p + Vector2(cos(ang), sin(ang)) * d).floor(), Vector2(6, 6)), Color(1.0, 0.9, 0.5, 1.0 - k))
			draw_circle(p, 40.0 + 200.0 * k, Color(1.0, 0.85, 0.4, 0.25 * (1.0 - k)))
		"dust":
			for i in range(8):
				var dx := (i - 3.5) * 22.0 * (0.5 + k)
				draw_circle(p + Vector2(dx, -k * 30.0 - abs(dx) * 0.1), 14.0 * (1.0 - k) + 4.0, Color(0.85, 0.8, 0.7, 0.5 * (1.0 - k)))
		"sparkle":
			for i in range(10):
				var ang2 := TAU * i / 10.0 + k * 2.0
				var q := p + Vector2(cos(ang2), sin(ang2)) * (40.0 + 60.0 * k)
				draw_rect(Rect2(q.floor() - Vector2(3, 3), Vector2(6, 6)), Color(1, 1, 0.8, 1.0 - k))
		"aura":
			draw_circle(p, 60.0 + 500.0 * k, Color(1.0, 0.82, 0.35, 0.35 * (1.0 - k)))
			draw_arc(p, 60.0 + 500.0 * k, 0, TAU, 64, Color(1.0, 0.9, 0.5, 0.8 * (1.0 - k)), 6.0)


func _draw_mark(m: String, p: Vector2, life: float) -> void:
	var al: float = clamp(life / 0.4, 0.0, 1.0)
	var pop: float = 1.0 + max(0.0, (life - 1.9)) * 1.5
	match m:
		"anger":
			var c := Color(0.95, 0.15, 0.15, al)
			var s := 9.0 * pop
			for d in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				draw_line(p + d * s * 0.35, p + d * s * 1.1, c, 5.0)
		"sweat":
			var y := p.y + (2.2 - life) * 10.0
			draw_circle(Vector2(p.x + 4, y + 8), 6.0, Color(0.6, 0.85, 1.0, al))
			draw_colored_polygon(PackedVector2Array([Vector2(p.x + 4, y - 6), Vector2(p.x - 2, y + 6), Vector2(p.x + 10, y + 6)]), Color(0.6, 0.85, 1.0, al))
		"tear":
			for i in range(2):
				var yy := p.y + 30.0 + fmod((2.2 - life) * 60.0 + i * 22.0, 44.0)
				draw_rect(Rect2(p.x - 36 + i * 18, yy, 6, 9), Color(0.6, 0.85, 1.0, al * 0.9))
		"heart":
			var hc := Color(1.0, 0.45, 0.6, al)
			draw_circle(p + Vector2(-7, -6) * pop, 8.0 * pop, hc)
			draw_circle(p + Vector2(7, -6) * pop, 8.0 * pop, hc)
			draw_colored_polygon(PackedVector2Array([p + Vector2(-15, -3) * pop, p + Vector2(15, -3) * pop, p + Vector2(0, 14) * pop]), hc)
		_:
			# 吹き出し（! ? ♪ …）。藍の地に金の縁
			var txt := m
			var fs := 28
			var w := UI.FONT_BOLD.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 22.0
			var box := Rect2(p + Vector2(-w / 2.0, -40) * pop, Vector2(w, 40) * pop)
			draw_rect(box, Color(0.98, 0.97, 0.92, al))
			draw_rect(box, Color(0.15, 0.12, 0.3, al), false, 3.0)
			var col := Color(0.9, 0.15, 0.1, al) if m == "!" else Color(0.15, 0.15, 0.3, al)
			draw_string(UI.FONT_BOLD, box.position + Vector2(11, 30) * pop, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs * pop), col)


func _ellipse(c: Vector2, rad: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(24):
		var ang := TAU * i / 24.0
		pts.append(c + Vector2(cos(ang) * rad.x, sin(ang) * rad.y))
	draw_colored_polygon(pts, col)
